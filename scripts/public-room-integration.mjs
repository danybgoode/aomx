import assert from 'node:assert/strict';
import { resolve } from 'node:path';
import { once } from 'node:events';
import { spawn } from 'node:child_process';
import { MemoryMatchStore } from '../src/multiplayer/store.mjs';
import { MatchSession } from '../src/multiplayer/session.mjs';
import { PublicRoomHub } from '../src/multiplayer/rooms.mjs';
import { GodotMatchWorker } from '../src/multiplayer/worker.mjs';
import { serveMatch } from '../src/multiplayer/http.mjs';
import { ROOM_MAPS, SkirmishVersions, TEAM_ROOM_MAPS } from '../src/multiplayer/versions.mjs';

const godotBin = process.env.GODOT_BIN;
if (!godotBin) throw new Error('GODOT_BIN is required');
const store = new MemoryMatchStore();
const workerFactory = () => new GodotMatchWorker({ godotBin, gamePath: resolve('game') }).start();
const legacySession = new MatchSession({ store, evaluateAdmission: () => false, workerFactory });
const hub = new PublicRoomHub({ legacySession, records: store, workerFactory, tickMs: 1000 });
const server = serveMatch(hub, { port: 0, trustProxyClientIp: true, allowedWebOrigins: ['https://html-classic.itch.zone'] });
await once(server, 'listening');
const origin = `http://127.0.0.1:${server.address().port}`;
// Each caller comes from its own address, so a run of many rooms is not taken for one eager person.
let caller = 0;
const post = async (path, body, token) => {
  const response = await fetch(origin + path, { method: 'POST', headers: {
    origin: 'https://html-classic.itch.zone', 'content-type': 'application/json', 'x-aomx-client-ip': `10.0.0.${++caller % 250 + 1}`, ...(token ? { 'x-aomx-match-token': token } : {}) },
  body: JSON.stringify(body) });
  return response.json();
};
try {
  // Every map a room can be played on, with two real clients: each one has to see its own side of it.
  const play = async map => {
    const first = await post('/v1/match/create', {
      player_id: `${map}0001`, map_id: map, map_hash: SkirmishVersions.mapHash(map), ...SkirmishVersions.public() });
    assert(first.ok, JSON.stringify(first));
    const second = await post('/v1/match/join', { invite_code: first.room_code,
      player_id: `${map}0002`, ...SkirmishVersions.public() });
    assert(second.ok, JSON.stringify(second));
    assert.equal(first.match_id, second.match_id);
    assert.deepEqual([first.side, second.side], [0, 1]);
    assert.equal(second.map_id, map);
    const state = await fetch(origin + '/v1/match/state', { headers: {
      'x-aomx-match-token': first.token } }).then(response => response.json());
    assert(state.ok && state.state);
    assert.equal(state.state.balances[1].varos, 0);
    await look(first, map, [0, 1]);
    return first;
  };
  // The game itself, once per chair: it joins with the code and has to find itself at home.
  const look = async (first, map, sides) => {
    const clients = await Promise.all(sides.map(async (side, at) => {
      const child = spawn(godotBin, ['--headless', '--path', resolve('game'),
        '--script', 'res://tests/multiplayer_client_online_test.gd'], { env: { ...process.env,
        AOMX_TEST_MATCH_ENDPOINT: origin, AOMX_TEST_MATCH_CODE: first.room_code,
        AOMX_TEST_MATCH_PLAYER: `${map}000${at + 1}`, AOMX_TEST_EXPECT_SIDE: String(side), AOMX_TEST_EXPECT_MAP: map },
      stdio: ['ignore', 'pipe', 'pipe'] });
      let output = '';
      child.stdout.on('data', chunk => { output += chunk; });
      child.stderr.on('data', chunk => { output += chunk; });
      const [code] = await once(child, 'exit');
      assert.equal(code, 0, output);
      assert.match(output, /AOMX_CLIENT_PASS/);
      return true;
    }));
    assert(clients.every(Boolean));
  };
  const rooms = await Promise.all(ROOM_MAPS.map(play));
  // Two against two: four people, then three and the computer.
  // All at once, on top of the rooms above: more than the real limits allow.
  hub.maxRooms = 20;
  hub.maxPlaying = 10;
  hub.maxTeamsPlaying = 10;
  const four = async (map, people) => {
    const versions = SkirmishVersions.public();
    const first = await post('/v1/match/create', { player_id: `${map}0001`, team: true, map_id: map, map_hash: SkirmishVersions.teamHash(map), ...versions });
    assert(first.ok, JSON.stringify(first));
    const sides = [0];
    for (let n = 2; n <= people; n++) {
      const joined = await post('/v1/match/join', { invite_code: first.room_code, player_id: `${map}000${n}`, ...versions });
      assert(joined.ok, JSON.stringify(joined));
      sides.push(joined.side);
    }
    const begun = await post('/v1/match/begin', {}, first.token);
    assert(begun.ok, JSON.stringify(begun));
    await look(first, map, sides);
    return sides.length;
  };
  const people = await Promise.all(TEAM_ROOM_MAPS.map((map, at) => four(map, at ? 4 : 3)));
  const first = rooms[0];
  const creator = spawn(godotBin, ['--headless', '--path', resolve('game'),
    '--script', 'res://tests/public_room_client_online_test.gd'], { env: { ...process.env,
    AOMX_TEST_MATCH_ENDPOINT: origin }, stdio: ['ignore', 'pipe', 'pipe'] });
  let creatorOutput = '';
  creator.stdout.on('data', chunk => { creatorOutput += chunk; });
  creator.stderr.on('data', chunk => { creatorOutput += chunk; });
  const [creatorCode] = await once(creator, 'exit');
  assert.equal(creatorCode, 0, creatorOutput);
  assert.match(creatorOutput, /AOMX_ROOM_CREATED [A-Za-z0-9_-]{24}/);
  process.stdout.write(JSON.stringify({ ok: true, match_id: first.match_id,
    room_code_length: first.room_code.length, native_clients: 2 * rooms.length, team_clients: people, maps: ROOM_MAPS,
    native_room_creation: true, fog_redacted: true }) + '\n');
} finally {
  hub.close();
  await new Promise(resolve => server.close(resolve));
}
