import test from 'node:test';
import assert from 'node:assert/strict';
import { PocketService, aliasFor, dailySeed, installHash, pocketDay, boardStrength } from '../src/pocket/service.mjs';
import { MemoryPocketStore, boardRead } from '../src/pocket/store.mjs';
import { serveMatch } from '../src/multiplayer/http.mjs';
import { readFileSync } from 'node:fs';

const canonEvent = JSON.parse(readFileSync(new URL('../game/content/canon.v1.json', import.meta.url), 'utf8')).events[0].id;

const install = n => n.toString(16).padStart(32, '0');
const board = (id = 'taquero', star = 1) => [{ id, star, col: 2, row: 3 }, { id: 'foraneo', star: 1, col: 3, row: 3 }];
const recording = (seed, ghosts = {}, score = 300) => ({ mode: 'pleito', rules: 'pleito-1', canon: 'la-roma-canon-1',
  seed, ghosts, actions: [{ a: 'fight' }], result: { won: false, round: 3, score, hash: `h${seed}-${score}` } });

/** Accepts a recording whose claimed score is even, and hands back a board for rounds 1 to 5. */
const fakeVerifier = { calls: 0, async verify(record) {
  this.calls += 1;
  if (record.result.score % 2) return { ok: false, reason: 'result_mismatch' };
  return { ok: true, won: false, score: record.result.score, round: 5,
    boards: [1, 2, 3, 4, 5].map(round => ({ round, board: board(round > 2 ? 'mirrey' : 'taquero', round > 3 ? 2 : 1) })) };
} };

function service({ enabled = true, now = '2026-12-04T18:00:00Z' } = {}) {
  const store = new MemoryPocketStore();
  const clock = { at: new Date(now) };
  const pocket = new PocketService({ store, verifier: fakeVerifier, isEnabled: () => enabled, now: () => clock.at });
  return { store, pocket, clock };
}

test('the pocket day turns over at midnight in Mexico City, and the daily seed is fixed per day and mode', () => {
  assert.equal(pocketDay(new Date('2026-12-05T05:59:00Z')), '2026-12-04');
  assert.equal(pocketDay(new Date('2026-12-05T06:01:00Z')), '2026-12-05');
  assert.equal(dailySeed('pleito', '2026-12-04'), dailySeed('pleito', '2026-12-04'));
  assert.notEqual(dailySeed('pleito', '2026-12-04'), dailySeed('pleito', '2026-12-05'));
  const names = Array.from({ length: 200 }, (_, n) => aliasFor(installHash(install(n))));
  assert.equal(aliasFor(installHash(install(1))), names[1], 'an alias is stable per device');
  assert.ok(new Set(names).size > 150, 'aliases rarely repeat');
  assert.ok(names.every(name => /^[\p{L}' ]{5,24}$/u.test(name)), 'two or three words, no numbers');
  assert.ok(boardStrength([{ id: 'mirrey', star: 2 }]) > boardStrength([{ id: 'taquero', star: 1 }]));
});

test('a closed flag, an unknown mode, a bad install id or a made-up colonia never reach the store', async () => {
  const closed = service({ enabled: false });
  assert.deepEqual(await closed.pocket.start({ mode: 'pleito', install_id: install(1), colonia: 'doctores' }),
    { ok: false, reason: 'closed', statusCode: 200 });
  const { pocket } = service();
  assert.equal((await pocket.start({ mode: 'chess', install_id: install(1), colonia: 'doctores' })).reason, 'mode_unknown');
  assert.equal((await pocket.start({ mode: 'pleito', install_id: 'me', colonia: 'doctores' })).reason, 'install_invalid');
  assert.equal((await pocket.start({ mode: 'pleito', install_id: install(1), colonia: 'my house' })).reason, 'colonia_invalid');
});

test('verified runs become ghosts on later runs; a tampered run is quarantined and never becomes one', async () => {
  const { pocket, store } = service();
  const first = await pocket.start({ mode: 'pleito', install_id: install(1), colonia: 'doctores' });
  assert.equal(first.ok, true);
  assert.deepEqual(first.ghosts, {}, 'nobody has played yet, so the regulars play');
  const bad = await pocket.submit({ mode: 'pleito', install_id: install(2), colonia: 'roma_norte', recording: recording(7, {}, 301) });
  assert.equal(bad.status, 'quarantined');
  assert.equal(store.ghosts.length, 0);
  const good = await pocket.submit({ mode: 'pleito', install_id: install(1), colonia: 'doctores', recording: recording(first.seed) });
  assert.deepEqual([good.status, good.ranked], ['verified', false]);
  assert.deepEqual(store.ghosts.map(row => row.round), [1, 2, 3, 5], 'boss round 4 keeps its preset rival');
  const again = await pocket.submit({ mode: 'pleito', install_id: install(1), colonia: 'doctores', recording: recording(first.seed) });
  assert.equal(again.reason, 'duplicate');
  const twin = await pocket.submit({ mode: 'pleito', install_id: install(4), colonia: 'centro', recording: recording(first.seed) });
  assert.equal(twin.status, 'verified', 'two devices that play the same moves both count');
  const own = await pocket.start({ mode: 'pleito', install_id: install(4), colonia: 'centro' });
  assert.match(own.ghosts['1'].name, / · Doctores$/, 'you never meet your own street in a normal run');
  const other = await pocket.start({ mode: 'pleito', install_id: install(3), colonia: 'centro' });
  assert.deepEqual(Object.keys(other.ghosts), ['1', '2', '3', '5']);
  assert.match(other.ghosts['1'].name, / · (Doctores|Centro)$/, 'either earlier street can be the neighbour');
  assert.deepEqual(other.ghosts['1'].board, board());
});

test('the daily run gives everyone the same seed and neighbours, and only matching runs rank', async () => {
  const { pocket, clock } = service({ now: '2026-12-03T18:00:00Z' });
  const yesterday = await pocket.start({ mode: 'pleito', install_id: install(9), colonia: 'juarez' });
  await pocket.submit({ mode: 'pleito', install_id: install(9), colonia: 'juarez', recording: recording(yesterday.seed) });
  clock.at = new Date('2026-12-04T18:00:00Z');
  const a = await pocket.start({ mode: 'pleito', install_id: install(1), colonia: 'doctores', daily: true });
  const b = await pocket.start({ mode: 'pleito', install_id: install(2), colonia: 'roma_norte', daily: true });
  assert.equal(a.day, '2026-12-04');
  assert.equal(a.seed, dailySeed('pleito', '2026-12-04'));
  assert.deepEqual([a.seed, a.ghosts], [b.seed, b.ghosts]);
  assert.deepEqual(Object.keys(a.ghosts), ['1', '2', '3', '5'], "yesterday's boards are today's neighbours");
  const forged = await pocket.submit({ mode: 'pleito', install_id: install(1), colonia: 'doctores', daily: true, day: a.day,
    recording: recording(a.seed, {}, 900) });
  assert.equal(forged.reason, 'daily_mismatch', 'dropping the hard neighbours does not rank');
  const narrowed = await pocket.submit({ mode: 'pleito', install_id: install(1), colonia: 'doctores', daily: true, day: a.day,
    recording: { ...recording(a.seed, structuredClone(a.ghosts), 950), locked: ['broker'] } });
  assert.equal(narrowed.reason, 'daily_mismatch', 'a daily run always has the whole market');
  const ranked = await pocket.submit({ mode: 'pleito', install_id: install(1), colonia: 'doctores', daily: true, day: a.day,
    recording: recording(a.seed, structuredClone(a.ghosts), 400) });
  assert.deepEqual([ranked.status, ranked.ranked, ranked.board.mine], ['verified', true, { rank: 1, score: 400 }]);
  await pocket.submit({ mode: 'pleito', install_id: install(2), colonia: 'roma_norte', daily: true, day: a.day,
    recording: recording(a.seed, structuredClone(a.ghosts), 600) });
  await pocket.submit({ mode: 'pleito', install_id: install(1), colonia: 'doctores', daily: true, day: a.day,
    recording: recording(a.seed, structuredClone(a.ghosts), 200) });
  const cheat = await pocket.submit({ mode: 'pleito', install_id: install(3), colonia: 'doctores', daily: true, day: a.day,
    recording: recording(a.seed, structuredClone(a.ghosts), 999) });
  assert.equal(cheat.status, 'quarantined');
  const view = await pocket.board({ mode: 'pleito', install_id: install(1) });
  assert.equal(view.players, 2, 'one entry per device, quarantined runs never rank');
  assert.deepEqual(view.top.map(row => [row.score, row.me]), [[600, false], [400, true]]);
  assert.deepEqual(view.mine, { rank: 2, score: 400 });
  assert.deepEqual(view.colonias.map(row => row.colonia), ['roma_norte', 'doctores']);
  assert.deepEqual(view.podium.map(row => row.score), [600, 400]);
  assert.deepEqual(view.around.map(row => [row.rank, row.me]), [[1, false], [2, true]], 'the window around you');
  assert.deepEqual(view.mine_colonia, { colonia: 'doctores', rank: 2, counts: true });
  assert.equal(view.top[1].alias, aliasFor(installHash(install(1))), 'names come from the device, so old runs get new aliases');
  clock.at = new Date('2026-12-06T18:00:00Z');
  const late = await pocket.submit({ mode: 'pleito', install_id: install(4), colonia: 'centro', daily: true, day: a.day,
    recording: recording(a.seed, structuredClone(a.ghosts), 500) });
  assert.equal(late.reason, 'daily_mismatch', 'a daily run must arrive by the next day');
});

test('the match host serves the pocket routes, with their own body limit and preflight', async () => {
  const { pocket } = service();
  const server = serveMatch({ status: 'idle' }, { port: 0, pocket, allowedWebOrigins: ['https://html-classic.itch.zone'] });
  await new Promise(resolve => server.once('listening', resolve));
  const base = `http://127.0.0.1:${server.address().port}`;
  try {
    const post = (path, body) => fetch(base + path, { method: 'POST', headers: { 'content-type': 'application/json',
      origin: 'https://html-classic.itch.zone' }, body: JSON.stringify(body) });
    const started = await post('/v1/match/pocket/start', { mode: 'pleito', install_id: install(5), colonia: 'obrera' });
    assert.equal(started.status, 200);
    assert.equal((await started.json()).ok, true);
    const big = await post('/v1/match/pocket/submit', { mode: 'pleito', install_id: install(5), colonia: 'obrera',
      recording: { ...recording(5), actions: Array.from({ length: 1200 }, (_, i) => ({ a: 'move', from: 'b0', to: `${i % 7},3` })) } });
    assert.equal(big.status, 200, 'a full-length recording fits the submit limit');
    const preflight = await fetch(base + '/v1/match/pocket/submit', { method: 'OPTIONS', headers: { origin: 'https://html-classic.itch.zone',
      'access-control-request-method': 'POST', 'access-control-request-headers': 'content-type' } });
    assert.equal(preflight.status, 204);
    const plain = serveMatch({ status: 'idle' }, { port: 0 });
    await new Promise(resolve => plain.once('listening', resolve));
    const missing = await fetch(`http://127.0.0.1:${plain.address().port}/v1/match/pocket/start`, { method: 'POST',
      headers: { 'content-type': 'application/json' }, body: '{}' });
    assert.equal(missing.status, 404, 'without the pocket service the routes do not exist');
    plain.close();
  } finally { server.close(); }
});

test('a verified run has a shared page in the reader\'s language; other runs have none', async () => {
  const { pocket } = service();
  const verdictBoards = [{ round: 1, event: canonEvent, won: true, board: board(), rival: { name: 'The CCH crew', boss: '', ghost: false, board: board('foraneo') } }];
  pocket.verifier = { async verify(record) { return record.result.score % 2 ? { ok: false, reason: 'result_mismatch' }
    : { ok: true, won: false, score: record.result.score, round: 3, boards: verdictBoards }; } };
  const good = await pocket.submit({ mode: 'pleito', install_id: install(7), colonia: 'narvarte', recording: recording(70) });
  assert.match(good.run_id, /^[A-Za-z0-9_-]{16}$/);
  const english = await pocket.page(good.run_id, 'en-US,en;q=0.9');
  assert.equal(english.statusCode, 200);
  assert.match(english.html, /Round 1/);
  assert.match(english.html, /Won against The CCH crew/);
  assert.match(english.html, /Narvarte/);
  const spanish = await pocket.page(good.run_id, 'es-MX,es;q=0.9');
  assert.match(spanish.html, /Ronda 1/);
  assert.doesNotMatch(spanish.html, /The CCH crew/, 'rival names come from the Spanish catalog');
  const bad = await pocket.submit({ mode: 'pleito', install_id: install(7), colonia: 'narvarte', recording: recording(71, {}, 301) });
  assert.equal(bad.run_id, undefined);
  const quarantinedId = [...pocket.store.runs.values()].find(run => run.status === 'quarantined').id;
  assert.equal((await pocket.page(quarantinedId)).statusCode, 404);
  assert.equal((await pocket.page('../../etc/passwd')).statusCode, 404);
  assert.equal((await pocket.page('A'.repeat(16))).statusCode, 404);
  const server = serveMatch({ status: 'idle' }, { port: 0, pocket });
  await new Promise(resolve => server.once('listening', resolve));
  try {
    const page = await fetch(`http://127.0.0.1:${server.address().port}/v1/match/pocket/run/${good.run_id}`, { headers: { 'accept-language': 'es' } });
    assert.equal(page.status, 200);
    assert.match(page.headers.get('content-type'), /^text\/html/);
    assert.match(page.headers.get('content-security-policy'), /default-src 'none'/);
    assert.match(await page.text(), /Ronda 1/);
  } finally { server.close(); }
});

test('Hora Pico: the daily puts everyone on one street, ranks only that street and has no share page', async () => {
  const { pocket } = service();
  const rules = JSON.parse(readFileSync(new URL('../game/content/hora_pico.v1.json', import.meta.url), 'utf8')).rules;
  const a = await pocket.start({ mode: 'hora_pico', install_id: install(1), colonia: 'doctores', daily: true });
  const b = await pocket.start({ mode: 'hora_pico', install_id: install(2), colonia: 'roma_norte', daily: true });
  assert.equal(a.rules, rules);
  assert.deepEqual([a.seed, a.map, a.ghosts], [b.seed, b.map, {}]);
  assert.equal(a.seed, dailySeed('hora_pico', a.day));
  const run = map => ({ mode: 'hora_pico', rules, canon: 'la-roma-canon-1', seed: a.seed, map, actions: [{ a: 'wave' }],
    result: { won: true, wave: 10, score: 1200, hash: 'h' } });
  const other = ['roma', 'doctores', 'narvarte'].find(id => id !== a.map);
  const elsewhere = await pocket.submit({ mode: 'hora_pico', install_id: install(1), colonia: 'doctores', daily: true, day: a.day, recording: run(other) });
  assert.equal(elsewhere.reason, 'daily_mismatch', 'a daily run on another street does not rank');
  const harder = await pocket.submit({ mode: 'hora_pico', install_id: install(1), colonia: 'doctores', daily: true, day: a.day, recording: { ...run(a.map), level: 3 } });
  assert.equal(harder.reason, 'daily_mismatch', 'the daily is played at Normal');
  const ranked = await pocket.submit({ mode: 'hora_pico', install_id: install(1), colonia: 'doctores', daily: true, day: a.day, recording: run(a.map) });
  assert.deepEqual([ranked.status, ranked.ranked, ranked.board.mine?.rank, ranked.run_id], ['verified', true, 1, undefined]);
  const pleito = await pocket.board({ mode: 'pleito', install_id: install(1) });
  assert.equal(pleito.players, 0, 'each mode has its own board');
});

test('30 Turnos rooms: a code, a seat each, server-checked turns in order and a list with whose move it is', async () => {
  const store = new MemoryPocketStore();
  const checked = [];
  // Accepts a turn ending in "end" and hands the move to the next seat; anything else is illegal.
  const verifier = { async verify(record) {
    checked.push(record);
    if (record.check !== 'turn' || record.turn.at(-1).a !== 'end') return { ok: false, reason: 'turn_unfinished' };
    return { ok: true, seat: (record.seat + 1) % record.seats.length, turn: 1 + Math.floor((record.done.length + record.turn.length) / 2), phase: 'play', winner: -1 };
  } };
  let open = true;
  const pocket = new PocketService({ store, verifier, isEnabled: mode => open && mode === 'turnos' });
  const seats = [{ faction: 'regios', ai: -1 }, { faction: 'poblanos', ai: -1 }, { faction: 'oaxaquenos', ai: 1 }];
  assert.equal((await pocket.roomCreate({ install_id: install(1), seats: seats.slice(0, 1) })).reason, 'seats_invalid');
  assert.equal((await pocket.roomCreate({ install_id: install(1), seats: [seats[0], { faction: 'poblanos', ai: 1 }] })).reason, 'seats_invalid',
    'a room needs at least two people');
  assert.equal((await pocket.roomCreate({ install_id: install(1), seats: [seats[0], { ...seats[1], faction: 'regios' }] })).reason, 'seats_invalid');
  const made = await pocket.roomCreate({ install_id: install(1), seats });
  assert.equal(made.ok, true);
  assert.match(made.code, /^[A-HJ-NP-Z2-9]{6}$/);
  assert.deepEqual([made.me, made.seat, made.version, made.joined], [0, 0, 0, [true, false, true]]);
  assert.equal((await pocket.roomState({ install_id: install(2), code: made.code })).reason, 'room_unknown', 'outsiders see nothing');
  assert.equal((await pocket.roomJoin({ install_id: install(2), code: 'ZZZZZZ' })).reason, 'room_unknown');
  const joined = await pocket.roomJoin({ install_id: install(2), code: made.code });
  assert.deepEqual([joined.me, joined.joined], [1, [true, true, true]]);
  assert.equal((await pocket.roomJoin({ install_id: install(2), code: made.code })).me, 1, 'joining again shows the same seat');
  assert.equal((await pocket.roomJoin({ install_id: install(3), code: made.code })).reason, 'room_full');
  assert.equal((await pocket.roomTurn({ install_id: install(2), code: made.code, version: 0, actions: [{ a: 'end' }] })).reason, 'not_your_turn');
  assert.equal((await pocket.roomTurn({ install_id: install(1), code: made.code, version: 0, actions: [{ a: 'grow', city: 0 }] })).reason, 'turn_unfinished');
  assert.equal((await pocket.roomTurn({ install_id: install(1), code: made.code, version: 0, actions: 'end' })).reason, 'turn_invalid');
  const first = await pocket.roomTurn({ install_id: install(1), code: made.code, version: 0, actions: [{ a: 'grow', city: 0 }, { a: 'end' }] });
  assert.deepEqual([first.ok, first.version, first.seat, first.actions.length], [true, 1, 1, 2]);
  assert.deepEqual(checked.at(-1).done, [], 'the host checks the new turn on top of everything before it');
  const stale = await pocket.roomTurn({ install_id: install(2), code: made.code, version: 0, actions: [{ a: 'end' }] });
  assert.deepEqual([stale.ok, stale.reason, stale.version], [false, 'stale', 1], 'a turn on an old version gets the room as it is');
  const mine = await pocket.roomMine({ install_id: install(2) });
  assert.deepEqual(mine.rooms.map(room => [room.code, room.me, room.your_move]), [[made.code, 1, true]]);
  assert.equal((await pocket.roomMine({ install_id: install(1) })).rooms[0].your_move, false);
  const second = await pocket.roomTurn({ install_id: install(2), code: made.code, version: 1, actions: [{ a: 'end' }] });
  assert.deepEqual([second.version, second.seat, checked.at(-1).done.length, checked.at(-1).seat], [2, 2, 2, 1]);
  open = false;
  assert.equal((await pocket.roomState({ install_id: install(1), code: made.code })).reason, 'closed', 'rooms close with the flag');
});

test('the match host serves the room routes', async () => {
  const store = new MemoryPocketStore();
  const verifier = { async verify() { return { ok: true, seat: 1, turn: 1, phase: 'play', winner: -1 }; } };
  const pocket = new PocketService({ store, verifier, isEnabled: () => true });
  const server = serveMatch({ status: 'idle' }, { port: 0, pocket });
  await new Promise(done => server.once('listening', done));
  const base = `http://127.0.0.1:${server.address().port}`;
  const post = async (path, body) => (await fetch(base + path, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) })).json();
  try {
    const made = await post('/v1/match/pocket/room/create', { install_id: install(4), seats: [{ faction: 'regios', ai: -1 }, { faction: 'poblanos', ai: -1 }] });
    assert.equal(made.ok, true);
    assert.equal((await post('/v1/match/pocket/room/join', { install_id: install(5), code: made.code })).me, 1);
    assert.equal((await post('/v1/match/pocket/room/turn', { install_id: install(4), code: made.code, version: 0, actions: [{ a: 'end' }] })).seat, 1);
    assert.equal((await post('/v1/match/pocket/room/mine', { install_id: install(5) })).rooms[0].your_move, true);
    assert.equal((await post('/v1/match/pocket/room/state', { install_id: install(5), code: made.code })).version, 1);
  } finally { server.close(); }
});

test('a daily run says how many neighbours you passed and whether it counts for your colonia', async () => {
  const { pocket } = service({ now: '2026-12-04T18:00:00Z' });
  const daily = await pocket.start({ mode: 'pleito', install_id: install(1), colonia: 'doctores', daily: true });
  const play = (n, colonia, score) => pocket.submit({ mode: 'pleito', install_id: install(n), colonia, daily: true, day: daily.day,
    recording: recording(daily.seed, structuredClone(daily.ghosts), score) });
  for (const [n, score] of [[2, 500], [3, 400], [4, 300], [5, 200]]) await play(n, 'doctores', score);
  const first = await play(1, 'condesa', 250);
  assert.deepEqual([first.board.mine.rank, first.moved], [4, 1], 'came in last-plus-one, passed the 200');
  const better = await play(1, 'condesa', 450);
  assert.deepEqual([better.board.mine.rank, better.moved], [2, 2]);
  const worse = await play(1, 'condesa', 100);
  assert.equal(worse.moved, 0, 'a worse run never moves you down');
  const fourth = await play(5, 'doctores', 210);
  assert.equal(fourth.board.mine_colonia.counts, false, "Doctores' fourth best doesn't count");
  assert.equal(fourth.board.around.length, 3, 'last place sees two above and nobody below');
});

test('the fight for Cibeles adds scaled daily colonia scores over the Mexico City week, and counts the days you played', async () => {
  const { pocket, clock } = service({ now: '2026-12-07T18:00:00Z' }); // Monday
  const day = async (plays) => {
    const daily = await pocket.start({ mode: 'pleito', install_id: install(1), colonia: 'doctores', daily: true });
    for (const [n, colonia, score] of plays) {
      await pocket.submit({ mode: 'pleito', install_id: install(n), colonia, daily: true, day: daily.day,
        recording: recording(daily.seed, structuredClone(daily.ghosts), score) });
    }
  };
  await day([[1, 'doctores', 400], [2, 'condesa', 200]]);
  clock.at = new Date('2026-12-08T18:00:00Z');
  await day([[1, 'doctores', 100], [2, 'condesa', 800]]);
  clock.at = new Date('2026-12-10T18:00:00Z');
  await day([[2, 'condesa', 600]]);
  const week = await pocket.week({ install_id: install(1) });
  assert.deepEqual([week.week_start, week.week_end], ['2026-12-07', '2026-12-13']);
  assert.deepEqual(week.colonias.map(row => [row.colonia, row.score]), [['condesa', 250], ['doctores', 113]],
    'Mon 100+50, Tue 13+100, Thu 100: scaled to each day\'s winner');
  assert.deepEqual(week.mine.days, [true, true, false, false, false, false, false]);
  assert.equal(week.mine.goal, 5);
  assert.equal(week.last_week, null);
  clock.at = new Date('2026-12-14T18:00:00Z');
  const next = await pocket.week({ install_id: install(2) });
  assert.deepEqual(next.last_week, { colonia: 'condesa', score: 250 }, 'last week\'s winner, for the hub banner');
  assert.deepEqual(next.colonias, []);
  assert.equal(next.mine.played, 0);
  assert.equal((await service({ enabled: false }).pocket.week({ install_id: install(1) })).reason, 'closed');
});

test('board_viewed: the board tabs and the result card are counted per device and day; the hub banner check is not', async () => {
  const { pocket, store } = service({ now: '2026-12-14T18:00:00Z' });
  const daily = await pocket.start({ mode: 'pleito', install_id: install(1), colonia: 'doctores', daily: true });
  await pocket.submit({ mode: 'pleito', install_id: install(1), colonia: 'doctores', daily: true, day: daily.day,
    recording: recording(daily.seed, structuredClone(daily.ghosts), 400) });
  await pocket.board({ mode: 'pleito', install_id: install(1), seen: 'today' });
  await pocket.board({ mode: 'pleito', install_id: install(1), seen: 'today' });
  await pocket.board({ mode: 'pleito', install_id: install(1), day: '2026-12-13', seen: 'yesterday' });
  await pocket.week({ install_id: install(1) });
  await pocket.week({ install_id: install(1), seen: 'week' });
  await pocket.board({ mode: 'pleito', install_id: install(2) });
  const rows = [...store.views.values()].map(row => [row.surface, row.mode, row.day, row.views, row.best_rank]).sort();
  assert.deepEqual(rows, [['result', 'pleito', '2026-12-14', 1, 1], ['today', 'pleito', '2026-12-14', 2, 1],
    ['week', '', '2026-12-14', 1, null], ['yesterday', 'pleito', '2026-12-14', 1, null]]);
  store.recordView = async () => { throw new Error('db down'); };
  assert.equal((await pocket.board({ mode: 'pleito', install_id: install(1), seen: 'today' })).ok, true, 'a failed count never costs the board');
});

test('the board read compares later-day return for devices that looked at the board with those that did not', () => {
  const h = n => installHash(install(n));
  const runs = [[1, '2026-12-14'], [1, '2026-12-16'], [2, '2026-12-14'], [3, '2026-12-14'], [3, '2026-12-25'],
    [4, '2026-12-10'], [4, '2026-12-14'], [5, '2026-12-20']].map(([n, played_day]) => ({ install_hash: h(n), played_day, status: 'verified' }));
  const views = [{ install_hash: h(1), day: '2026-12-14', surface: 'today' }, { install_hash: h(2), day: '2026-12-14', surface: 'result' },
    { install_hash: h(3), day: '2026-12-15', surface: 'week' }];
  const read = boardRead(runs, views, { from: '2026-12-14', to: '2026-12-31', today: '2026-12-22' });
  assert.deepEqual(read.looked, { players: 1, returned: 1, rate: 100 }, 'device 1 looked on its first day and came back in 2 days');
  assert.deepEqual(read.did_not_look, { players: 2, returned: 0, rate: 0 },
    'device 2 only saw the result card; device 3 looked a day late and came back after 11 days; device 4 started before the window');
  assert.equal(read.pending, 1, 'device 5\'s seven days have not closed');
  assert.equal(read.saw_result_card, 1);
  assert.equal(read.directional, true);
});
