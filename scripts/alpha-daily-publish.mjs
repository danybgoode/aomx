// The daily North Star push (track-launch-play-funnel): attest yesterday's coverage, then send every
// final reading not yet published to Golden Frijoles. Run by aomx-publish.timer after the report.
//
//   node scripts/alpha-daily-publish.mjs [--dry-run]
//
// Coverage here means the public ingest was the only path for that UTC day's events; offline devices
// can still upload late, so a published value that later changes stops the push for a reviewed
// backfill (alpha-publish.mjs refuses conflicts). Readings stay pending until their window closes.
import { execFileSync } from 'node:child_process';

const yesterday = new Date(Date.now() - 86_400_000).toISOString().slice(0, 10);
const dry = process.argv.includes('--dry-run');
const node = process.execPath;
const env = { ...process.env, AOMX_COVERAGE_NOTE: process.env.AOMX_COVERAGE_NOTE ??
  'Automatic daily attestation: public ingest live all day; late uploads reconcile before publication.' };
if (!dry) execFileSync(node, ['scripts/alpha-observe-day.mjs', '--complete', yesterday], { stdio: 'inherit', env });
execFileSync(node, ['scripts/alpha-publish.mjs', ...(dry ? [] : ['--send'])], { stdio: 'inherit', env });
