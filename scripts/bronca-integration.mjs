// Live Bronca end to end: two real game clients find each other through the host, one loses its
// connection and comes back, and the headless game decides who won. The clock runs 8 times faster.
//   GODOT_BIN=/path/to/Godot npm run bronca:integration
import { spawn } from 'node:child_process';
import { mkdtempSync, mkdirSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join, resolve } from 'node:path';
import { serveMatch } from '../src/multiplayer/http.mjs';
import { DuelHub } from '../src/pocket/duels.mjs';
import { PocketService } from '../src/pocket/service.mjs';
import { MemoryPocketStore } from '../src/pocket/store.mjs';
import { GodotPocketVerifier } from '../src/pocket/verifier.mjs';

const godotBin = process.env.GODOT_BIN ?? process.env.AOMX_GODOT_BIN;
if (!godotBin) throw new Error('GODOT_BIN is required');
const gamePath = resolve('game');
const work = mkdtempSync(join(tmpdir(), 'aomx-bronca-it-'));
const store = new MemoryPocketStore();
const verifier = new GodotPocketVerifier({ godotBin, gamePath });
const isEnabled = () => true;
const pocket = new PocketService({ store, verifier, isEnabled });
const duels = new DuelHub({ store, verifier, isEnabled, tickMs: 12, countdownMs: 500, botAfterMs: 30000 });
pocket.duels = duels;
const server = serveMatch({ status: 'idle' }, { port: 0, pocket, duels });
await new Promise(done => server.once('listening', done));
const endpoint = `http://127.0.0.1:${server.address().port}`;
let failures = 0;
const check = (ok, label) => { console.log(`${ok ? 'ok  ' : 'FAIL'}  ${label}`); if (!ok) failures += 1; };
const phone = player => new Promise(done => {
  const home = join(work, String(player));
  mkdirSync(home);
  const child = spawn(godotBin, ['--headless', '--path', gamePath, '--script', 'res://tests/bronca_live_test.gd'],
    { env: { ...process.env, HOME: home, AOMX_POCKET_ENDPOINT: endpoint, AOMX_LOCALE: 'en', AOMX_DUEL_PLAYER: String(player) } });
  let out = '';
  child.stdout.on('data', data => { out += data; });
  child.stderr.on('data', data => { out += data; });
  child.on('exit', () => {
    const line = out.split('\n').find(text => text.startsWith('AOMX_DUEL:'));
    if (!line) console.log(out.slice(-3000));
    done(line ? JSON.parse(line.slice(10)) : { ok: false });
  });
});
try {
  const [one, two] = await Promise.all([phone(1), phone(2)]);
  console.log(one, two);
  check(one.ok && two.ok, 'both clients found each other and reached the ending');
  check(two.returned, 'the one that lost its connection got its seat back');
  const duel = [...(store.duelRows?.values() ?? [])][0];
  check(duel?.ending === 'played', 'the match was played to the end');
  check(duel && one.hash === duel.recording.result.hash && two.hash === one.hash, 'both clients and the host ended in the same state');
  const sum = duel ? [duel.trophies[one.seat], duel.trophies[two.seat]] : [];
  check(duel && one.trophies === Math.max(0, sum[0]) && two.trophies === Math.max(0, sum[1]), `trophies moved as the host says (${sum})`);
  check(one.started === 1 && one.completed === 1 && two.completed === 1, 'each client counts one start and one finish');
  const again = await (await fetch(`${endpoint}/v1/match/pocket/bronca/replay`, { method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify({ id: one.share }) })).json();
  check(again.ok && again.recording.actions.length > 10, `the shared replay has every play (${again.recording?.actions.length})`);
} finally {
  duels.close();
  server.close();
  server.closeAllConnections();
  rmSync(work, { recursive: true, force: true });
}
console.log(failures ? `\n${failures} live Bronca check(s) failed` : '\nlive Bronca works end to end');
process.exit(failures ? 1 : 0);
