import { createHash, randomBytes, randomInt } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { gunzipSync } from 'node:zlib';
import { installHash } from './identity.mjs';
import { renderRunPage, pickLanguage } from './page.mjs';
import { TurnosRooms } from './rooms.mjs';
import { pointsFor, RTS_TABLE } from './points.mjs';

export { installHash };

const content = name => JSON.parse(readFileSync(new URL(`../../game/content/${name}`, import.meta.url), 'utf8'));
const canon = content('canon.v1.json');
const coloniaList = content('colonias.v1.json').colonias;
const horaPico = content('hora_pico.v1.json');
const turnos = content('turnos.v1.json');
const mudanza = content('mudanza.v1.json');
const bronca = content('bronca.v1.json');

/** Modes the service knows. Boss rounds keep their preset rival, so they never get a ghost.
 * Modes with `maps` play the daily on one street for everyone, picked from the day's seed. */
export const POCKET_MODES = {
  pleito: { rules: 'pleito-1', canon: canon.canon_id, ghostRounds: [1, 2, 3, 5], maxBoard: 7, sharePage: true },
  hora_pico: { rules: horaPico.rules, canon: canon.canon_id, ghostRounds: [], maxBoard: 0, maps: horaPico.maps.map(entry => entry.id) },
  // La Tabla (2026-12-13): every finished match earns points, so solo 30 Turnos and La Mudanza are checked too.
  // They have no daily and no ghosts. La Mudanza's recording carries no canon.
  turnos: { rules: turnos.rules, canon: canon.canon_id, ghostRounds: [], maxBoard: 0, noDaily: true },
  mudanza: { rules: mudanza.rules, canon: null, ghostRounds: [], maxBoard: 0, noDaily: true },
  // Matches against the computer. Live duels never come through here: the host already has every play.
  bronca: { rules: bronca.rules, canon: canon.canon_id, ghostRounds: [], maxBoard: 0, noDaily: true, runId: true },
  // The RTS (2026-12-30): solo matches, packed. Its daily is one short match, the same clubs and streets for everyone.
  rts: { rules: RTS_TABLE.rules, canon: null, ghostRounds: [], maxBoard: 0, runId: true, setup: rtsSetup },
};
const CLUBS = ['regios', 'poblanos', 'oaxaquenos', 'veracruzanos'];
/** The fight of the day comes from its seed: two different clubs on the short map. */
export function rtsSetup(seed) {
  const club = seed % 4;
  return { ...RTS_TABLE.daily, club: CLUBS[club], rival: CLUBS[(club + 1 + Math.floor(seed / 4) % 3) % 4], team: false, events: true };
}
const MAX_WAITING = 8;
const NAME_MINUTES = 10;
const NAME_LETTERS = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
export const COLONIAS = new Map(coloniaList.map(entry => [entry.id, entry]));
const COSTS = new Map(canon.archetypes.map(who => [who.id, who.cost]));
const MAX_RECORDING = 65536;
const POOL = 200;
const TOP = 20;

const sha = text => createHash('sha256').update(text).digest('hex');
const validInstall = id => typeof id === 'string' && /^[0-9a-f]{32}$/.test(id);

/** The calendar day in Mexico City, which is when the daily run turns over. */
export function pocketDay(date = new Date()) {
  return new Intl.DateTimeFormat('en-CA', { timeZone: 'America/Mexico_City', year: 'numeric', month: '2-digit', day: '2-digit' }).format(date);
}
const previousDay = day => new Date(Date.parse(`${day}T12:00:00Z`) - 86400000).toISOString().slice(0, 10);

export function dailySeed(mode, day) {
  return parseInt(sha(`aomx-pocket-daily:${mode}:${day}`).slice(0, 8), 16) % 2147483646 + 1;
}

/** Aliases in the spirit of a Wu-Tang name generator, remixed with La Roma: a title, a
 * thing from the street and a style, picked from the install hash. Stable per device and
 * never typed by anyone (D4). Lists are append-only: reordering renames everybody. */
export const ALIAS = {
  styles: ['Lethal', 'Ruthless', 'Mystic', 'Wicked', 'Phantom', 'Sneaky', 'Ancient', 'Furious', 'Sleepy', 'Golden',
    'Shady', 'Fearless', 'Cosmic', 'Rebel', 'Silent', 'Smokey', 'Iron', 'Crafty', 'Lucky', 'Savage',
    'Turbo', 'Midnight', 'Funky', 'Supreme', 'Hungry', 'Grumpy', 'Sacred', 'Electric', 'Notorious', 'Raw'],
  things: ['Tamal', 'Tlacoyo', 'Pambazo', 'Esquite', 'Elote', 'Churro', 'Bolillo', 'Gansito', 'Mazapán', 'Chapulín',
    'Ajolote', 'Xolo', 'Colibrí', 'Pesero', 'Trolebús', 'Tianguis', 'Marchante', 'Organillero', 'Luchador', 'Diablito',
    'Tepache', 'Chicharrón', 'Taquero', 'Garnacha', 'Jacaranda', 'Paletero', 'Camotero', 'Voceador', 'Tortero', 'Pulque'],
  titles: ['Inspectah', 'Masta', "Ol' Dirty", 'Ghostface', 'Method', 'Sifu', 'Abbot', 'Lord', 'Don', 'Doña'],
  ranks: ['Killah', 'Assassin', 'Chef', 'Prophet', 'Genius', 'Wizard', 'Bandit', 'Ninja', 'Abbot', 'Deity', 'Warrior', 'Monk'],
};

export function aliasFor(hash) {
  const at = (from, to) => parseInt(hash.slice(from, to), 16);
  const thing = ALIAS.things[at(4, 10) % ALIAS.things.length];
  const shape = at(0, 4) % 6;
  if (shape < 3) return `${ALIAS.styles[at(10, 16) % ALIAS.styles.length]} ${thing}`;
  if (shape < 5) return `${ALIAS.titles[at(10, 16) % ALIAS.titles.length]} ${thing}`;
  return `${thing} ${ALIAS.ranks[at(10, 16) % ALIAS.ranks.length]}`;
}

export function boardStrength(board) {
  return board.reduce((sum, unit) => sum + (COSTS.get(unit.id) ?? 1) * 3 ** (Number(unit.star) - 1), 0);
}

const ghostName = row => `${row.alias} · ${COLONIAS.get(row.colonia)?.name ?? ''}`;
const canonical = value => JSON.stringify(value, (key, inner) => inner && typeof inner === 'object' && !Array.isArray(inner)
  ? Object.fromEntries(Object.keys(inner).sort().map(name => [name, inner[name]])) : inner);

/** Middle half by strength, so a lucky monster or an empty street is rarely who you meet. */
function pick(pool, chooser) {
  if (!pool.length) return null;
  const sorted = [...pool].sort((a, b) => a.strength - b.strength || a.run_id.localeCompare(b.run_id));
  const band = sorted.length < 4 ? sorted : sorted.slice(Math.floor(sorted.length / 4), Math.ceil(sorted.length * 3 / 4));
  return band[chooser(band.length)];
}

export class PocketService {
  constructor({ store, verifier, rtsVerifier = verifier, isEnabled = () => false, now = () => new Date() }) {
    Object.assign(this, { store, verifier, rtsVerifier, isEnabled, now });
    this.rtsWaiting = 0;
    this.names = new Map();
    this.dailyCache = new Map();
    this.weekCache = new Map();
    this.rooms = new TurnosRooms({ store, verifier, isEnabled, now });
  }

  roomCreate(body) { return this.rooms.create(body); }
  roomJoin(body) { return this.rooms.join(body); }
  roomState(body) { return this.rooms.state(body); }
  roomTurn(body) { return this.rooms.turn(body); }
  roomMine(body) { return this.rooms.mine(body); }

  /** Bronca: this device's trophies and its last live duels. */
  async bronca(body) {
    if (!validInstall(body?.install_id)) return { ok: false, reason: 'install_invalid', statusCode: 400 };
    const hash = installHash(body.install_id);
    if (!this.isEnabled('bronca', hash)) return { ok: false, reason: 'closed' };
    const duelist = await this.store.duelist(hash);
    const duels = (await this.store.duelsFor(hash)).map(row => {
      const me = row.players.indexOf(hash);
      return { id: row.id, ranked: row.ranked, rival: aliasFor(row.players[1 - me]), colonia: row.colonias[1 - me],
        outcome: row.winner === 2 ? 'draw' : row.winner === me ? 'win' : 'loss', left: row.ending === 'left', change: row.trophies[me] };
    });
    return { ok: true, ...duelist, duels, live: Boolean(this.duels?.has(hash)) };
  }

  /** The plays of one match, to watch it again. The id is random and only its players have it. */
  async broncaReplay(body) {
    if (typeof body?.id !== 'string' || !/^[A-Za-z0-9_-]{16}$/.test(body.id)) return { ok: false, reason: 'replay_unknown', statusCode: 404 };
    if (!this.isEnabled('bronca', validInstall(body.install_id) ? installHash(body.install_id) : 'anonymous')) return { ok: false, reason: 'closed' };
    const duel = await this.store.getDuel(body.id);
    if (duel) {
      return { ok: true, recording: duel.recording, names: duel.players.map(aliasFor), colonias: duel.colonias,
        me: validInstall(body.install_id) ? duel.players.indexOf(installHash(body.install_id)) : -1 };
    }
    const run = await this.store.getRun(body.id);
    if (!run || run.mode !== 'bronca' || run.status !== 'verified' || !run.recording?.decks) return { ok: false, reason: 'replay_unknown', statusCode: 404 };
    return { ok: true, recording: run.recording, names: [aliasFor(run.install_hash), ''], colonias: [run.colonia, ''], me: 0 };
  }

  #check(body, { needsColonia = true } = {}) {
    const mode = POCKET_MODES[body?.mode];
    if (!mode) return { error: { ok: false, reason: 'mode_unknown', statusCode: 400 } };
    if (!validInstall(body.install_id)) return { error: { ok: false, reason: 'install_invalid', statusCode: 400 } };
    if (needsColonia && !COLONIAS.has(body.colonia)) return { error: { ok: false, reason: 'colonia_invalid', statusCode: 400 } };
    const hash = installHash(body.install_id);
    if (!this.isEnabled(body.mode, hash)) return { error: { ok: false, reason: 'closed', statusCode: 200 } };
    return { mode, hash };
  }

  async #ghosts(modeId, { day = null, exclude = null } = {}) {
    const mode = POCKET_MODES[modeId];
    const ghosts = {};
    for (const round of mode.ghostRounds) {
      const pool = await this.store.ghostPool({ mode: modeId, rules: mode.rules, round, beforeDay: day, exclude, limit: POOL });
      const chosen = pick(pool, size => day ? dailySeed(`${modeId}:${round}`, day) % size : randomInt(size));
      if (chosen) ghosts[String(round)] = { name: ghostName(chosen), board: chosen.board };
    }
    return ghosts;
  }

  /** Everyone on a day gets the same seed and the same neighbours, chosen from boards made before it. */
  async daily(modeId, day) {
    const key = `${modeId}|${day}`;
    if (!this.dailyCache.has(key)) {
      if (this.dailyCache.size > 32) this.dailyCache.clear();
      const seed = dailySeed(modeId, day);
      const maps = POCKET_MODES[modeId].maps;
      this.dailyCache.set(key, this.#ghosts(modeId, { day }).then(ghosts => ({ day, seed, ghosts,
        ...(POCKET_MODES[modeId].setup ? { setup: POCKET_MODES[modeId].setup(seed) } : {}), ...(maps ? { map: maps[seed % maps.length] } : {}) })));
    }
    try { return await this.dailyCache.get(key); } catch (error) { this.dailyCache.delete(key); throw error; }
  }

  async start(body) {
    const { error, mode, hash } = this.#check(body);
    if (error) return error;
    const base = { ok: true, mode: body.mode, rules: mode.rules, alias: aliasFor(hash) };
    if (body.daily === true) return { ...base, daily: true, ...(await this.daily(body.mode, pocketDay(this.now()))) };
    const seed = randomInt(1, 2147483647);
    return { ...base, daily: false, day: null, seed, ghosts: await this.#ghosts(body.mode, { exclude: hash }) };
  }

  async submit(body) {
    const { error, mode, hash } = this.#check(body);
    if (error) return error;
    const recording = body.recording;
    const size = Buffer.byteLength(JSON.stringify(recording ?? null));
    if (!recording || typeof recording !== 'object' || Array.isArray(recording) || size > MAX_RECORDING ||
      recording.mode !== body.mode || recording.rules !== mode.rules || (mode.canon !== null && recording.canon !== mode.canon)) {
      return { ok: false, reason: 'recording_invalid', statusCode: 400 };
    }
    // A daily run ranks only on its own day's seed and neighbours; started yesterday is fine.
    let day = null;
    if (body.daily === true && mode.noDaily) return { ok: false, reason: 'daily_mismatch', statusCode: 409 };
    if (body.daily === true) {
      const today = pocketDay(this.now());
      day = [today, previousDay(today)].includes(body.day) ? body.day : null;
      const issued = day && await this.daily(body.mode, day);
      // Everyone's market is whole on the daily, whatever their apartment has unlocked.
      if (!issued || issued.seed !== recording.seed || canonical(issued.ghosts) !== canonical(recording.ghosts ?? {}) ||
        recording.locked !== undefined || recording.moment !== undefined || (issued.map !== undefined && recording.map !== issued.map) ||
        (issued.setup && Object.entries(issued.setup).some(([key, value]) => recording[key] !== value)) ||
        // Hora Pico's daily is always played at Normal, so the board compares like with like.
        (body.mode === 'hora_pico' && recording.level !== undefined && recording.level !== 1)) {
        return { ok: false, reason: 'daily_mismatch', statusCode: 409 };
      }
    }
    const rts = body.mode === 'rts';
    let fingerprint = recording;
    if (rts) {
      // The same match packed twice is still the same match. A full queue says so before anything is stored.
      try { fingerprint = JSON.parse(gunzipSync(Buffer.from(String(recording.match), 'base64'), { maxOutputLength: 8 << 20 }).toString()); } catch {
        return { ok: false, reason: 'recording_invalid', statusCode: 400 };
      }
      if (!Number.isInteger(recording.seed)) return { ok: false, reason: 'recording_invalid', statusCode: 400 };
      if ((recording.match_id !== undefined || recording.unfinished !== undefined) && !/^solo_[0-9a-f]{32}$/.test(recording.match_id)) {
        return { ok: false, reason: 'recording_invalid', statusCode: 400 };
      }
      if (recording.unfinished && await this.store.matchFinished(hash, recording.match_id)) return { ok: false, reason: 'duplicate', statusCode: 409 };
      if (this.rtsWaiting >= MAX_WAITING) return { ok: false, reason: 'verify_unavailable', statusCode: 503 };
    }
    const id = randomBytes(12).toString('base64url');
    const run = { id, install_hash: hash, mode: body.mode, rules: mode.rules, day, seed: recording.seed,
      colonia: body.colonia, alias: aliasFor(hash), record_hash: sha(`${hash}:${canonical(fingerprint)}`), recording,
      played_day: pocketDay(this.now()) };
    if (!await this.store.insertRun(run)) return { ok: false, reason: 'duplicate', statusCode: 409 };
    let verdict;
    if (rts) this.rtsWaiting += 1;
    try { verdict = await (rts ? this.rtsVerifier : this.verifier).verify(recording); } catch {
      await this.store.finishRun(id, { status: 'unverified', reason: 'verifier_unavailable' });
      return { ok: false, reason: 'verify_unavailable', statusCode: 503 };
    } finally { if (rts) this.rtsWaiting -= 1; }
    if (!verdict?.ok) {
      await this.store.finishRun(id, { status: 'quarantined', reason: String(verdict?.reason ?? 'unknown').slice(0, 40) });
      return { ok: true, status: 'quarantined', reason: verdict?.reason ?? 'unknown' };
    }
    const before = day ? rankOf(await this.store.dailyBests({ mode: body.mode, rules: mode.rules, day }), hash) : null;
    const earned = pointsFor(body.mode, recording, verdict);
    await this.store.finishRun(id, { status: 'verified', score: verdict.score, won: verdict.won, round: verdict.round ?? verdict.wave ?? verdict.turn,
      points: earned?.points ?? null });
    // A match left halfway counts once: coming back to it, or finishing it, takes the place of what it had.
    if (rts && recording.match_id) await this.store.replaceUnfinished(hash, recording.match_id, id);
    const boards = (verdict.boards ?? []).filter(entry => mode.ghostRounds.includes(Number(entry.round)) &&
      Array.isArray(entry.board) && entry.board.length > 0 && entry.board.length <= mode.maxBoard);
    await this.store.insertGhosts(boards.map(entry => ({ run_id: id, mode: body.mode, rules: mode.rules,
      round: Number(entry.round), day: pocketDay(this.now()), install_hash: hash, alias: run.alias, colonia: body.colonia,
      strength: boardStrength(entry.board),
      board: entry.board.map(unit => ({ id: unit.id, star: unit.star, col: unit.col, row: unit.row })) })));
    const answer = { ok: true, status: 'verified', score: verdict.score, won: verdict.won, ranked: Boolean(day),
      ...(mode.sharePage || mode.runId ? { run_id: id } : {}) };
    if (earned) {
      const week = await this.tabla({ install_id: body.install_id, window: 'week' });
      answer.points = { earned: earned.points, parts: earned.parts, rank: week.mine?.rank ?? null, total: week.mine?.points ?? 0,
        players: week.players, ahead: week.ahead ?? null, counted: week.counted?.[body.mode] ?? null };
    }
    if (day) {
      answer.board = await this.board({ mode: body.mode, install_id: body.install_id, day });
      const now = answer.board.mine?.rank;
      // How many neighbours you passed: from last place (or your earlier best) to where you are now.
      answer.moved = now ? Math.max(0, (before ?? answer.board.players) - now) : 0;
      await this.#saw(hash, pocketDay(this.now()), 'result', body.mode, now ?? null);
      const week = `|${weekStart(pocketDay(this.now()))}|`;
      for (const key of [...this.weekCache.keys()]) if (key.includes(week)) this.weekCache.delete(key);
    }
    return answer;
  }

  /** The shared page for a verified run. The id is random and only its player has it. */
  async page(id, acceptLanguage = '') {
    if (typeof id !== 'string' || !/^[A-Za-z0-9_-]{16}$/.test(id)) return { statusCode: 404 };
    const language = pickLanguage(acceptLanguage);
    const key = `${id}|${language}`;
    if (this.pages?.has(key)) return { statusCode: 200, html: this.pages.get(key) };
    const run = await this.store.getRun(id);
    if (!run || run.status !== 'verified' || !POCKET_MODES[run.mode]?.sharePage || !this.isEnabled(run.mode, run.install_hash)) return { statusCode: 404 };
    let verdict;
    try { verdict = await this.verifier.verify(run.recording); } catch { return { statusCode: 503 }; }
    if (!verdict?.ok) return { statusCode: 404 };
    const html = renderRunPage({ ...run, alias: aliasFor(run.install_hash) }, verdict, language);
    this.pages ??= new Map();
    if (this.pages.size > 200) this.pages.delete(this.pages.keys().next().value);
    this.pages.set(key, html);
    return { statusCode: 200, html };
  }

  /** A friend's fight of the day, from the link they shared: their name and their score. */
  async challenge(body) {
    if (typeof body?.id !== 'string' || !/^[A-Za-z0-9_-]{16}$/.test(body.id)) return { ok: false, reason: 'challenge_unknown', statusCode: 404 };
    if (!this.isEnabled('rts', validInstall(body.install_id) ? installHash(body.install_id) : 'anonymous')) return { ok: false, reason: 'closed' };
    const run = await this.store.getRun(body.id);
    if (!run || run.mode !== 'rts' || run.status !== 'verified' || !run.day || run.recording?.unfinished) return { ok: false, reason: 'challenge_unknown', statusCode: 404 };
    return { ok: true, alias: aliasFor(run.install_hash), colonia: run.colonia, score: run.score, won: run.won, day: run.day,
      today: run.day === pocketDay(this.now()), me: validInstall(body.install_id) && installHash(body.install_id) === run.install_hash };
  }

  /** One name on every device: this one gives a code, the other takes it within ten minutes, once.
   * The name is the device's random id, so it waits in memory only and is never stored. */
  nameGive(body) {
    if (!validInstall(body?.install_id) || !COLONIAS.has(body.colonia)) return { ok: false, reason: 'install_invalid', statusCode: 400 };
    const now = this.now().getTime();
    for (const [code, held] of this.names) if (held.until <= now || held.install_id === body.install_id) this.names.delete(code);
    if (this.names.size >= 1000) return { ok: false, reason: 'rate_limited', statusCode: 429 };
    let code;
    do { code = Array.from({ length: 8 }, () => NAME_LETTERS[randomInt(NAME_LETTERS.length)]).join(''); } while (this.names.has(code));
    this.names.set(code, { install_id: body.install_id, colonia: body.colonia, until: now + NAME_MINUTES * 60000 });
    return { ok: true, code, minutes: NAME_MINUTES, alias: aliasFor(installHash(body.install_id)) };
  }

  nameTake(body) {
    const code = String(body?.code ?? '').toUpperCase().replace(/[^A-Z0-9]/g, '');
    const held = this.names.get(code);
    if (!held || held.until <= this.now().getTime()) return { ok: false, reason: 'code_unknown', statusCode: 404 };
    this.names.delete(code);
    return { ok: true, install_id: held.install_id, colonia: held.colonia, alias: aliasFor(installHash(held.install_id)) };
  }

  async board(body) {
    const mode = POCKET_MODES[body?.mode];
    if (!mode) return { ok: false, reason: 'mode_unknown', statusCode: 400 };
    const today = pocketDay(this.now());
    const day = [today, previousDay(today)].includes(body.day) ? body.day : today;
    const hash = validInstall(body.install_id) ? installHash(body.install_id) : null;
    if (!this.isEnabled(body.mode, hash ?? 'anonymous')) return { ok: false, reason: 'closed' };
    const bests = sortBests(await this.store.dailyBests({ mode: body.mode, rules: mode.rules, day }));
    const entry = (row, index) => ({ rank: index + 1, alias: aliasFor(row.install_hash),
      colonia: row.colonia, score: row.score, won: row.won, me: row.install_hash === hash, ...(row.unfinished ? { unfinished: true } : {}) });
    const top = bests.slice(0, TOP).map(entry);
    const colonias = coloniaScores(bests.filter(row => !row.unfinished).map(row => ({ colonia: row.colonia, score: row.score }))).slice(0, TOP);
    const index = hash ? bests.findIndex(row => row.install_hash === hash) : -1;
    if (['today', 'yesterday'].includes(body.seen)) await this.#saw(hash, today, body.seen, body.mode, index < 0 ? null : index + 1);
    // The podium, then the five around you: passing the next name is a goal you can reach.
    const around = index < 0 ? [] : bests.slice(Math.max(0, index - 2), index + 3)
      .map((row, at) => entry(row, Math.max(0, index - 2) + at));
    let mine = null;
    let mineColonia = null;
    if (index >= 0) {
      mine = { rank: index + 1, score: bests[index].score };
      const own = bests[index].colonia;
      const best3 = bests.filter(row => row.colonia === own && !row.unfinished).slice(0, 3);
      mineColonia = { colonia: own, rank: colonias.findIndex(row => row.colonia === own) + 1 || null,
        counts: best3.some(row => row.install_hash === hash) };
    }
    return { ok: true, mode: body.mode, day, ...(hash ? { alias: aliasFor(hash) } : {}), ...(mode.setup ? { setup: mode.setup(dailySeed(body.mode, day)), seed: dailySeed(body.mode, day) } : {}), players: bests.length, top, podium: top.slice(0, 3), around, colonias,
      mine, mine_colonia: mineColonia };
  }

  /** The fight for Cibeles: Monday to Sunday in Mexico City, every mode with a daily. Each
   * day and mode, scores are scaled to that day's winner (100) so modes weigh the same, and a
   * colonia adds its three best. Showing up every day beats one big night. */
  async week(body) {
    const hash = validInstall(body?.install_id) ? installHash(body.install_id) : null;
    const open = Object.keys(POCKET_MODES).filter(id => this.isEnabled(id, hash ?? 'anonymous'));
    if (!open.length) return { ok: false, reason: 'closed' };
    const today = pocketDay(this.now());
    const start = weekStart(today);
    const days = Array.from({ length: 7 }, (_, at) => addDays(start, at));
    const standings = await this.#standings(open, days.filter(day => day <= today), 60_000);
    const last = await this.#standings(open, Array.from({ length: 7 }, (_, at) => addDays(addDays(start, -7), at)), Infinity);
    const answer = { ok: true, week_start: start, week_end: days[6], today, colonias: standings,
      last_week: last[0] ? { colonia: last[0].colonia, score: last[0].score } : null, mine: null };
    if (body.seen === 'week') await this.#saw(hash, today, 'week', '', null);
    if (hash) {
      const played = new Set(await this.store.playedDays({ install_hash: hash, from: start, to: days[6] }));
      answer.mine = { days: days.map(day => played.has(day)), played: played.size, goal: CIBELES_DAYS };
    }
    return answer;
  }

  /** La Tabla: the leaderboard. A player's total is the sum of their 2 best checked matches per mode per
   * Mexico City day, over this week (Monday on) or today, for all modes or one. Top 20, the five around you,
   * and who is just ahead. */
  async tabla(body) {
    const hash = validInstall(body?.install_id) ? installHash(body.install_id) : null;
    const open = Object.keys(POCKET_MODES).filter(id => this.isEnabled(id, hash ?? 'anonymous'));
    if (!open.length) return { ok: false, reason: 'closed' };
    const mode = body?.mode && body.mode !== 'all' ? body.mode : null;
    if (mode && !open.includes(mode)) return { ok: false, reason: 'mode_unknown', statusCode: 400 };
    const today = pocketDay(this.now());
    const window = body?.window === 'today' ? 'today' : 'week';
    const from = window === 'today' ? today : weekStart(today);
    const rows = (await this.store.pointsRows({ from, to: today }))
      .filter(row => (mode ? row.mode === mode : open.includes(row.mode)) && Number.isFinite(row.points));
    const best = new Map();
    for (const row of rows) {
      const key = `${row.install_hash}|${row.mode}|${row.day}`;
      best.set(key, [...(best.get(key) ?? []), row].sort((a, b) => b.points - a.points).slice(0, TABLA_PER_DAY));
    }
    const players = new Map();
    for (const kept of best.values()) for (const row of kept) {
      const seen = players.get(row.install_hash) ?? { install_hash: row.install_hash, points: 0, matches: 0, colonia: row.colonia, at: 0, byMode: {}, unfinished: true };
      seen.unfinished &&= Boolean(row.unfinished);
      seen.points += row.points;
      seen.matches += 1;
      seen.byMode[row.mode] = (seen.byMode[row.mode] ?? 0) + row.points;
      if (row.at >= seen.at) { seen.at = row.at; seen.colonia = row.colonia; }
      players.set(row.install_hash, seen);
    }
    const ranked = [...players.values()].sort((a, b) => b.points - a.points || a.at - b.at);
    const entry = (row, index) => ({ rank: index + 1, alias: aliasFor(row.install_hash), colonia: row.colonia,
      points: row.points, matches: row.matches, me: row.install_hash === hash, ...(row.unfinished ? { unfinished: true } : {}) });
    const index = hash ? ranked.findIndex(row => row.install_hash === hash) : -1;
    const answer = { ok: true, window, ...(hash ? { alias: aliasFor(hash) } : {}), mode: mode ?? 'all', from, today, players: ranked.length,
      top: ranked.slice(0, 20).map(entry),
      around: index < 0 ? [] : ranked.slice(Math.max(0, index - 2), index + 3).map((row, at) => entry(row, Math.max(0, index - 2) + at)),
      mine: index < 0 ? null : { rank: index + 1, points: ranked[index].points, matches: ranked[index].matches, by_mode: ranked[index].byMode },
      ahead: index > 0 ? { alias: aliasFor(ranked[index - 1].install_hash), gap: ranked[index - 1].points - ranked[index].points } : null };
    if (hash) {
      // Today's count per mode, so the result screen can say whether this match counted.
      answer.counted = {};
      for (const [key, kept] of best) {
        const [owner, modeId, day] = key.split('|');
        if (owner === hash && day === today) answer.counted[modeId] = kept.map(row => row.points);
      }
    }
    if (['week', 'today'].includes(body?.seen)) await this.#saw(hash, today, body.seen, mode ?? '', answer.mine?.rank ?? null);
    return answer;
  }

  /** board_viewed (slice 38): a look at the board, kept per device, Mexico City day, surface
   * and mode. Only the new board tabs send `seen`, so the hub's banner check doesn't count.
   * A failed write never costs the player their board. */
  async #saw(hash, day, surface, mode, rank) {
    if (!hash || !day) return;
    try { await this.store.recordView({ install_hash: hash, day, surface, mode, rank }); } catch { /* measurement only */ }
  }

  async #standings(modes, days, ttl) {
    const key = `${modes.join(',')}|${days[0]}|${days.length}`;
    const cached = this.weekCache.get(key);
    if (cached && Date.now() - cached.at < ttl) return cached.value;
    const totals = new Map();
    for (const modeId of modes) {
      for (const day of days) {
        const bests = sortBests(await this.store.dailyBests({ mode: modeId, rules: POCKET_MODES[modeId].rules, day })).filter(row => !row.unfinished);
        const top = bests[0]?.score ?? 0;
        if (top <= 0) continue;
        const scaled = bests.map(row => ({ colonia: row.colonia, score: Math.round(100 * Math.max(0, row.score) / top) }));
        for (const row of coloniaScores(scaled)) {
          const seen = totals.get(row.colonia) ?? { colonia: row.colonia, score: 0, days: 0 };
          seen.score += row.score;
          seen.days += 1;
          totals.set(row.colonia, seen);
        }
      }
    }
    const value = [...totals.values()].sort((a, b) => b.score - a.score || a.colonia.localeCompare(b.colonia)).slice(0, TOP)
      .map((row, index) => ({ rank: index + 1, ...row }));
    if (this.weekCache.size > 16) this.weekCache.clear();
    this.weekCache.set(key, { at: Date.now(), value });
    return value;
  }
}

/** La Tabla counts each player's best matches per mode per day. */
export const TABLA_PER_DAY = 2;

/** Days with a verified run in a week that earn the Cibeles fountain. */
export const CIBELES_DAYS = 5;

const sortBests = bests => [...bests].sort((a, b) => b.score - a.score || a.at - b.at);
const rankOf = (bests, hash) => { const at = sortBests(bests).findIndex(row => row.install_hash === hash); return at < 0 ? null : at + 1; };

/** A colonia's score is its three best neighbours, so one strong player can't carry it alone. */
function coloniaScores(rows) {
  const groups = new Map();
  for (const row of rows) groups.set(row.colonia, [...(groups.get(row.colonia) ?? []), row.score]);
  return [...groups].map(([colonia, scores]) => ({ colonia,
    score: scores.sort((a, b) => b - a).slice(0, 3).reduce((sum, score) => sum + score, 0), players: scores.length }))
    .sort((a, b) => b.score - a.score || a.colonia.localeCompare(b.colonia));
}

export const addDays = (day, count) => new Date(Date.parse(`${day}T12:00:00Z`) + count * 86400000).toISOString().slice(0, 10);
/** The Monday that starts `day`'s week. */
export const weekStart = day => addDays(day, -((new Date(`${day}T12:00:00Z`).getUTCDay() + 6) % 7));
