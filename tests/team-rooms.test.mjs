import test from 'node:test';
import assert from 'node:assert/strict';
import { PublicRoomHub } from '../src/multiplayer/rooms.mjs';
import { MemoryMatchStore } from '../src/multiplayer/store.mjs';
import { ROOM_MAPS, SkirmishVersions, TEAM_ROOM_MAPS } from '../src/multiplayer/versions.mjs';

const versions = SkirmishVersions.public();
const setup = (options = {}) => {
  let clock = 1_000_000;
  const seen = [];
  const records = new MemoryMatchStore();
  const legacySession = { async join() { return { ok: false, reason: 'invite_invalid' }; }, async state() { return { ok: false }; }, close() {} };
  let tick = 0; let result = '';
  const workerFactory = async () => ({ async request(message) {
    seen.push(message);
    if (message.type === 'init') return { ok: true, content_hash: 'laid-over', game_version: SkirmishVersions.game, tick: 0, hash: 'h0', views: [0, 1, 2, 3].map(side => ({ side })) };
    if (message.type === 'tick') { tick++; return { ok: true, tick, hash: `h${tick}`, content_hash: 'laid-over', state: { result, result_reason: result && 'conquest' }, views: [0, 1, 2, 3].map(side => ({ side })) }; }
    if (message.type === 'seat') return { ok: true, tick };
    return { ok: true, reason: 'accepted', tick, sequence: 1, hash: 'h' };
  }, close() {} });
  const hub = new PublicRoomHub({ legacySession, records, workerFactory, now: () => clock, tickMs: 3_600_000, ...options });
  const create = (player, map = 'insurgentes') => hub.create({ player_id: player, team: true, map_id: map, map_hash: SkirmishVersions.teamHash(map), ...versions });
  const join = (code, player) => hub.join({ invite_code: code, player_id: player, ...versions });
  return { hub, records, seen, create, join, pass: ms => { clock += ms; }, win: how => { result = how; },
    session: token => hub.tokens.get(token).session };
};

test('a room for four seats friends together, lets them change chairs and starts when the host says', async () => {
  const { hub, seen, create, join } = setup();
  const host = await create('player0001');
  assert.equal(host.ok, true);
  assert.deepEqual([host.side, host.team, host.status], [0, true, 'waiting']);
  assert.equal((await hub.begin(host.token)).reason, 'nobody_else_yet');
  const friend = await join(host.room_code, 'player0002');
  assert.deepEqual([friend.side, friend.team_id, friend.map_hash], [2, 0, SkirmishVersions.teamHash('insurgentes')]);
  assert.equal((await hub.sit(friend.token, 0)).reason, 'seat_taken');
  assert.equal((await hub.sit(friend.token, 9)).reason, 'seat_invalid');
  const moved = await hub.sit(friend.token, 3);
  assert.deepEqual([moved.ok, moved.side, moved.seats[3].you, moved.seats[2].taken], [true, 3, true, false]);
  assert.equal((await hub.begin(friend.token)).reason, 'not_the_host');
  const waiting = await hub.state(host.token);
  assert.deepEqual(waiting.seats.map(seat => seat.taken), [true, false, false, true]);
  assert.equal(JSON.stringify(waiting).includes('player000'), false, 'nobody learns who anybody is');
  assert.equal((await hub.begin(host.token)).ok, true);
  assert.deepEqual(seen[0].computers, [1, 2]);
  assert.equal(seen[0].team, true);
  const playing = await hub.state(friend.token);
  assert.deepEqual([playing.side, playing.status, playing.state.side], [3, 'playing', 3]);
  assert.deepEqual(playing.seats.map(seat => seat.computer), [false, true, true, false]);
  assert.equal((await hub.sit(host.token, 1)).reason, 'match_started');
  const late = await join(host.room_code, 'player0009');
  assert.deepEqual([late.side, late.status], [2, 'playing'], 'a late friend takes the chair the computer was keeping');
  assert.deepEqual(seen.at(-1), { type: 'seat', side: 2, computer: false });
  hub.close();
});

test('four people fill the room and a fifth stays out', async () => {
  const { hub, seen, create, join } = setup();
  const host = await create('player0001');
  const sides = [];
  for (const n of [2, 3, 4]) sides.push((await join(host.room_code, `player000${n}`)).side);
  assert.deepEqual(sides, [2, 1, 3]);
  assert.equal((await hub.state(host.token)).status, 'waiting', 'a full room still waits for its host');
  assert.equal((await join(host.room_code, 'player0005')).ok, false);
  assert.equal((await hub.begin(host.token)).ok, true);
  assert.deepEqual(seen[0].computers, []);
  hub.close();
});

test('the computer keeps a lost chair warm, gives it back, and the replay knows both', async () => {
  const { hub, records, seen, create, join, pass, win, session } = setup();
  const host = await create('player0001');
  const friend = await join(host.room_code, 'player0002');
  await hub.begin(host.token);
  const match = session(host.token);
  await match.tick();
  pass(50_000); await hub.state(host.token); await match.tick();
  assert.equal(seen.filter(message => message.type === 'seat').length, 0);
  pass(15_000); await hub.state(host.token); await match.tick();
  assert.deepEqual(seen.filter(message => message.type === 'seat'), [{ type: 'seat', side: 2, computer: true }]);
  assert.equal((await hub.state(host.token)).seats[2].computer, true);
  assert.equal(match.status, 'playing', 'three others go on playing');
  const back = await hub.state(friend.token);
  assert.equal(back.seats[2].computer, false);
  assert.equal((await hub.order(friend.token, { match_id: match.matchId, side: 2, expected_tick: 1, sequence: 1, kind: 'stop', actor_id: 3, target: null })).ok, true);
  win('loss'); await match.tick();
  const done = await hub.state(friend.token);
  assert.deepEqual([done.status, done.terminal.results], ['complete', ['loss', 'win', 'loss', 'win']]);
  const record = await records.getRecord(match.matchId);
  assert.deepEqual(record.players.map(player => player.side), [0, 2]);
  assert.equal(record.replay.team, true);
  assert.deepEqual(record.replay.seats.map(({ side, computer }) => [side, computer]), [[1, true], [3, true], [2, true], [2, false]]);
  hub.close();
});

test('with nobody left there is no result', async () => {
  const { hub, create, join, pass, session } = setup();
  const host = await create('player0001');
  await join(host.room_code, 'player0002');
  await hub.begin(host.token);
  const match = session(host.token);
  pass(61_000); await match.tick();
  assert.deepEqual([match.status, match.terminal.results], ['no_result', [null, null, null, null]]);
  hub.close();
});

test('rooms for four respect the host limit and the maps with four homes', async () => {
  const { hub, create, join } = setup({ maxPlaying: 1 });
  assert.deepEqual(TEAM_ROOM_MAPS.filter(map => !ROOM_MAPS.includes(map)), []);
  assert.equal((await hub.create({ player_id: 'player0001', team: true, map_id: 'la_roma', ...versions })).reason, 'map_invalid');
  assert.equal((await hub.create({ player_id: 'player0001', team: true, map_id: 'estadio', map_hash: SkirmishVersions.mapHash('estadio'), ...versions })).reason, 'version_mismatch');
  const a = await create('player0001'); await join(a.room_code, 'player0002');
  const b = await create('player0003', 'castillo'); await join(b.room_code, 'player0004');
  assert.equal((await hub.begin(a.token)).ok, true);
  assert.equal((await hub.begin(b.token)).reason, 'rooms_busy');
  assert.equal((await hub.begin('nonsense')).reason, 'unauthorized');
  hub.close();
});
