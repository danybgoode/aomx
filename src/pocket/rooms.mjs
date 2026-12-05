import { randomInt } from 'node:crypto';
import { readFileSync } from 'node:fs';
import { installHash } from './identity.mjs';

const turnos = JSON.parse(readFileSync(new URL('../../game/content/turnos.v1.json', import.meta.url), 'utf8'));
const canon = JSON.parse(readFileSync(new URL('../../game/content/canon.v1.json', import.meta.url), 'utf8'));
const FACTIONS = new Set(turnos.factions.map(entry => entry.id));
const LETTERS = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789'; // no I, O, 0 or 1 to misread
const MAX_ACTIONS = 3000;
const MAX_TURN = 400;
const MAX_OPEN = 12;
const MODE = 'turnos';

export const TURNOS_RULES = turnos.rules;
const validInstall = id => typeof id === 'string' && /^[0-9a-f]{32}$/.test(id);
const validCode = code => typeof code === 'string' && /^[A-Z2-9]{6}$/.test(code);

/** Two to four seats, each faction once, the first played by a person and at least one more person. */
export function seatsValid(seats) {
  if (!Array.isArray(seats) || seats.length < 2 || seats.length > 4) return false;
  const seen = new Set();
  for (const entry of seats) {
    if (!entry || typeof entry !== 'object' || !FACTIONS.has(entry.faction) || seen.has(entry.faction)) return false;
    if (!Number.isInteger(entry.ai) || entry.ai < -1 || entry.ai > 2) return false;
    seen.add(entry.faction);
  }
  return seats[0].ai === -1 && seats.filter(entry => entry.ai === -1).length >= 2;
}

const action = value => value && typeof value === 'object' && !Array.isArray(value) && typeof value.a === 'string';

/** Async 30 Turnos games between friends: a room code, server-checked turns, nudges by listing. */
export class TurnosRooms {
  constructor({ store, verifier, isEnabled = () => false, now = () => new Date() }) {
    Object.assign(this, { store, verifier, isEnabled, now });
  }

  #who(body) {
    if (!validInstall(body?.install_id)) return { error: { ok: false, reason: 'install_invalid', statusCode: 400 } };
    const hash = installHash(body.install_id);
    if (!this.isEnabled(MODE, hash)) return { error: { ok: false, reason: 'closed', statusCode: 200 } };
    return { hash };
  }

  async #room(body, hash) {
    if (!validCode(body?.code)) return { error: { ok: false, reason: 'room_unknown', statusCode: 404 } };
    const room = await this.store.getRoom(body.code);
    if (!room) return { error: { ok: false, reason: 'room_unknown', statusCode: 404 } };
    return { room, me: room.members.indexOf(hash) };
  }

  /** What one member sees: the whole game so far, so the device can rebuild it. */
  view(room, me) {
    return { ok: true, code: room.code, rules: room.rules, canon: canon.canon_id, seed: Number(room.seed), seats: room.seats,
      joined: room.seats.map((entry, i) => entry.ai !== -1 || room.members[i] !== null), me,
      actions: room.actions, version: room.version, seat: room.seat, turn: room.turn, phase: room.phase, winner: room.winner };
  }

  async create(body) {
    const { error, hash } = this.#who(body);
    if (error) return error;
    if (!seatsValid(body.seats)) return { ok: false, reason: 'seats_invalid', statusCode: 400 };
    const open = (await this.store.roomsFor(hash)).filter(room => room.phase !== 'over');
    if (open.length >= MAX_OPEN) return { ok: false, reason: 'too_many_rooms', statusCode: 409 };
    const seats = body.seats.map(entry => ({ faction: entry.faction, ai: entry.ai }));
    const members = seats.map((entry, i) => (i === 0 ? hash : null));
    for (let tries = 0; tries < 8; tries++) {
      const code = Array.from({ length: 6 }, () => LETTERS[randomInt(LETTERS.length)]).join('');
      const room = { code, rules: TURNOS_RULES, seed: randomInt(1, 2147483647), seats, members, actions: [], version: 0, seat: 0, turn: 1, phase: 'play', winner: -1 };
      if (await this.store.insertRoom(room)) return this.view(room, 0);
    }
    return { ok: false, reason: 'service_unavailable', statusCode: 503 };
  }

  /** Takes the first free person's seat, or shows the room again to someone already in it. */
  async join(body) {
    const { error, hash } = this.#who(body);
    if (error) return error;
    const found = await this.#room(body, hash);
    if (found.error) return found.error;
    let { room, me } = found;
    if (me < 0) {
      if (room.phase === 'over') return { ok: false, reason: 'room_over', statusCode: 409 };
      const free = room.seats.findIndex((entry, i) => entry.ai === -1 && room.members[i] === null);
      if (free < 0 || !await this.store.claimSeat(room.code, free, hash)) return { ok: false, reason: 'room_full', statusCode: 409 };
      room = await this.store.getRoom(room.code);
      me = free;
    }
    return this.view(room, me);
  }

  async state(body) {
    const { error, hash } = this.#who(body);
    if (error) return error;
    const found = await this.#room(body, hash);
    if (found.error) return found.error;
    if (found.me < 0) return { ok: false, reason: 'room_unknown', statusCode: 404 };
    return this.view(found.room, found.me);
  }

  /** One member's whole turn. The headless game replays it on top of everything before. */
  async turn(body) {
    const { error, hash } = this.#who(body);
    if (error) return error;
    const found = await this.#room(body, hash);
    if (found.error) return found.error;
    const { room, me } = found;
    if (me < 0) return { ok: false, reason: 'room_unknown', statusCode: 404 };
    if (room.phase === 'over') return { ok: false, reason: 'room_over', statusCode: 409 };
    if (body.version !== room.version) return { ...this.view(room, me), ok: false, reason: 'stale', statusCode: 409 };
    if (room.seat !== me) return { ok: false, reason: 'not_your_turn', statusCode: 409 };
    const moves = body.actions;
    if (!Array.isArray(moves) || moves.length < 1 || moves.length > MAX_TURN || !moves.every(action) ||
      room.actions.length + moves.length > MAX_ACTIONS) {
      return { ok: false, reason: 'turn_invalid', statusCode: 400 };
    }
    let verdict;
    try {
      verdict = await this.verifier.verify({ mode: MODE, check: 'turn', rules: room.rules, canon: canon.canon_id, seed: Number(room.seed),
        seats: room.seats, done: room.actions, turn: moves, seat: me });
    } catch { return { ok: false, reason: 'verify_unavailable', statusCode: 503 }; }
    if (!verdict?.ok) return { ok: false, reason: String(verdict?.reason ?? 'turn_invalid').slice(0, 40), statusCode: 422 };
    const next = { actions: [...room.actions, ...moves], version: room.version + 1, seat: verdict.seat, turn: verdict.turn,
      phase: verdict.phase, winner: verdict.winner };
    if (!await this.store.updateRoom(room.code, room.version, next)) {
      const latest = await this.store.getRoom(room.code);
      return { ...this.view(latest, me), ok: false, reason: 'stale', statusCode: 409 };
    }
    return this.view({ ...room, ...next }, me);
  }

  /** Every room this device is in, most recent first, with whose move it is. */
  async mine(body) {
    const { error, hash } = this.#who(body);
    if (error) return error;
    const rooms = await this.store.roomsFor(hash);
    return { ok: true, rooms: rooms.slice(0, 20).map(room => {
      const me = room.members.indexOf(hash);
      return { code: room.code, me, seat: room.seat, turn: room.turn, phase: room.phase, winner: room.winner,
        factions: room.seats.map(entry => entry.faction), waiting: room.seats.map((entry, i) => entry.ai === -1 && room.members[i] === null),
        your_move: room.phase !== 'over' && room.seat === me };
    }) };
  }
}
