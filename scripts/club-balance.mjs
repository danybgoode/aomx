// Club balance report: the four clubs against each other from both corners, on three maps and
// two rival levels. Fails when a club wins too much or too little over the whole run, when a
// match never ends, or when a rival gives an order the rules refuse.
//   GODOT_BIN=/path/to/Godot npm run club:balance [-- --seeds 1,2 --maps xochimilco]
import { execFile } from 'node:child_process';
import { availableParallelism } from 'node:os';

const BAND = [30, 70];
const godot = process.env.GODOT_BIN ?? process.env.AOMX_GODOT_BIN;
if (!godot) throw new Error('GODOT_BIN is required');
const args = process.argv.slice(2);
const seeds = (args.includes('--seeds') ? args[args.indexOf('--seeds') + 1] : '1,2').split(',');
const maps = (args.includes('--maps') ? args[args.indexOf('--maps') + 1] : 'la_roma,narvarte,copilco').split(',');
const parts = [];
for (const level of ['challenger', 'standard']) for (const seed of seeds) for (const map of maps)
  for (const home of ['regios', 'poblanos', 'oaxaquenos', 'veracruzanos']) parts.push({ map, level, seed, home });

const wins = {}, played = {}, used = {}, problems = [];
function runPart(part) {
  return new Promise(resolve => {
    execFile(godot, ['--headless', '--path', 'game', '--script', 'res://tests/club_balance_report.gd'], {
      env: { ...process.env, CLUB_MAPS: part.map, CLUB_LEVELS: part.level, CLUB_SEEDS: part.seed, CLUB_HOMES: part.home },
      maxBuffer: 1 << 24, timeout: 600000,
    }, (error, stdout, stderr) => {
      const text = stdout + stderr;
      const clubs = [...text.matchAll(/^CLUB (\w+) ([\d.]+) of (\d+)/gm)];
      for (const [, club, won, of] of clubs) { wins[club] = (wins[club] ?? 0) + Number(won); played[club] = (played[club] ?? 0) + Number(of); }
      for (const [, name, count] of text.matchAll(/^USED (.+) (\d+)$/gm)) used[name] = (used[name] ?? 0) + Number(count);
      if (error || clubs.length !== 4 || text.includes('SCRIPT ERROR'))
        problems.push(`${Object.values(part).join(' ')}: ${text.split('\n').filter(line => /FAIL|ERROR/.test(line)).slice(0, 3).join(' / ') || error?.message || 'no report'}`);
      resolve();
    });
  });
}
const lanes = Math.max(1, Math.min(parts.length, availableParallelism() - 1));
await Promise.all(Array.from({ length: lanes }, async () => { while (parts.length) await runPart(parts.shift()); }));

for (const club of Object.keys(wins)) {
  const rate = 100 * wins[club] / played[club];
  console.log(`${club.padEnd(13)} ${rate.toFixed(0).padStart(3)}%  of ${played[club]} matches`);
  if (rate < BAND[0] || rate > BAND[1]) problems.push(`${club} wins ${rate.toFixed(0)}%, outside ${BAND.join(' to ')}`);
}
for (const name of Object.keys(used).sort()) console.log(`  ${name}: ${used[name]}`);
for (const name of ['did junta', 'did planton', 'did tarjetazo', 'did render', 'exchange bank', 'exchange convert', 'build talavera', 'build bocina'])
  if (!used[name]) problems.push(`no rival ever used: ${name}`);
if (!Object.keys(used).some(name => name.startsWith('mole'))) problems.push('no rival ever cooked mole');
for (const problem of problems) console.error(`FAIL ${problem}`);
process.exitCode = problems.length ? 1 : 0;
