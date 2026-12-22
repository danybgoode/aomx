import assert from 'node:assert/strict';
import { resolve } from 'node:path';
import { once } from 'node:events';
import { spawn } from 'node:child_process';
import { MemoryMatchStore } from '../src/multiplayer/store.mjs';
import { MatchSession } from '../src/multiplayer/session.mjs';
import { GodotMatchWorker } from '../src/multiplayer/worker.mjs';
import { serveMatch } from '../src/multiplayer/http.mjs';
import { SkirmishVersions } from '../src/multiplayer/versions.mjs';

const godotBin = process.env.GODOT_BIN;
if (!godotBin) throw new Error('GODOT_BIN is required');
const store = new MemoryMatchStore();
const codes = ['a'.repeat(32), 'b'.repeat(32)];
codes.forEach(code => store.addInvite(code));
const session = new MatchSession({ store, evaluateAdmission: () => true, tickMs: 1000,
  workerFactory: () => new GodotMatchWorker({ godotBin, gamePath: resolve('game') }).start()
    .catch(error => { process.stderr.write(`worker start: ${error.message}\n`); throw error; }) });
const server = serveMatch(session, { port: 0 });
await once(server, 'listening');
const origin = `http://127.0.0.1:${server.address().port}`;
const post = async (path, data, token = '') => {
  const response = await fetch(origin + path, { method: 'POST', headers: {
    'content-type': 'application/json', ...(token ? { 'x-aomx-match-token': token } : {}) },
  body: JSON.stringify(data) });
  return response.json();
};
const state = async token => (await fetch(origin + '/v1/match/state', {
  headers: { 'x-aomx-match-token': token } })).json();
try {
  const joins = await Promise.all(codes.map((invite_code, side) => post('/v1/match/join', {
    invite_code, player_id: `player000${side + 1}`, ...SkirmishVersions.public() })));
  if (!joins.every(join => join.ok)) throw new Error(`joins_failed:${JSON.stringify(joins)}`);
  assert.deepEqual(joins.map(join => join.side), [0, 1]);
  assert(joins.every(join => join.ok));
  const [left, right] = await Promise.all(joins.map(join => state(join.token)));
  assert(left.ok && right.ok);
  assert.equal(left.hash, right.hash);
  assert.equal(left.state.balances[1].varos, 0);
  assert.equal(right.state.balances[0].varos, 0);
  assert.equal(left.state.explored[1].length, 0);
  assert.equal(right.state.explored[0].length, 0);
  const ownedActor = left.state.entities.find(entity => entity.side === 0 && entity.kind === 'worker');
  const envelope = { match_id: joins[0].match_id, expected_tick: left.tick };
  const foreign = await post('/v1/match/order', { ...envelope, side: 1, sequence: 1, kind: 'stop',
    actor_id: ownedActor.id, target: '' }, joins[1].token);
  assert.equal(foreign.ok, false);
  const accepted = await post('/v1/match/order', { ...envelope, side: 0, sequence: 1, kind: 'stop',
    actor_id: ownedActor.id, target: '' }, joins[0].token);
  if (!accepted.ok) throw new Error(`order_failed:${JSON.stringify(accepted)}`);
  assert(accepted.ok);
  const duplicate = await post('/v1/match/order', { ...envelope, side: 0, sequence: 1, kind: 'stop',
    actor_id: ownedActor.id, target: '' }, joins[0].token);
  assert(duplicate.ok && duplicate.duplicate);
  // Every order the client can send has to get through, and meeting points stay private.
  const home = left.state.entities.find(entity => entity.side === 0 && entity.kind === 'command_post');
  const send = (sequence, kind, actor_id, target) => post('/v1/match/order',
    { ...envelope, side: 0, sequence, kind, actor_id, target }, joins[0].token);
  const [x, y] = home.pos;
  let planted;
  let sequence = 2;
  for (const spot of [[x + 3, y], [x + 3, y + 1], [x, y + 3], [x + 1, y + 3], [x + 3, y + 3]]) {
    planted = await send(sequence++, 'plant', ownedActor.id, spot);
    if (planted.ok) break;
  }
  assert(planted.ok, `plant_failed:${JSON.stringify(planted)}`);
  const rallied = await send(sequence++, 'rally', home.id, [x + 4, y + 4]);
  assert(rallied.ok, `rally_failed:${JSON.stringify(rallied)}`);
  const renewal = await send(sequence++, 'auto_renew', home.id, 'off');
  assert(renewal.ok, `auto_renew_failed:${JSON.stringify(renewal)}`);
  const steal = await send(sequence++, 'steal', ownedActor.id, ownedActor.id);
  assert.notEqual(steal.reason, 'invalid_order');
  // The Metro and the age cards reach the rules, which say no for their own reasons.
  const ride = await send(sequence++, 'metro', ownedActor.id, [3, 14]);
  assert.equal(ride.reason, 'metro_closed', JSON.stringify(ride));
  const early = await send(sequence, 'advance', home.id, 'fotocopias');
  assert.equal(early.reason, 'building_prerequisite_missing', JSON.stringify(early));
  await new Promise(done => setTimeout(done, 1500)); // the state is published on the next tick
  const [mine, theirs] = await Promise.all(joins.map(join => state(join.token)));
  assert.deepEqual(mine.state.entities.find(entity => entity.id === home.id).rally, [x + 4, y + 4]);
  assert.deepEqual(mine.state.field_renewal, [false, true]);
  assert.deepEqual(theirs.state.field_renewal, [true, true]);
  assert.deepEqual(mine.state.age_cards, [[], []]);
  assert.deepEqual(theirs.state.metro_riders, []);
  assert(theirs.state.entities.filter(entity => entity.side === 0).every(entity => entity.rally[0] === -1));
  const rejoin = await post('/v1/match/join', { invite_code: codes[0],
    player_id: 'player0001', ...SkirmishVersions.public() });
  assert(rejoin.ok && rejoin.side === 0 && rejoin.token !== joins[0].token);
  assert.equal((await state(joins[0].token)).ok, false);
  assert((await state(rejoin.token)).ok);
  await Promise.all([0, 1].map(async side => {
    const native = spawn(godotBin, ['--headless', '--path', resolve('game'),
      '--script', 'res://tests/multiplayer_client_online_test.gd'], { env: { ...process.env,
      AOMX_TEST_MATCH_ENDPOINT: origin, AOMX_TEST_MATCH_CODE: codes[side],
      AOMX_TEST_MATCH_PLAYER: `player000${side + 1}`, AOMX_TEST_EXPECT_SIDE: String(side) },
    stdio: ['ignore', 'pipe', 'pipe'] });
    let nativeOutput = '';
    native.stdout.on('data', chunk => { nativeOutput += chunk; });
    native.stderr.on('data', chunk => { nativeOutput += chunk; });
    const [nativeCode] = await once(native, 'exit');
    assert.equal(nativeCode, 0, nativeOutput);
    assert.match(nativeOutput, /AOMX_CLIENT_PASS/);
  }));
  process.stdout.write(JSON.stringify({ ok: true, match_id: joins[0].match_id,
    tick: left.tick, accepted_sequence: accepted.sequence, fog_redacted: true,
    native_client: true }) + '\n');
} finally {
  server.close();
  session.close();
}
