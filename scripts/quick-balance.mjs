// Plays the short match, computer against computer, for every club, corner and level.
//   node scripts/quick-balance.mjs [seeds]     (npm run quick:balance)
// Passes when at least 80% of matches end inside 7 minutes by themselves and every club wins 30% to 70%.
import { spawn } from 'node:child_process';
import os from 'node:os';
const godot = process.env.GODOT_BIN ?? '/Applications/Godot.app/Contents/MacOS/Godot';
const seeds = (process.argv[2] ?? '3,14,25,37').split(',');
const levels = (process.env.QUICK_LEVELS ?? 'learner,standard,challenger').split(',');
const jobs = levels.flatMap(level => seeds.map(seed => ({ level, seed })));
const rows = [];
const run = ({ level, seed }) => new Promise((resolve, reject) => {
  const child = spawn(godot, ['--headless', '--path', 'game', '--script', 'res://tests/quick_match_report.gd'],
    { env: { ...process.env, QUICK_LEVELS: level, QUICK_SEEDS: seed } });
  let out = '';
  // A script error leaves Godot waiting for ever, so it ends the run.
  for (const pipe of [child.stdout, child.stderr]) pipe.on('data', d => { out += d; if (out.includes('SCRIPT ERROR')) child.kill(); });
  child.on('close', () => {
    const found = out.split('\n').filter(l => l.startsWith('QUICK ')).map(l => JSON.parse(l.slice(6)));
    if (found.length !== 16 || out.includes('SCRIPT ERROR')) return reject(new Error(out.slice(-2000)));
    rows.push(...found); resolve();
  });
});
await Promise.all(Array.from({ length: Math.min(8, os.cpus().length - 2) }, async () => { while (jobs.length) await run(jobs.shift()); }));
const clock = t => `${Math.floor(t / 600)}:${String(Math.floor(t % 600 / 10)).padStart(2, '0')}`;
let ok = true;
for (const level of levels) {
  const mine = rows.filter(r => r.level === level), ticks = mine.map(r => r.tick).sort((a, b) => a - b);
  const reasons = {}; for (const r of mine) reasons[r.reason] = (reasons[r.reason] ?? 0) + 1;
  const own = mine.filter(r => !['time_limit', 'last_call_center', 'last_call_people'].includes(r.reason)).length / mine.length;
  const different = new Set(mine.map(r => [r.home, r.away, r.tick, r.result].join())).size;
  console.log(`\n${level}: ${mine.length} matches (${different} different), shortest ${clock(ticks[0])}, middle ${clock(ticks[ticks.length >> 1])}, longest ${clock(ticks.at(-1))}, ended by themselves ${Math.round(own * 100)}%`);
  console.log('  ', JSON.stringify(reasons), 'home corner wins', Math.round(100 * mine.filter(r => r.result === 'win').length / mine.length) + '%');
  if (own < 0.8) ok = false;
  for (const club of ['regios', 'poblanos', 'oaxaquenos', 'veracruzanos']) {
    const games = mine.filter(r => r.home !== r.away && (r.home === club || r.away === club));
    const wins = games.filter(r => r.result === (r.home === club ? 'win' : 'loss')).length, share = wins / games.length;
    console.log(`   ${club.padEnd(13)} ${Math.round(share * 100)}% of ${games.length}`);
  }
}
console.log('\nall levels');
for (const club of ['regios', 'poblanos', 'oaxaquenos', 'veracruzanos']) {
  const games = rows.filter(r => r.home !== r.away && (r.home === club || r.away === club));
  const share = games.filter(r => r.result === (r.home === club ? 'win' : 'loss')).length / games.length;
  console.log(`   ${club.padEnd(13)} ${Math.round(share * 100)}%`);
  if (share < 0.3 || share > 0.7) ok = false;
}
console.log(ok ? '\nPASS' : '\nFAIL'); process.exit(ok ? 0 : 1);
