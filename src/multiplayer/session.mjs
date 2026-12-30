import { randomBytes } from 'node:crypto';
import { SkirmishVersions } from './versions.mjs';

const accessToken = () => randomBytes(32).toString('base64url');
const MATCH_ID = /^online_[0-9a-f]{32}$/;
const COMMAND_KINDS = new Set(['move', 'gather', 'attack_move', 'build', 'attack', 'assist',
  'repair', 'cancel', 'train', 'research', 'advance', 'stop', 'hold', 'plant', 'steal', 'rally', 'auto_renew', 'metro',
  'trick', 'mole', 'exchange']);

// Two against two: 0 and 2 are one team, 1 and 3 the other. The first friend in sits beside whoever opened the room.
const TEAM_ORDER = [0, 2, 1, 3];
const TEAM_FACTIONS = ['regios', 'oaxaquenos', 'poblanos', 'veracruzanos'];
// Not seen for this long when the match starts: the computer keeps the chair until they show up.
const AWAY_MS = 10_000;
// Not seen for this long while waiting: whoever is still here may have the chair. Sending the code from a phone takes a while.
const LEFT_MS = 120_000;
// Ten seconds: over a slow connection an order that arrives late is still wanted.
const STALE_TICKS = 100;
const SEQUENCE_GAP = 1000;

export class MatchSession {
  constructor({ store, workerFactory, evaluateAdmission, now = () => Date.now(),
    reconnectMs = 60000, tickMs = 100, maxTicks = 100000, mapId = 'la_roma', team = false } = {}) {
    if (!store || !workerFactory || !evaluateAdmission) throw new Error('match dependencies missing');
    if (!(team ? SkirmishVersions.teamHash(mapId) : SkirmishVersions.mapHash(mapId))) throw new Error('match map unsupported');
    this.mapId = mapId;
    this.store = store;
    this.workerFactory = workerFactory;
    this.evaluateAdmission = evaluateAdmission;
    this.now = now;
    this.reconnectMs = reconnectMs;
    this.tickMs = tickMs;
    this.maxTicks = maxTicks;
    this.seed = 1;
    this.matchId = 'online_' + randomBytes(16).toString('hex');
    this.status = 'waiting';
    this.team = team;
    this.slots = team ? [null, null, null, null] : [null, null];
    this.seatChanges = [];
    this.lastState = null;
    this.acceptedCommands = [];
    this.checkpoints = [];
    this.terminal = null;
    this.busyTick = false;
    this.orderQueue = Promise.resolve();
    this.joinQueue = Promise.resolve();
    this.replayStreams = new Map();
    this.joined = 0;
  }

  join(request = {}) {
    const result = this.joinQueue.then(() => this.#join(request));
    this.joinQueue = result.catch(() => {});
    return result;
  }

  async #join({ invite_code: code, player_id: playerId, ...versions } = {}) {
    if (!SkirmishVersions.matches(versions)) return { ok: false, reason: 'version_mismatch', statusCode: 409 };
    // A verified replacement code for this installation must reclaim its slot.
    const sameSlot = this.slots.some(slot => slot?.playerId === playerId);
    if ((this.status === 'complete' || this.status === 'no_result') && !sameSlot) return { ok: false, reason: 'match_closed', statusCode: 409 };
    if (!sameSlot && this.slots.every(Boolean)) return { ok: false, reason: 'match_full', statusCode: 409 };
    if (!sameSlot && !this.evaluateAdmission(playerId)) return { ok: false, reason: 'match_disabled', statusCode: 403 };
    // A full table gives away the chair of whoever left long ago.
    if (!sameSlot && this.slots.every(Boolean)) for (const side of [3, 1, 2, 0]) this.#clear(side);
    const claimed = await this.store.claimInvite(code, playerId);
    if (!claimed.ok) return { ...claimed, statusCode: 401 };
    let side = this.slots.findIndex(slot => slot?.playerId === playerId);
    if (side < 0) side = (this.team ? TEAM_ORDER : [0, 1]).find(at => this.slots[at] === null) ?? -1;
    if (side < 0) return { ok: false, reason: 'match_full', statusCode: 409 };
    const current = this.slots[side];
    if (!this.team && current && this.status === 'playing' && this.now() - current.lastSeen > this.reconnectMs) {
      await this.#expire();
    }
    const token = accessToken();
    this.slots[side] = { codeHash: claimed.codeHash, playerId, token, lastSeen: this.now(),
      nextSequence: current?.nextSequence ?? 1, lastOrder: current?.lastOrder ?? null,
      joinedAt: current?.joinedAt ?? this.joined++, computer: current?.computer ?? this.status === 'playing' };
    // Back from a lost connection, or late to the party: the computer gets up.
    if (this.slots[side].computer && this.status === 'playing') await this.#hand(side, false);
    // Two friends start as soon as both are in. Four pick their sides first, and whoever opened the room starts it.
    if (!this.team && this.slots.every(Boolean) && this.status === 'waiting') await this.#start();
    return { ok: true, match_id: this.matchId, side, team_id: side % 2, token,
      status: this.status, next_sequence: this.slots[side].nextSequence,
      reconnect_seconds: this.reconnectMs / 1000, terminal: this.terminal,
      map_id: this.mapId, map_hash: this.team ? SkirmishVersions.teamHash(this.mapId) : SkirmishVersions.mapHash(this.mapId),
      ...(this.team ? { team: true, seats: this.#seats(side) } : {}),
      ...SkirmishVersions.public() };
  }

  // Who sits where, without saying who anybody is.
  #seats(side) {
    const host = this.#hostSide();
    return this.slots.map((slot, at) => ({ taken: Boolean(slot), you: at === side, host: at === host,
      computer: this.status !== 'waiting' && (!slot || slot.computer), club: TEAM_FACTIONS[at] }));
  }

  // Whoever has been in the room the longest, among those still there.
  #hostSide() {
    const here = this.slots.map((slot, side) => ({ slot, side })).filter(({ slot }) => slot);
    const awake = here.filter(({ slot }) => this.now() - slot.lastSeen <= this.reconnectMs);
    return (awake.length ? awake : here).sort((a, b) => a.slot.joinedAt - b.slot.joinedAt)[0]?.side ?? -1;
  }

  #away(slot, limit = AWAY_MS) { return this.now() - slot.lastSeen > limit; }

  #clear(side, mine = -1) {
    const slot = this.slots[side];
    if (this.team && this.status === 'waiting' && slot && side !== mine && this.#away(slot, LEFT_MS)) {
      this.slots[side] = null;
      this.store.release?.(slot.playerId);
    }
  }

  // The people in this room who are still there, for a room that is only waiting.
  awake() { return this.slots.some(slot => slot && !this.#away(slot, LEFT_MS)); }

  #queued(work) {
    const result = this.joinQueue.then(work);
    this.joinQueue = result.catch(() => {});
    return result;
  }

  // Before the match: move to an empty chair.
  sit(token, wanted) {
    return this.#queued(() => {
      const access = this.#slot(token);
      if (!access) return { ok: false, reason: 'unauthorized', statusCode: 401 };
      if (!this.team || this.status !== 'waiting') return { ok: false, reason: 'match_started', statusCode: 409 };
      if (!Number.isInteger(wanted) || wanted < 0 || wanted > 3) return { ok: false, reason: 'seat_invalid', statusCode: 400 };
      this.#clear(wanted, access.side);
      if (wanted !== access.side) {
        if (this.slots[wanted]) return { ok: false, reason: 'seat_taken', statusCode: 409 };
        this.slots[wanted] = access.slot;
        this.slots[access.side] = null;
      }
      access.slot.lastSeen = this.now();
      return { ok: true, side: wanted, seats: this.#seats(wanted) };
    });
  }

  // Whoever opened the room starts it. The computer takes the empty chairs.
  begin(token) {
    return this.#queued(async () => {
      const access = this.#slot(token);
      if (!access) return { ok: false, reason: 'unauthorized', statusCode: 401 };
      if (!this.team || this.status !== 'waiting') return { ok: false, reason: 'match_started', statusCode: 409 };
      access.slot.lastSeen = this.now();
      if (access.side !== this.#hostSide()) return { ok: false, reason: 'not_the_host', statusCode: 403 };
      if (!this.slots.some((slot, side) => slot && side !== access.side && !this.#away(slot))) return { ok: false, reason: 'nobody_else_yet', statusCode: 409 };
      await this.#start();
      return { ok: this.status === 'playing', reason: this.terminal?.reason ?? 'started', status: this.status,
        statusCode: this.status === 'playing' ? 200 : 503 };
    });
  }

  // A chair changes hands between a person and the computer, in line with the orders so a replay can repeat it.
  #hand(side, computer) {
    const result = this.orderQueue.then(async () => {
      if (this.status !== 'playing' || this.slots[side].computer === computer && computer) return;
      const answer = await this.worker.request({ type: 'seat', side, computer });
      if (!answer.ok) throw new Error('worker_seat_failed');
      this.slots[side].computer = computer;
      this.seatChanges.push({ tick: answer.tick, side, computer });
    });
    this.orderQueue = result.catch(() => {});
    return result;
  }

  async #start() {
    try {
      this.worker = await this.workerFactory();
      const empty = this.team ? this.slots.flatMap((slot, side) => !slot || this.#away(slot) ? [side] : []) : [];
      const init = await this.worker.request({ type: 'init', map_id: this.mapId, seed: this.seed,
        factions: this.#factions(), ...(this.team ? { team: true, computers: empty } : {}) });
      this.seatChanges = empty.map(side => ({ tick: 0, side, computer: true }));
      for (const side of empty) if (this.slots[side]) this.slots[side].computer = true;
      // Only La Roma's content hash is the file's own; the other maps are laid over it, and their file was compared at the door.
      if (!init.ok || (this.mapId === 'la_roma' && init.content_hash !== SkirmishVersions.contentHash) ||
        init.game_version !== SkirmishVersions.game) throw new Error('match_init_version_mismatch');
      this.lastState = init;
      this.checkpoints.push({ tick: 0, hash: init.hash });
      // Time spent waiting for an opponent is not part of the reconnect window.
      const startedAt = this.now();
      for (const slot of this.slots) if (slot) slot.lastSeen = startedAt;
      this.status = 'playing';
      this.interval = setInterval(() => this.tick().catch(() => this.#expire('worker_unavailable')), this.tickMs);
      this.interval.unref?.();
    } catch (error) {
      this.worker?.close();
      this.worker = null;
      this.status = 'no_result';
      this.terminal = { reason: error.message === 'match_init_version_mismatch'
        ? 'host_version_mismatch' : 'host_unavailable', tick: 0, results: this.#nobody() };
    }
  }

  #factions() { return this.team ? TEAM_FACTIONS.slice(0, 2) : ['regios', 'poblanos']; }

  #nobody() { return this.slots.map(() => null); }

  #slot(token) {
    if (typeof token !== 'string' || token.length < 32) return null;
    const side = this.slots.findIndex(slot => slot?.token === token);
    return side < 0 ? null : { side, slot: this.slots[side] };
  }

  async state(token) {
    const access = this.#slot(token);
    if (!access) return { ok: false, reason: 'unauthorized', statusCode: 401 };
    if (await this.store.isDeleted(access.slot.playerId)) {
      await this.#expire('participant_withdrew');
      return { ok: false, reason: 'unauthorized', statusCode: 401 };
    }
    if (this.status === 'playing') {
      if (!this.team && this.now() - access.slot.lastSeen > this.reconnectMs) {
        await this.#expire();
      } else {
        access.slot.lastSeen = this.now();
        if (access.slot.computer) await this.#hand(access.side, false);
      }
    } else if (this.status === 'waiting') access.slot.lastSeen = this.now();
    return { ok: true, status: this.status, match_id: this.matchId, side: access.side,
      tick: this.lastState?.tick ?? 0, hash: this.lastState?.hash ?? null,
      state: this.lastState?.views?.[access.side] ?? null, terminal: this.terminal,
      ...(this.team ? { seats: this.#seats(access.side) } : {}) };
  }

  order(token, order = {}) {
    const result = this.orderQueue.then(() => this.#order(token, order));
    this.orderQueue = result.catch(() => {});
    return result;
  }

  async #order(token, order) {
    const access = this.#slot(token);
    if (!access) return { ok: false, reason: 'unauthorized', statusCode: 401 };
    if (await this.store.isDeleted(access.slot.playerId)) {
      await this.#expire('participant_withdrew');
      return { ok: false, reason: 'unauthorized', statusCode: 401 };
    }
    if (this.status !== 'playing') return { ok: false, reason: 'match_not_playing', statusCode: 409 };
    if (this.team && access.slot.computer) return { ok: false, reason: 'computer_has_your_seat', statusCode: 409 };
    if (!this.team && this.now() - access.slot.lastSeen > this.reconnectMs) {
      await this.#expire();
      return { ok: false, reason: 'reconnect_expired', statusCode: 409 };
    }
    const { match_id: matchId, side, expected_tick: expectedTick,
      sequence, kind, actor_id: actorId, target } = order;
    if (matchId !== this.matchId || side !== access.side) {
      return { ok: false, reason: 'wrong_match_or_slot', statusCode: 403 };
    }
    if (!Number.isSafeInteger(sequence) || sequence < 1 || !Number.isSafeInteger(expectedTick) ||
      expectedTick < 0 || !COMMAND_KINDS.has(kind) ||
      !Number.isSafeInteger(actorId) || actorId < 1 || target === undefined) {
      return { ok: false, reason: 'invalid_order', statusCode: 400 };
    }
    const payload = JSON.stringify({ kind, actorId, target, expectedTick });
    if (sequence === access.slot.nextSequence - 1 && access.slot.lastOrder?.payload === payload) {
      return { ...access.slot.lastOrder.response, duplicate: true };
    }
    // A client counts past an order that was refused before it reached the match, so a gap is fine. Going back is not.
    const next = access.slot.nextSequence;
    if (sequence < next || sequence > next + SEQUENCE_GAP) return { ok: false, reason: 'sequence_mismatch', next_sequence: next, statusCode: 409 };
    if (expectedTick > this.lastState.tick || this.lastState.tick - expectedTick > STALE_TICKS) {
      return { ok: false, reason: 'stale_order', statusCode: 409 };
    }
    const response = await this.worker.request({ type: 'order', side: access.side,
      kind, actor_id: actorId, target });
    const answer = { ok: Boolean(response.ok), reason: response.reason,
      sequence, tick: response.tick, hash: response.hash };
    access.slot.nextSequence = sequence + 1;
    access.slot.lastOrder = { payload, response: answer };
    access.slot.lastSeen = this.now();
    if (response.ok) this.acceptedCommands.push({ schema_version: SkirmishVersions.commandSchema,
      issued_tick: response.tick, sequence: response.sequence, side: access.side,
      kind, actor_id: actorId, target });
    return answer;
  }

  async tick() {
    if (this.status !== 'playing' || this.busyTick) return;
    this.busyTick = true;
    try {
      for (const slot of this.slots.filter(Boolean)) {
        if (await this.store.isDeleted(slot.playerId)) return await this.#expire('participant_withdrew');
      }
      const gone = this.slots.flatMap((slot, side) => slot && this.now() - slot.lastSeen > this.reconnectMs ? [side] : []);
      // One of two leaving ends it. In a match of four the computer sits down, until nobody is left to play for.
      if (gone.length && (!this.team || gone.length === this.slots.filter(Boolean).length)) return await this.#expire();
      for (const side of gone) if (!this.slots[side].computer) await this.#hand(side, true);
      if (this.lastState?.tick >= this.maxTicks) return await this.#expire('match_time_limit');
      const state = await this.worker.request({ type: 'tick' });
      if (!state.ok) throw new Error('worker_tick_failed');
      this.lastState = state;
      if (state.tick % 100 === 0) this.checkpoints.push({ tick: state.tick, hash: state.hash });
      if (state.state.result) await this.#complete(state);
    } finally { this.busyTick = false; }
  }

  async #complete(state) {
    if (this.status !== 'playing') return;
    clearInterval(this.interval);
    const result0 = state.state.result;
    const result1 = result0 === 'win' ? 'loss' : result0 === 'loss' ? 'win' : 'draw';
    this.terminal = { tick: state.tick, reason: state.state.result_reason,
      results: this.slots.map((_, side) => side % 2 ? result1 : result0), hash: state.hash };
    const replay = { format: 'battle-for-la-roma-multiplayer-replay', replay_schema_version: 1,
      match_id: this.matchId, game_version: SkirmishVersions.game,
      content_version: SkirmishVersions.content, content_hash: state.content_hash,
      map_id: this.mapId, factions: this.#factions(), initial_seed: this.seed,
      ...(this.team ? { team: true, seats: this.seatChanges } : {}),
      end_tick: state.tick, commands: this.acceptedCommands, checkpoints: this.checkpoints,
      expected_hash: state.hash, terminal: this.terminal };
    try {
      await this.store.saveRecord({ match_id: this.matchId,
        players: this.slots.flatMap((slot, side) => slot ? [{ player_id: slot.playerId,
          code_hash: slot.codeHash, side }] : []), terminal: this.terminal, replay });
      this.status = 'complete';
    } catch {
      this.status = 'no_result';
      this.terminal = { reason: 'record_unavailable', tick: state.tick, results: this.#nobody() };
    }
    this.worker?.close();
  }

  async #expire(reason = 'reconnect_expired') {
    if (this.status !== 'playing') return;
    clearInterval(this.interval);
    this.status = 'no_result';
    this.terminal = { reason, tick: this.lastState?.tick ?? 0,
      results: this.#nobody() };
    this.worker?.close();
  }

  async replay(code, playerId, matchId) {
    if (!MATCH_ID.test(matchId ?? '')) return { ok: false, reason: 'invalid_match_id', statusCode: 400 };
    const claim = await this.store.verifyInvite(code, playerId);
    if (!claim.ok) return { ...claim, statusCode: 401 };
    const record = await this.store.getRecord(matchId);
    // A newly issued active code can read this installation's retained matches;
    // verifyInvite above requires that code to be bound to this same player.
    if (!record || !record.players.some(player => player.player_id === playerId)) {
      return { ok: false, reason: 'replay_unavailable', statusCode: 404 };
    }
    const side = record.players.find(player => player.player_id === playerId).side;
    if (Buffer.byteLength(JSON.stringify(record.replay)) > 16 * 1024 * 1024) {
      return { ok: false, reason: 'replay_too_large', statusCode: 413 };
    }
    for (const [key, stream] of this.replayStreams) {
      if (stream.playerId === playerId && stream.matchId === matchId ||
        this.now() - stream.lastAccess > 15 * 60_000) {
        stream.worker?.close();
        this.replayStreams.delete(key);
      }
    }
    if (this.replayStreams.size >= 2) return { ok: false, reason: 'replay_busy', statusCode: 429 };
    const replayToken = accessToken();
    this.replayStreams.set(replayToken, { record, side, playerId, matchId,
      worker: null, lastIndex: -1, lastFrame: null, lastAccess: this.now(),
      queue: Promise.resolve() });
    return { ok: true, match_id: matchId, side, replay_token: replayToken,
      frame_stride: 10, frame_count: Math.ceil(record.replay.end_tick / 10) + 1,
      end_tick: record.replay.end_tick, terminal: record.terminal };
  }

  replayFrame(token, frameIndex) {
    const stream = this.replayStreams.get(token);
    if (!stream) return Promise.resolve({ ok: false, reason: 'unauthorized', statusCode: 401 });
    const result = stream.queue.then(() => this.#replayFrame(stream, frameIndex));
    stream.queue = result.catch(() => {});
    return result;
  }

  async #replayFrame(stream, frameIndex) {
    if (!await this.#replayAvailable(stream)) return this.#closeReplay(stream);
    if (this.now() - stream.lastAccess > 15 * 60_000) {
      stream.worker?.close();
      for (const [key, value] of this.replayStreams) if (value === stream) this.replayStreams.delete(key);
      return { ok: false, reason: 'replay_expired', statusCode: 401 };
    }
    const endTick = stream.record.replay.end_tick;
    const maxIndex = Math.ceil(endTick / 10);
    if (!Number.isSafeInteger(frameIndex) || frameIndex < 0 || frameIndex > maxIndex) {
      return { ok: false, reason: 'replay_frame_invalid', statusCode: 400 };
    }
    stream.lastAccess = this.now();
    if (frameIndex === stream.lastIndex) return stream.lastFrame;
    if (frameIndex !== stream.lastIndex + 1) {
      return { ok: false, reason: 'replay_frame_out_of_order', statusCode: 409 };
    }
    try {
      if (!stream.worker) {
        stream.worker = await this.workerFactory();
        const opened = await stream.worker.request({ type: 'replay_init',
          recording: stream.record.replay });
        if (!opened.ok) return { ok: false, reason: opened.reason,
          first_divergent_tick: opened.first_divergent_tick, statusCode: 409 };
        stream.lastState = opened;
      } else {
        const targetTick = Math.min(endTick, frameIndex * 10);
        const advanced = await stream.worker.request({ type: 'replay_step', target_tick: targetTick });
        if (!advanced.ok) return { ok: false, reason: advanced.reason,
          first_divergent_tick: advanced.first_divergent_tick, statusCode: 409 };
        stream.lastState = advanced;
      }
      const frame = { ok: true, match_id: stream.matchId, side: stream.side,
        frame_index: frameIndex, tick: stream.lastState.tick,
        state: stream.lastState.views[stream.side],
        terminal: frameIndex === maxIndex ? stream.record.terminal : null };
      stream.lastIndex = frameIndex;
      stream.lastFrame = frame;
      if (!await this.#replayAvailable(stream)) return this.#closeReplay(stream);
      if (frameIndex === maxIndex) { stream.worker.close(); stream.worker = null; }
      return frame;
    } catch {
      stream.worker?.close();
      stream.worker = null;
      return { ok: false, reason: 'replay_unavailable', statusCode: 503 };
    }
  }

  async #replayAvailable(stream) {
    if (!await this.store.getRecord(stream.matchId)) return false;
    for (const player of stream.record.players) {
      if (await this.store.isDeleted(player.player_id)) return false;
    }
    return true;
  }

  #closeReplay(stream) {
    stream.worker?.close();
    for (const [key, value] of this.replayStreams) if (value === stream) this.replayStreams.delete(key);
    return { ok: false, reason: 'replay_unavailable', statusCode: 404 };
  }

  close() {
    clearInterval(this.interval);
    this.worker?.close();
    for (const stream of this.replayStreams.values()) stream.worker?.close();
    this.replayStreams.clear();
  }
}
