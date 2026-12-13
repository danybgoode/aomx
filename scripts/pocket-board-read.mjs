// The board read (slice 38): does looking at the board go with coming back on a later day?
//
//   AOMX_DATABASE_URL=… node scripts/pocket-board-read.mjs [--from YYYY-MM-DD] [--to YYYY-MM-DD]
//
// Read-only. On the VM, run it with the retention role's URL (/opt/aomx/retention.env), which can
// select pocket_runs and pocket_board_views. Prints one JSON line: devices whose first verified
// run falls in the window, split by whether they opened a board tab that day, with how many
// finished another verified run on a later Mexico City day within seven days. Cohorts younger
// than seven days are counted as pending, and under 100 players the read is directional.
import { PostgresPocketStore } from '../src/pocket/store.mjs';
import { pocketDay } from '../src/pocket/service.mjs';

const url = process.env.AOMX_DATABASE_URL;
if (!url) throw new Error('AOMX_DATABASE_URL is required');
const args = process.argv.slice(2);
const option = name => { const at = args.indexOf(name); return at >= 0 ? args[at + 1] : null; };
const today = pocketDay(new Date());
const from = option('--from') ?? '2026-12-14';
const to = option('--to') ?? today;
if (![from, to].every(day => /^\d{4}-\d\d-\d\d$/.test(day))) throw new Error('Usage: pocket-board-read [--from YYYY-MM-DD] [--to YYYY-MM-DD]');
const store = new PostgresPocketStore(url);
try {
  process.stdout.write(JSON.stringify(await store.boardRead({ from, to, today })) + '\n');
} finally { await store.close(); }
