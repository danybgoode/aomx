// The RTS on La Tabla, end to end: real HTTP, a real match played by a bot and replayed by the headless Godot.
//   GODOT_BIN=/path/to/Godot npm run rts-tabla:integration
import { execFile } from 'node:child_process';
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
const gamePath = resolve('game'), work = mkdtempSync(join(tmpdir(), 'aomx-rts-tabla-'));
const store = new MemoryPocketStore();
const verifier = new GodotPocketVerifier({ godotBin, gamePath, timeoutMs: 90000, yielding: true });
const pocket = new PocketService({ store, verifier, isEnabled: () => true });
const server = serveMatch({ status: 'idle' }, { port: 0, pocket });
await new Promise(done => server.once('listening', done));
const base = `http://127.0.0.1:${server.address().port}`, install = n => n.toString(16).padStart(32, '0');
let failures = 0, plays = 0;
const check = (ok, label) => { console.log(`${ok ? 'ok  ' : 'FAIL'}  ${label}`); if (!ok) failures += 1; };
const post = async (path, body) => (await fetch(`${base}/v1/match/pocket/${path}`, { method: 'POST',
  headers: { 'content-type': 'application/json' }, body: JSON.stringify(body) })).json();
const play = async setup => {
  const at = plays += 1, input = join(work, `in-${at}.json`), output = join(work, `out-${at}.json`);
  writeFileSync(input, JSON.stringify(setup));
  await promisify(execFile)(godotBin, ['--headless', '--path', gamePath, '--script', 'res://tests/rts_bot.gd', '--', input, output], { env: { ...process.env, HOME: work }, timeout: 90000 });
  return JSON.parse(readFileSync(output, 'utf8'));
};
const who = n => ({ install_id: install(n), colonia: 'narvarte' });

try {
  const today = await post('start', { mode: 'rts', ...who(1), daily: true });
  check(today.ok && today.setup.map === 'romita' && today.setup.club !== today.setup.rival, `today's fight is ${today.setup?.club} against ${today.setup?.rival}`);
  const [daily, other] = await Promise.all([play({ ...today.setup, seed: today.seed }), play({ club: 'regios', rival: 'poblanos', level: 'learner', seed: 7 })]);
  const answer = await post('submit', { mode: 'rts', ...who(1), daily: true, day: today.day, recording: daily });
  check(answer.status === 'verified' && answer.ranked && answer.board.mine?.rank === 1 && answer.points.rank === 1, `it is played again and ranked (score ${answer.score}, ${answer.points?.earned} points)`);
  const challenge = await post('challenge', { id: answer.run_id, install_id: install(2) });
  check(challenge.ok && challenge.today && challenge.score === answer.score && !challenge.me, `a friend opens the challenge from ${challenge.alias}`);
  const again = await post('submit', { mode: 'rts', ...who(1), recording: daily });
  check(again.reason === 'duplicate', 'the same match never counts twice');
  const wrong = await post('submit', { mode: 'rts', ...who(3), daily: true, day: today.day, recording: other });
  check(wrong.reason === 'daily_mismatch', "another match doesn't pass for today's fight");
  const forged = await post('submit', { mode: 'rts', ...who(3), recording: { ...other, level: 'challenger' } });
  check(forged.status === 'quarantined' && forged.reason === 'header_mismatch', 'a match that claims a harder rival is refused');
  const plain = await post('submit', { mode: 'rts', ...who(4), recording: other });
  check(plain.status === 'verified' && plain.points.earned > 0 && !plain.ranked, `any solo match earns points (${plain.points?.earned})`);
  const week = await post('tabla', { install_id: install(4), mode: 'rts' });
  check(week.players === 2 && week.mine.rank >= 1 && typeof week.alias === 'string', 'both are on the RTS board of the week');
  const given = await post('name/give', who(1)), taken = await post('name/take', { install_id: install(9), code: given.code.toLowerCase() });
  check(taken.ok && taken.install_id === install(1) && taken.alias === given.alias, 'a code carries the name to another device');
  check(!(await post('name/take', { install_id: install(9), code: given.code })).ok, 'and works once');
  // The game itself, as a player meets it. Async: the host that answers it runs in this same process.
  const shots = process.env.SHOTS;
  try {
    const { stdout } = await promisify(execFile)(godotBin, [...(shots ? [] : ['--headless']), '--path', gamePath, '--script', 'res://tests/rts_tabla_client_test.gd'],
      { env: { ...process.env, HOME: work, AOMX_POCKET_ENDPOINT: base, AOMX_LOCALE: 'en' }, timeout: 180000, maxBuffer: 1 << 24 });
    if (process.env.VERBOSE) console.log(stdout);
    check(true, 'the game plays the fight of the day and gets its points');
  } catch (error) {
    console.log(String(error.stdout ?? '').slice(-9000), String(error.stderr ?? '').slice(-3000));
    check(false, 'the game plays the fight of the day and gets its points');
  }
} finally { server.close(); rmSync(work, { recursive: true, force: true }); }
console.log(failures ? `\n${failures} failed` : '\nall passed');
process.exit(failures ? 1 : 0);
