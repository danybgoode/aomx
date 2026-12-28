import { randomBytes, randomInt } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { isIP } from 'node:net';
import { WebSocketServer } from 'ws';
import { installHash } from './identity.mjs';
import { aliasFor, COLONIAS, pocketDay } from './service.mjs';
import { pointsFor } from './points.mjs';

const content = JSON.parse(readFileSync(new URL('../../game/content/bronca.v1.json', import.meta.url), 'utf8'));
const canon = JSON.parse(readFileSync(new URL('../../game/content/canon.v1.json', import.meta.url), 'utf8'));
const CARDS = new Set(content.cards.map(card => card.id));
const LAST_TICK = content.regular_ticks + content.overtime_ticks;
const LETTERS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
const MODE = 'bronca';
const MAX_PLAYS = 600; // per side
export const DUEL_PATH = '/v1/match/pocket/duel';
export const BRONCA_RULES = content.rules;
/** Ranked matches between the same two devices that count each Mexico City day. */
export const SAME_RIVAL_PER_DAY = 3;

const newCode = () => Array.from({ length: 6 }, () => LETTERS[randomInt(LETTERS.length)]).join('');
const validInstall = id => typeof id === 'string' && /^[0-9a-f]{32}$/.test(id);
const deckOk = deck => Array.isArray(deck) && deck.length === content.deck_size && new Set(deck).size === deck.length && deck.every(id => CARDS.has(id));
const clamp = (value, low, high) => Math.min(high, Math.max(low, value));

/** What a ranked result moves: about +30 for a win and -20 for a loss, more for an upset. */
export function trophyChange(mine, theirs, outcome) {
  if (outcome === 'draw') return 0;
  const gap = Math.round((theirs - mine) / 20);
  return outcome === 'win' ? clamp(30 + gap, 15, 45) : -Math.min(mine, clamp(20 - gap, 5, 30));
}

/** Live duels. The host never plays the match: it stamps every play with a tick, sends the same
 * list to everyone, and paces the clock. Both phones (and anyone watching) run the same rules, and
 * the headless game replays the list to say who won. Coming back is replaying the list so far. */
export class DuelHub {
  constructor({ store, verifier, isEnabled = () => false, now = () => Date.now(), tickMs = content.tick_ms,
    beatMs = 200, countdownMs = 3000, botAfterMs = 20000, graceMs = 20000, friendWaitMs = 600000, maxDuels = 60 } = {}) {
    Object.assign(this, { store, verifier, isEnabled, now, tickMs, beatMs, countdownMs, botAfterMs, graceMs, friendWaitMs, maxDuels });
    this.queue = []; // ranked seekers
    this.friends = new Map(); // code -> seeker waiting for a friend
    this.duels = new Map(); // code -> live duel
    this.playing = new Map(); // install hash -> live duel
    this.sources = new Map(); // address -> open sockets
    this.wss = new WebSocketServer({ noServer: true, maxPayload: 4096, perMessageDeflate: false });
    this.timer = setInterval(() => this.#beat(), beatMs);
    this.timer.unref?.();
  }

  get size() { return this.duels.size; }
  has(hash) { return this.playing.has(hash); }

  attach(server, { allowedOrigins = new Set(), trustProxyClientIp = false } = {}) {
    server.on('upgrade', (req, socket, head) => {
      const refuse = (status, text) => { socket.end(`HTTP/1.1 ${status} ${text}\r\nConnection: close\r\nContent-Length: 0\r\n\r\n`); };
      socket.on('error', () => {});
      let path;
      try { path = new URL(req.url ?? '/', 'http://local').pathname; } catch { return refuse(400, 'Bad Request'); }
      if (path !== DUEL_PATH) return refuse(404, 'Not Found');
      const origin = req.headers.origin;
      if (origin !== undefined && !allowedOrigins.has(origin)) return refuse(403, 'Forbidden');
      const proxied = req.headers['x-aomx-client-ip'];
      const source = trustProxyClientIp && typeof proxied === 'string' && isIP(proxied) ? proxied : req.socket.remoteAddress ?? 'unknown';
      if ((this.sources.get(source) ?? 0) >= 12 || this.wss.clients.size >= 300) return refuse(429, 'Too Many Requests');
      this.wss.handleUpgrade(req, socket, head, ws => this.#connect(ws, source));
    });
    server.on('close', () => this.close());
  }

  close() {
    clearInterval(this.timer);
    for (const ws of this.wss.clients) ws.terminate();
  }

  #connect(ws, source) {
    this.sources.set(source, (this.sources.get(source) ?? 0) + 1);
    ws.seen = this.now();
    ws.budget = { at: this.now(), count: 0 };
    ws.on('error', () => {});
    ws.on('pong', () => { ws.seen = this.now(); });
    ws.on('close', () => {
      const left = (this.sources.get(source) ?? 1) - 1;
      if (left > 0) this.sources.set(source, left); else this.sources.delete(source);
      this.#dropped(ws);
    });
    ws.on('message', (data, binary) => {
      ws.seen = this.now();
      if (this.now() - ws.budget.at > 1000) ws.budget = { at: this.now(), count: 0 };
      if (++ws.budget.count > 20) return ws.close(1008, 'too_fast');
      let message;
      try { message = binary ? null : JSON.parse(data.toString()); } catch { message = null; }
      if (!message || typeof message !== 'object' || Array.isArray(message)) return ws.close(1003, 'invalid');
      Promise.resolve(this.#receive(ws, message)).catch(error => {
        process.stderr.write(`duel message failed: ${error.code ?? error.name ?? 'error'}\n`);
        this.#send(ws, { t: 'error', reason: 'service_unavailable' });
      });
    });
    // Say hello or hang up.
    const hello = setTimeout(() => { if (!ws.hash) ws.close(1008, 'hello'); }, 10000);
    hello.unref?.();
  }

  #send(ws, message) { if (ws && ws.readyState === 1) ws.send(JSON.stringify(message)); }

  /** Godot drops unread messages once a socket closes, so the phone hangs up first; this is the backstop. */
  #farewell(ws) {
    if (ws?.readyState === 1) setTimeout(() => ws.close(1000, 'over'), 5000).unref?.();
  }

  async #receive(ws, message) {
    if (message.t === 'hello') return this.#hello(ws, message);
    const duel = ws.duel;
    if (message.t === 'leave') {
      this.#forget(ws);
      if (duel && ws.seat >= 0 && !duel.ending) await this.#finish(duel, { forfeit: ws.seat });
      return undefined;
    }
    if (!duel || ws.seat < 0 || duel.ending) return undefined;
    if (message.t === 'play') {
      const { card, x, y } = message;
      if (!CARDS.has(card) || !Number.isInteger(x) || !Number.isInteger(y) || x < 0 || y < 0 || x > 8000 || y > 13000 || duel.beat < 0) return undefined;
      if (duel.seats[ws.seat].plays++ >= MAX_PLAYS) return undefined;
      // Stamped at the last tick anyone was allowed to reach, so nobody has played past it.
      const play = [Math.max(0, duel.beat), ws.seat, card, x, y];
      duel.actions.push(play);
      duel.fresh.push(play);
    } else if (message.t === 'over' && Number.isInteger(message.tick) && message.tick > 0 && message.tick <= duel.beat) {
      if (duel.seats[ws.seat].claims++ < 4) await this.#settle(duel, message.tick);
    }
    return undefined;
  }

  async #hello(ws, body) {
    const fail = reason => this.#send(ws, { t: 'error', reason });
    if (ws.hash) return fail('already_in');
    if (!validInstall(body.install_id)) return fail('install_invalid');
    const hash = installHash(body.install_id);
    if (!this.isEnabled(MODE, hash)) return fail('closed');
    if (body.rules !== content.rules || body.canon !== canon.canon_id) return fail('update');
    ws.hash = hash;
    // Mid-match (a dropped connection, a reloaded page): straight back to your seat.
    const live = this.playing.get(hash);
    if (live && !live.ending) return this.#sit(live, live.seats.findIndex(seat => seat.hash === hash), ws);
    if (body.want === 'resume') { ws.hash = null; return fail('no_match'); }
    if (body.want === 'friend' && typeof body.code === 'string') {
      const code = body.code.toUpperCase();
      const duel = this.duels.get(code);
      if (duel) return this.#watch(duel, ws);
      if (!this.friends.has(code)) { ws.hash = null; return fail('code_unknown'); }
    }
    if (!COLONIAS.has(body.colonia) || !deckOk(body.deck)) { ws.hash = null; return fail('deck_invalid'); }
    if (this.duels.size >= this.maxDuels) { ws.hash = null; return fail('busy'); }
    const seeker = { ws, hash, colonia: body.colonia, deck: body.deck, trophies: (await this.store.duelist(hash)).trophies, since: this.now() };
    if (ws.readyState !== 1) return undefined;
    // One place in line per device.
    this.queue = this.queue.filter(other => other.hash !== hash);
    if (body.want === 'friend') {
      if (typeof body.code === 'string') {
        const host = this.friends.get(body.code.toUpperCase());
        if (!host || host.hash === hash) { ws.hash = null; return fail(host ? 'own_code' : 'code_unknown'); }
        this.friends.delete(host.code);
        return this.#start(host, seeker, false, host.code);
      }
      for (const [code, other] of this.friends) if (other.hash === hash) this.friends.delete(code);
      do { seeker.code = newCode(); } while (this.friends.has(seeker.code) || this.duels.has(seeker.code));
      this.friends.set(seeker.code, seeker);
      return this.#send(ws, { t: 'waiting', code: seeker.code });
    }
    this.queue.push(seeker);
    this.#send(ws, { t: 'queued', seconds: Math.round(this.botAfterMs / 1000), trophies: seeker.trophies });
    return this.#match();
  }

  /** Closest trophies first; the longer you wait, the further we look. */
  #match() {
    const at = this.now();
    const line = [...this.queue].sort((a, b) => a.since - b.since);
    const taken = new Set();
    for (const one of line) {
      if (taken.has(one)) continue;
      const reach = who => at - who.since > this.botAfterMs * 0.6 ? Infinity : 100 + (at - who.since) / 25;
      const other = line.filter(who => who !== one && !taken.has(who) && who.hash !== one.hash &&
        Math.abs(who.trophies - one.trophies) <= Math.max(reach(one), reach(who)))
        .sort((a, b) => Math.abs(a.trophies - one.trophies) - Math.abs(b.trophies - one.trophies))[0];
      if (!other) continue;
      taken.add(one).add(other);
      this.#start(one, other, true);
    }
    if (taken.size) this.queue = this.queue.filter(who => !taken.has(who));
  }

  #start(a, b, ranked, code = null) {
    if (!code) do { code = newCode(); } while (this.friends.has(code) || this.duels.has(code));
    const seats = [a, b].map(who => ({ hash: who.hash, colonia: who.colonia, deck: who.deck, trophies: who.trophies, ws: null, away: null, plays: 0, claims: 0 }));
    const duel = { code, ranked, seats, seed: randomInt(1, 2147483646), actions: [], fresh: [], beat: -1,
      startAt: this.now() + this.countdownMs, watchers: new Set(), ending: false, settling: null };
    this.duels.set(code, duel);
    for (const [seat, who] of [a, b].entries()) {
      // One match per device: whatever else it was waiting for is off.
      this.queue = this.queue.filter(other => other.hash !== who.hash);
      for (const [waiting, other] of this.friends) if (other.hash === who.hash) this.friends.delete(waiting);
      this.playing.set(who.hash, duel);
      this.#sit(duel, seat, who.ws);
    }
  }

  #view(duel, seat) {
    return { t: 'start', seat, code: duel.code, ranked: duel.ranked, rules: content.rules, seed: duel.seed, decks: duel.seats.map(who => who.deck),
      names: duel.seats.map(who => aliasFor(who.hash)), colonias: duel.seats.map(who => who.colonia), trophies: duel.seats.map(who => who.trophies),
      // Plays still waiting for the next beat are sent with it, not here, so nobody gets them twice.
      actions: duel.actions.slice(0, duel.actions.length - duel.fresh.length), tick: Math.max(0, duel.beat), starts_in: Math.max(0, duel.startAt - this.now()) };
  }

  #sit(duel, seat, ws) {
    const chair = duel.seats[seat];
    const before = chair.ws;
    chair.ws = ws;
    ws.duel = duel;
    ws.seat = seat;
    if (before && before !== ws) { before.duel = null; before.close(1000, 'moved'); }
    this.#send(ws, this.#view(duel, seat));
    if (ws.readyState !== 1) chair.away ??= this.now();
    else if (chair.away !== null) {
      chair.away = null;
      this.#send(duel.seats[1 - seat].ws, { t: 'back' });
    }
  }

  #watch(duel, ws) {
    if (duel.watchers.size >= 20) return this.#send(ws, { t: 'error', reason: 'busy' });
    ws.duel = duel;
    ws.seat = -1;
    duel.watchers.add(ws);
    return this.#send(ws, this.#view(duel, -1));
  }

  #forget(ws) {
    this.queue = this.queue.filter(who => who.ws !== ws);
    for (const [code, who] of this.friends) if (who.ws === ws) this.friends.delete(code);
    ws.duel?.watchers.delete(ws);
  }

  #dropped(ws) {
    this.#forget(ws);
    const duel = ws.duel;
    if (!duel || ws.seat < 0 || duel.ending || duel.seats[ws.seat].ws !== ws) return;
    duel.seats[ws.seat].away = this.now();
    this.#send(duel.seats[1 - ws.seat].ws, { t: 'away', seconds: Math.round(this.graceMs / 1000) });
  }

  #everyone(duel, message) {
    for (const seat of duel.seats) this.#send(seat.ws, message);
    for (const ws of duel.watchers) this.#send(ws, message);
  }

  #beat() {
    const at = this.now();
    for (const ws of this.wss.clients) {
      // A phone that lost signal doesn't say goodbye; ask, and hang up on silence.
      if (at - ws.seen > 9000) ws.terminate();
      else if (at - ws.seen > 3000 && at - (ws.asked ?? 0) > 2000) { ws.asked = at; ws.ping(); }
    }
    this.#match();
    for (const who of this.queue.filter(one => at - one.since >= this.botAfterMs)) {
      this.queue = this.queue.filter(one => one !== who);
      this.#send(who.ws, { t: 'bot', seed: randomInt(1, 2147483646) });
      this.#farewell(who.ws);
    }
    for (const [code, who] of this.friends) if (at - who.since >= this.friendWaitMs) {
      this.friends.delete(code);
      this.#send(who.ws, { t: 'error', reason: 'nobody_came' });
    }
    for (const duel of this.duels.values()) {
      if (duel.ending) continue;
      const tick = Math.min(LAST_TICK, Math.floor((at - duel.startAt) / this.tickMs));
      if (tick >= 0 && (tick > duel.beat || duel.fresh.length)) {
        duel.beat = tick;
        const plays = duel.fresh.splice(0);
        this.#everyone(duel, { t: 'turn', tick, plays });
      }
      const gone = duel.seats.map(seat => seat.away !== null && at - seat.away >= this.graceMs);
      if (gone[0] || gone[1]) {
        const forfeit = gone[0] && gone[1] ? (duel.seats[0].away <= duel.seats[1].away ? 0 : 1) : gone[0] ? 0 : 1;
        this.#finish(duel, { forfeit }).catch(() => this.#void(duel));
      } else if (duel.beat >= LAST_TICK && at - duel.startAt > LAST_TICK * this.tickMs + 3000) {
        this.#settle(duel, LAST_TICK).catch(() => this.#void(duel));
      }
    }
  }

  #record(duel, ticks, forfeit = -1) {
    return { mode: MODE, rules: content.rules, canon: canon.canon_id, seed: duel.seed, decks: duel.seats.map(seat => seat.deck), bot: -1,
      actions: duel.actions.filter(play => play[0] <= ticks), forfeit, ticks };
  }

  /** Someone says it's over: replay it. A wrong claim changes nothing. */
  async #settle(duel, tick) {
    if (duel.ending || duel.settling) return;
    duel.settling = this.verifier.verify({ ...this.#record(duel, tick), check: 'settle' });
    let verdict;
    try { verdict = await duel.settling; } catch { verdict = null; }
    duel.settling = null;
    if (duel.ending) return;
    if (!verdict) return void this.#void(duel);
    if (verdict.ok && verdict.over) await this.#finish(duel, { verdict });
    else if (duel.beat >= LAST_TICK && tick >= LAST_TICK) this.#void(duel);
  }

  /** Nobody wins, nobody loses: the host couldn't check it. */
  #void(duel) {
    if (duel.closed) return;
    duel.ending = true;
    this.#everyone(duel, { t: 'result', winner: -1, reason: 'unchecked' });
    this.#clear(duel);
  }

  #clear(duel) {
    duel.closed = true;
    this.duels.delete(duel.code);
    for (const seat of duel.seats) if (this.playing.get(seat.hash) === duel) this.playing.delete(seat.hash);
    for (const ws of [...duel.seats.map(seat => seat.ws), ...duel.watchers]) this.#farewell(ws);
  }

  async #finish(duel, { verdict = null, forfeit = -1 }) {
    if (duel.ending) return;
    duel.ending = true;
    try {
      const ticks = verdict ? verdict.ticks : Math.max(0, duel.beat);
      if (!verdict) verdict = await this.verifier.verify({ ...this.#record(duel, ticks, forfeit), check: 'settle' });
      if (!verdict?.ok || !verdict.over) return void this.#void(duel);
      const winner = verdict.winner;
      // Closing the app after the last blow isn't leaving: the match had already ended.
      forfeit = verdict.left ?? -1;
      const recording = { ...this.#record(duel, verdict.ticks, forfeit), result: { winner, score: verdict.scores[0], hash: verdict.hash } };
      const day = pocketDay(new Date(this.now()));
      const hashes = duel.seats.map(seat => seat.hash);
      // Leaving in the first seconds isn't a match, so it can't be farmed either.
      const counts = duel.ranked && ticks >= 100 && await this.store.duelsBetween(hashes, day) < SAME_RIVAL_PER_DAY;
      const outcome = side => winner === 2 ? 'draw' : winner === side ? 'win' : 'loss';
      const change = [0, 1].map(side => counts ? trophyChange(duel.seats[side].trophies, duel.seats[1 - side].trophies, outcome(side)) : 0);
      const id = randomBytes(12).toString('base64url');
      await this.store.insertDuel({ id, rules: content.rules, ranked: duel.ranked, players: hashes, colonias: duel.seats.map(seat => seat.colonia), winner,
        ending: forfeit >= 0 ? 'left' : 'played', trophies: change, recording, day });
      const after = [];
      for (const side of [0, 1]) {
        const now = counts ? await this.store.moveTrophies(hashes[side], change[side], outcome(side)) : { trophies: duel.seats[side].trophies };
        let points = null;
        // La Tabla: a ranked match counts like any other game; whoever left gets nothing.
        if (counts && side !== forfeit) {
          const earned = pointsFor(MODE, { rules: content.rules, ranked: true }, { ok: true, score: verdict.scores[side] });
          const runId = randomBytes(12).toString('base64url');
          if (earned && await this.store.insertRun({ id: runId, install_hash: hashes[side], mode: MODE, rules: content.rules, day: null, seed: duel.seed,
            colonia: duel.seats[side].colonia, alias: aliasFor(hashes[side]), record_hash: installHash(`${id}:${side}`), recording: { duel: id, side }, played_day: day })) {
            await this.store.finishRun(runId, { status: 'verified', score: verdict.scores[side], won: winner === side, points: earned.points });
            points = earned.points;
          }
        }
        after.push({ trophies: now.trophies, change: change[side], points });
      }
      const base = { t: 'result', id, winner, crowns: verdict.crowns, ticks: verdict.ticks, hash: verdict.hash, reason: forfeit >= 0 ? 'left' : 'played', ranked: duel.ranked, counts };
      duel.seats.forEach((seat, side) => this.#send(seat.ws, { ...base, ...after[side] }));
      for (const ws of duel.watchers) this.#send(ws, base);
      this.#clear(duel);
    } catch (error) {
      process.stderr.write(`duel result failed: ${error.code ?? error.name ?? 'error'}\n`);
      this.#void(duel);
    }
  }
}
