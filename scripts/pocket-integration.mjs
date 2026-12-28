// La Roma Pocket services end to end: real HTTP, the real headless Godot verifier and
// bot-played runs. A verified run becomes later players' ghosts; a tampered one is
// quarantined; the daily run ranks on the board. Uses the in-memory store.
//   GODOT_BIN=/path/to/Godot npm run pocket:integration
import { execFile, execFileSync } from 'node:child_process';
import { promisify } from 'node:util';
import { mkdtempSync, readFileSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { serveMatch } from '../src/multiplayer/http.mjs';
import { PocketService } from '../src/pocket/service.mjs';
import { MemoryPocketStore } from '../src/pocket/store.mjs';
import { GodotPocketVerifier } from '../src/pocket/verifier.mjs';

const godotBin = process.env.GODOT_BIN ?? process.env.AOMX_GODOT_BIN;
if (!godotBin) throw new Error('GODOT_BIN is required');
const gamePath = resolve('game');
const work = mkdtempSync(join(tmpdir(), 'aomx-pocket-it-'));
const clock = { at: new Date('2026-12-04T18:00:00Z') };
const flags = { open: true };
const store = new MemoryPocketStore();
const pocket = new PocketService({ store, verifier: new GodotPocketVerifier({ godotBin, gamePath }),
  isEnabled: () => flags.open, now: () => clock.at });
const server = serveMatch({ status: 'idle' }, { port: 0, pocket });
await new Promise(done => server.once('listening', done));
const base = `http://127.0.0.1:${server.address().port}`;
const install = n => n.toString(16).padStart(32, '0');
let failures = 0;
const check = (ok, label) => { console.log(`${ok ? 'ok  ' : 'FAIL'}  ${label}`); if (!ok) failures += 1; };
const post = async (path, body) => (await fetch(base + path, { method: 'POST',
  headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) })).json();
let plays = 0;
const play = start => {
  plays += 1;
  const input = join(work, `start-${plays}.json`);
  const output = join(work, `run-${plays}.json`);
  writeFileSync(input, JSON.stringify(start));
  execFileSync(godotBin, ['--headless', '--path', gamePath, '--script', 'res://pocket/bot_cli.gd', '--', input, output],
    { stdio: 'ignore', env: { ...process.env, HOME: work } });
  return JSON.parse(readFileSync(output, 'utf8'));
};

try {
  const first = await post('/v1/match/pocket/start', { mode: 'pleito', install_id: install(1), colonia: 'doctores' });
  check(first.ok && Object.keys(first.ghosts).length === 0, 'the first player meets the regulars');
  const firstRun = play(first);
  const firstAnswer = await post('/v1/match/pocket/submit', { mode: 'pleito', install_id: install(1), colonia: 'doctores', recording: firstRun });
  check(firstAnswer.status === 'verified' && firstAnswer.score === firstRun.result.score, `a bot run is re-simulated and verified (score ${firstAnswer.score})`);
  const ghostsBefore = store.ghosts.length;
  check(ghostsBefore > 0, `its streets became ghosts (${ghostsBefore})`);

  const second = await post('/v1/match/pocket/start', { mode: 'pleito', install_id: install(2), colonia: 'roma_norte' });
  check(Object.keys(second.ghosts).length > 0 && Object.values(second.ghosts).every(ghost => ghost.name.endsWith(' · Doctores')),
    `the next player meets those neighbours (${Object.keys(second.ghosts).join(', ')})`);
  const secondRun = play(second);
  const secondAnswer = await post('/v1/match/pocket/submit', { mode: 'pleito', install_id: install(2), colonia: 'roma_norte', recording: secondRun });
  check(secondAnswer.status === 'verified', 'a run against live ghosts verifies too');
  const page = await fetch(`${base}/v1/match/pocket/run/${secondAnswer.run_id}`, { headers: { 'accept-language': 'es-MX' } });
  const html = await page.text();
  check(page.status === 200 && html.includes('Ronda 1') && html.includes(' · Doctores'), 'the run has a shared page, round by round, with the neighbours it met');

  try {
    // Async: the host answering the client runs in this same process.
    await promisify(execFile)(godotBin, ['--headless', '--path', gamePath, '--script', 'res://tests/pocket_online_test.gd'],
      { env: { ...process.env, HOME: work, AOMX_POCKET_ENDPOINT: base, AOMX_LOCALE: 'en' }, timeout: 120000 });
    check(true, 'the Pleito client gets real neighbours, plays and has its run checked');
  } catch (error) {
    process.stdout.write(String(error.stdout ?? ''));
    check(false, 'the Pleito client gets real neighbours, plays and has its run checked');
  }

  const tampered = structuredClone(secondRun);
  tampered.result.score += 250;
  const ghostsAfterGood = store.ghosts.length;
  const tamperedAnswer = await post('/v1/match/pocket/submit', { mode: 'pleito', install_id: install(3), colonia: 'centro', recording: tampered });
  check(tamperedAnswer.status === 'quarantined' && tamperedAnswer.reason === 'result_mismatch', `a tampered score is quarantined (${tamperedAnswer.reason})`);
  const moved = structuredClone(secondRun);
  moved.actions.splice(1, 0, { a: 'buy', i: 0 }, { a: 'buy', i: 0 }, { a: 'buy', i: 0 });
  const movedAnswer = await post('/v1/match/pocket/submit', { mode: 'pleito', install_id: install(3), colonia: 'centro', recording: moved });
  check(movedAnswer.status === 'quarantined', `extra moves are quarantined (${movedAnswer.reason})`);
  check(store.ghosts.length === ghostsAfterGood, 'quarantined runs never become ghosts');

  clock.at = new Date('2026-12-05T18:00:00Z');
  const daily = await post('/v1/match/pocket/start', { mode: 'pleito', install_id: install(4), colonia: 'juarez', daily: true });
  const dailyOther = await post('/v1/match/pocket/start', { mode: 'pleito', install_id: install(5), colonia: 'obrera', daily: true });
  check(daily.day === '2026-12-05' && daily.seed === dailyOther.seed && JSON.stringify(daily.ghosts) === JSON.stringify(dailyOther.ghosts) &&
    Object.keys(daily.ghosts).length > 0, "today's chamba is the same for everyone, with yesterday's streets as neighbours");
  const dailyAnswer = await post('/v1/match/pocket/submit', { mode: 'pleito', install_id: install(4), colonia: 'juarez', daily: true, day: daily.day, recording: play(daily) });
  check(dailyAnswer.status === 'verified' && dailyAnswer.ranked && dailyAnswer.board.mine?.rank === 1, 'a verified daily run ranks first on the board');
  const board = await post('/v1/match/pocket/board', { mode: 'pleito', install_id: install(5) });
  check(board.players === 1 && board.colonias[0]?.colonia === 'juarez' && board.mine === null, 'the board shows the colonia standings');

  // Hora Pico: today's rush hour on one street for everyone, checked by the same verifier.
  const rush = await post('/v1/match/pocket/start', { mode: 'hora_pico', install_id: install(7), colonia: 'narvarte', daily: true });
  check(rush.ok && typeof rush.map === 'string', `today's rush hour names a street (${rush.map})`);
  const rushRun = play(rush);
  const rushAnswer = await post('/v1/match/pocket/submit', { mode: 'hora_pico', install_id: install(7), colonia: 'narvarte', daily: true, day: rush.day, recording: rushRun });
  check(rushAnswer.status === 'verified' && rushAnswer.ranked && rushAnswer.score === rushRun.result.score && rushAnswer.run_id === undefined,
    `a Hora Pico daily run is re-simulated, verified and ranked (score ${rushAnswer.score})`);
  const forgedRush = structuredClone(rushRun);
  forgedRush.result.score += 20;
  const forgedRushAnswer = await post('/v1/match/pocket/submit', { mode: 'hora_pico', install_id: install(8), colonia: 'narvarte', recording: forgedRush });
  check(forgedRushAnswer.status === 'quarantined', 'a Hora Pico run with a changed score is quarantined');

  // Bronca against the computer: checked, worth points, and watchable by its id.
  const brawl = play({ mode: 'bronca', seed: 4242, level: 0 });
  const brawlAnswer = await post('/v1/match/pocket/submit', { mode: 'bronca', install_id: install(11), colonia: 'narvarte', recording: brawl });
  check(brawlAnswer.status === 'verified' && brawlAnswer.score === brawl.result.score && typeof brawlAnswer.run_id === 'string',
    `a Bronca match against the computer is re-simulated and verified (score ${brawlAnswer.score})`);
  const watched = await post('/v1/match/pocket/bronca/replay', { id: brawlAnswer.run_id });
  check(watched.ok && watched.recording.actions.length === brawl.actions.length, 'its shared link brings back the whole match');
  const forgedBrawl = structuredClone(brawl);
  forgedBrawl.actions.push([brawl.ticks - 1, 0, 'foraneo', 10, 10]);
  const forgedBrawlAnswer = await post('/v1/match/pocket/submit', { mode: 'bronca', install_id: install(12), colonia: 'narvarte', recording: forgedBrawl });
  check(forgedBrawlAnswer.status === 'quarantined', `a padded Bronca recording is quarantined (${forgedBrawlAnswer.reason})`);

  // 30 Turnos rooms: two people and a computer rival; every turn is replayed by the headless game.
  const seats = [{ faction: 'regios', ai: -1 }, { faction: 'poblanos', ai: -1 }, { faction: 'oaxaquenos', ai: 1 }];
  const made = await post('/v1/match/pocket/room/create', { install_id: install(9), seats });
  const joined = await post('/v1/match/pocket/room/join', { install_id: install(10), code: made.code });
  check(made.ok && joined.me === 1 && joined.joined.every(Boolean), `a room is made and a friend joins with its code (${made.code})`);
  let view = made;
  for (const [who, me] of [[9, 0], [10, 1], [9, 0]]) {
    const turn = play({ mode: 'turnos', seed: view.seed, seats, actions: view.actions, me }).actions;
    const answer = await post('/v1/match/pocket/room/turn', { install_id: install(who), code: made.code, version: view.version, actions: turn });
    check(answer.ok && answer.seat === (me + 1) % 2 && answer.actions.length === view.actions.length + turn.length,
      `seat ${me}'s turn is checked and the move passes on (version ${answer.version})`);
    view = answer;
  }
  const next = play({ mode: 'turnos', seed: view.seed, seats, actions: view.actions, me: 1 }).actions;
  const cheat = await post('/v1/match/pocket/room/turn', { install_id: install(10), code: made.code, version: view.version,
    actions: [{ a: 'trade', give: 'comida', get: 'varos', n: 20 }, { a: 'end' }] });
  check(!cheat.ok && cheat.reason === 'illegal_action', 'a turn with a move the game refuses is turned away');
  const greedy = await post('/v1/match/pocket/room/turn', { install_id: install(10), code: made.code, version: view.version, actions: [...next, { a: 'end' }] });
  check(!greedy.ok && greedy.reason === 'turn_too_long', "nobody plays into the next person's turn");

  flags.open = false;
  const closed = await post('/v1/match/pocket/start', { mode: 'pleito', install_id: install(6), colonia: 'centro' });
  check(closed.ok === false && closed.reason === 'closed', 'with the flag off the mode is closed and the game plays offline');
} finally {
  server.close();
  rmSync(work, { recursive: true, force: true });
}
console.log(failures ? `\n${failures} pocket integration check(s) failed` : '\nall pocket integration checks passed');
process.exit(failures ? 1 : 0);
