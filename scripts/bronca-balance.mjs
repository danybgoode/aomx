// Bronca balance: 960 matches between two rough computers with random decks, then each level
// against the next. Fails when a card's win rate leaves the band, a card is hardly played, one
// end of the street wins too often, or a higher level doesn't beat the one below it.
//   GODOT_BIN=/path/to/Godot npm run bronca:balance [-- --runs 960]
import { spawn } from 'node:child_process';
import { availableParallelism } from 'node:os';

const LOW = 0.42;
const HIGH = 0.58;
const godot = process.env.GODOT_BIN ?? process.env.AOMX_GODOT_BIN;
if (!godot) throw new Error('GODOT_BIN is required');
const args = process.argv.slice(2);
const runs = args.includes('--runs') ? Number(args[args.indexOf('--runs') + 1]) : 960;
const parts = Math.min(8, Math.max(2, availableParallelism() - 2));
const each = Math.ceil(runs / parts);
const one = index => new Promise((done, fail) => {
  const child = spawn(godot, ['--headless', '--path', 'game', '--script', 'res://pocket/bronca/balance_cli.gd', '--', String(each), String(index * each)], { stdio: ['ignore', 'pipe', 'pipe'] });
  let out = '';
  let err = '';
  child.stdout.on('data', data => { out += data; });
  child.stderr.on('data', data => { err += data; });
  child.on('exit', () => {
    const line = out.split('\n').find(text => text.startsWith('AOMX_BRONCA:'));
    if (line) done(JSON.parse(line.slice('AOMX_BRONCA:'.length))); else fail(new Error(`no report: ${err.slice(0, 800)}`));
  });
});
const reports = await Promise.all(Array.from({ length: parts }, (_, index) => one(index)));
const add = (a, b) => typeof a === 'number' ? a + b : Array.isArray(a) ? a.map((v, i) => add(v, b[i])) : Object.fromEntries(Object.keys(a).map(key => [key, add(a[key], b[key])]));
const pick = ({ cards, ends, sides, ticks, ms }) => ({ cards, ends, sides, ticks, ms });
const total = reports.map(pick).reduce(add);
const matches = each * parts;
const problems = [];
for (const [id, card] of Object.entries(total.cards).sort((a, b) => b[1].won / b[1].with - a[1].won / a[1].with)) {
  const rate = card.won / card.with;
  const played = card.played / (card.with / 2);
  console.log(`${id.padEnd(13)} ${String(Math.round(rate * 1000) / 10).padStart(5)}%  played ${played.toFixed(1)} times a match`);
  if (rate < LOW || rate > HIGH) problems.push(`${id} wins ${Math.round(rate * 100)}%`);
  if (played < 0.5) problems.push(`${id} is hardly played`);
}
const near = total.sides[0] / Math.max(1, total.sides[0] + total.sides[1]);
if (Math.abs(near - 0.5) > 0.06) problems.push(`the bottom side wins ${Math.round(near * 100)}%`);
console.log(`${matches} matches · ends ${JSON.stringify(total.ends)} · bottom side ${Math.round(near * 100)}% · average ${Math.round(total.ticks / matches / 10)} s · ${(total.ms / matches).toFixed(0)} ms each to play`);
for (const at of [0, 1]) {
  const [pair] = reports[0].ladder[at];
  const won = reports.reduce((sum, report) => sum + report.ladder[at][1], 0);
  const of = reports.reduce((sum, report) => sum + report.ladder[at][2], 0);
  console.log(`level ${pair[0]} beats level ${pair[1]}: ${Math.round(100 * won / of)}% of ${of}`);
  if (won / of < 0.65) problems.push(`level ${pair[0]} only beats level ${pair[1]} ${Math.round(100 * won / of)}%`);
}
if (problems.length) { console.error(problems.join('\n')); process.exit(1); }
console.log('balanced');
