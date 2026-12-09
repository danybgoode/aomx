import { createHash, randomBytes, randomInt } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { installHash } from './identity.mjs';
import { renderRunPage, pickLanguage } from './page.mjs';
import { TurnosRooms } from './rooms.mjs';

export { installHash };

const content = name => JSON.parse(readFileSync(new URL(`../../game/content/${name}`, import.meta.url), 'utf8'));
const canon = content('canon.v1.json');
const coloniaList = content('colonias.v1.json').colonias;
const horaPico = content('hora_pico.v1.json');

/** Modes the service knows. Boss rounds keep their preset rival, so they never get a ghost.
 * Modes with `maps` play the daily on one street for everyone, picked from the day's seed. */
export const POCKET_MODES = {
  pleito: { rules: 'pleito-1', canon: canon.canon_id, ghostRounds: [1, 2, 3, 5], maxBoard: 7, sharePage: true },
  hora_pico: { rules: horaPico.rules, canon: canon.canon_id, ghostRounds: [], maxBoard: 0, maps: horaPico.maps.map(entry => entry.id) },
};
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

/** A generated, stable alias: an archetype's name and a number. No free text (D4). */
export function aliasFor(hash) {
  const who = canon.archetypes[parseInt(hash.slice(0, 8), 16) % canon.archetypes.length];
  return `${who.name} ${10 + parseInt(hash.slice(8, 12), 16) % 90}`;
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
  constructor({ store, verifier, isEnabled = () => false, now = () => new Date() }) {
    Object.assign(this, { store, verifier, isEnabled, now });
    this.dailyCache = new Map();
    this.rooms = new TurnosRooms({ store, verifier, isEnabled, now });
  }

  roomCreate(body) { return this.rooms.create(body); }
  roomJoin(body) { return this.rooms.join(body); }
  roomState(body) { return this.rooms.state(body); }
  roomTurn(body) { return this.rooms.turn(body); }
  roomMine(body) { return this.rooms.mine(body); }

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
      this.dailyCache.set(key, this.#ghosts(modeId, { day }).then(ghosts => ({ day, seed, ghosts, ...(maps ? { map: maps[seed % maps.length] } : {}) })));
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
      recording.mode !== body.mode || recording.rules !== mode.rules || recording.canon !== mode.canon) {
      return { ok: false, reason: 'recording_invalid', statusCode: 400 };
    }
    // A daily run ranks only on its own day's seed and neighbours; started yesterday is fine.
    let day = null;
    if (body.daily === true) {
      const today = pocketDay(this.now());
      day = [today, previousDay(today)].includes(body.day) ? body.day : null;
      const issued = day && await this.daily(body.mode, day);
      // Everyone's market is whole on the daily, whatever their apartment has unlocked.
      if (!issued || issued.seed !== recording.seed || canonical(issued.ghosts) !== canonical(recording.ghosts ?? {}) ||
        recording.locked !== undefined || (issued.map !== undefined && recording.map !== issued.map) ||
        // Hora Pico's daily is always played at Normal, so the board compares like with like.
        (body.mode === 'hora_pico' && recording.level !== undefined && recording.level !== 1)) {
        return { ok: false, reason: 'daily_mismatch', statusCode: 409 };
      }
    }
    const id = randomBytes(12).toString('base64url');
    const run = { id, install_hash: hash, mode: body.mode, rules: mode.rules, day, seed: recording.seed,
      colonia: body.colonia, alias: aliasFor(hash), record_hash: sha(`${hash}:${canonical(recording)}`), recording };
    if (!await this.store.insertRun(run)) return { ok: false, reason: 'duplicate', statusCode: 409 };
    let verdict;
    try { verdict = await this.verifier.verify(recording); } catch {
      await this.store.finishRun(id, { status: 'unverified', reason: 'verifier_unavailable' });
      return { ok: false, reason: 'verify_unavailable', statusCode: 503 };
    }
    if (!verdict?.ok) {
      await this.store.finishRun(id, { status: 'quarantined', reason: String(verdict?.reason ?? 'unknown').slice(0, 40) });
      return { ok: true, status: 'quarantined', reason: verdict?.reason ?? 'unknown' };
    }
    await this.store.finishRun(id, { status: 'verified', score: verdict.score, won: verdict.won, round: verdict.round ?? verdict.wave });
    const boards = (verdict.boards ?? []).filter(entry => mode.ghostRounds.includes(Number(entry.round)) &&
      Array.isArray(entry.board) && entry.board.length > 0 && entry.board.length <= mode.maxBoard);
    await this.store.insertGhosts(boards.map(entry => ({ run_id: id, mode: body.mode, rules: mode.rules,
      round: Number(entry.round), day: pocketDay(this.now()), install_hash: hash, alias: run.alias, colonia: body.colonia,
      strength: boardStrength(entry.board),
      board: entry.board.map(unit => ({ id: unit.id, star: unit.star, col: unit.col, row: unit.row })) })));
    const answer = { ok: true, status: 'verified', score: verdict.score, won: verdict.won, ranked: Boolean(day),
      ...(mode.sharePage ? { run_id: id } : {}) };
    if (day) answer.board = await this.board({ mode: body.mode, install_id: body.install_id, day });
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
    const html = renderRunPage(run, verdict, language);
    this.pages ??= new Map();
    if (this.pages.size > 200) this.pages.delete(this.pages.keys().next().value);
    this.pages.set(key, html);
    return { statusCode: 200, html };
  }

  async board(body) {
    const mode = POCKET_MODES[body?.mode];
    if (!mode) return { ok: false, reason: 'mode_unknown', statusCode: 400 };
    const today = pocketDay(this.now());
    const day = [today, previousDay(today)].includes(body.day) ? body.day : today;
    const hash = validInstall(body.install_id) ? installHash(body.install_id) : null;
    if (!this.isEnabled(body.mode, hash ?? 'anonymous')) return { ok: false, reason: 'closed' };
    const bests = await this.store.dailyBests({ mode: body.mode, rules: mode.rules, day });
    bests.sort((a, b) => b.score - a.score || a.at - b.at);
    const top = bests.slice(0, TOP).map((row, index) => ({ rank: index + 1, alias: row.alias,
      colonia: row.colonia, score: row.score, won: row.won, me: row.install_hash === hash }));
    const groups = new Map();
    for (const row of bests) groups.set(row.colonia, [...(groups.get(row.colonia) ?? []), row.score]);
    // A colonia's score is its three best neighbours, so one strong player can't carry it alone.
    const colonias = [...groups].map(([colonia, scores]) => ({ colonia,
      score: scores.slice(0, 3).reduce((sum, score) => sum + score, 0), players: scores.length }))
      .sort((a, b) => b.score - a.score || a.colonia.localeCompare(b.colonia)).slice(0, TOP);
    const index = hash ? bests.findIndex(row => row.install_hash === hash) : -1;
    return { ok: true, mode: body.mode, day, players: bests.length, top, colonias,
      mine: index < 0 ? null : { rank: index + 1, score: bests[index].score } };
  }
}
