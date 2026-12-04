// Cuts sprites out of the owner's concept boards (commercial rights confirmed
// 2026-10-16, see docs/art/reference-inventory.md) and exports runtime PNGs.
//
//   node scripts/export-board-art.mjs --extract   re-cut sources from references/newArtWork (local only)
//   node scripts/export-board-art.mjs             export from the tracked cuts in game/assets/source/board
//
// The boards stay out of the repo; each tracked cut records its board and rectangle.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const assets = path.join(root, 'game/assets');
const cuts = path.join(assets, 'source/board');
const output = path.join(assets, 'render/board');
const boards = path.join(root, 'references/newArtWork');
const sha = file => crypto.createHash('sha256').update(fs.readFileSync(file)).digest('hex');
const magick = args => execFileSync('magick', args);

// id, category, board, crop, canvas, pivot, footprint, fit, extra ImageMagick steps on the cut
const site = { canvas: [56, 56], pivot: [28, 51], footprint: [1, 1], fit: '54x52' };
const block = { canvas: [96, 124], pivot: [48, 110], footprint: [2, 2], fit: '94x120' };
// The phone booth becomes an ATM: blue body, gold header and a pixel-drawn $ (no font needed).
const rect = (x1, y1, x2, y2) => ['-draw', `rectangle ${x1},${y1} ${x2},${y2}`];
const ATM = ['-modulate', '105,95,14', '-stroke', 'none', '-fill', '#2b1d05', ...rect(3, 0, 36, 20), '-fill', '#ffd65c', ...rect(5, 2, 34, 18),
  '-fill', '#143a52', ...rect(15, 5, 24, 6), ...rect(15, 7, 16, 9), ...rect(15, 10, 24, 11), ...rect(23, 12, 24, 13), ...rect(15, 14, 24, 15), ...rect(19, 3, 20, 17)];
const SPRITES = [
  ['prop_site_comida', 'prop', 'BUILDINGS', '94x100+1044+680', site],
  ['prop_site_materiales', 'prop', 'props', '88x74+1364+34', site],
  ['prop_site_varos', 'prop', 'props', '44x86+556+136', { ...site, fit: '54x50', steps: ATM }],
  ['prop_site_terrenos', 'prop', 'BUILDINGS', '128x104+1394+676', site],
  ...Object.entries({
    centro: '112x128+1180+470', condesa: '106x124+404+344', coyoacan: '100x116+608+356',
    delvalle: '98x124+508+344', offices: '112x126+1300+470', polanco: '110x124+812+344',
    romanorte: '100x122+302+346', santafe: '94x144+928+326', tepito: '106x124+706+344'
  }).map(([name, crop]) => [`prop_block_${name}`, 'prop', 'BUILDINGS', crop, block])
];

fs.mkdirSync(cuts, { recursive: true });
fs.mkdirSync(output, { recursive: true });
if (process.argv.includes('--extract')) {
  for (const [id, , board, crop] of SPRITES) {
    magick([path.join(boards, `${board}.jpg`), '-crop', crop, '+repage', '-alpha', 'set',
      '-bordercolor', 'rgb(5,15,21)', '-border', '2', '-fuzz', '9%', '-fill', 'none',
      '-draw', 'alpha 0,0 floodfill', '-shave', '2x2',
      // Drop specks the flood fill leaves behind, keeping the largest pieces.
      '(', '+clone', '-alpha', 'extract', '-threshold', '50%', '-define', 'connected-components:area-threshold=60',
      '-define', 'connected-components:mean-color=true', '-connected-components', '8', ')',
      '-compose', 'CopyOpacity', '-composite', '-trim', '+repage', '-strip', `PNG32:${path.join(cuts, `${id}.png`)}`]);
  }
}

const records = SPRITES.map(([id, category, board, crop, spec]) => {
  const cut = path.join(cuts, `${id}.png`);
  const file = path.join(output, `${id}.png`);
  magick([cut, ...(spec.steps ?? []), '-filter', 'Lanczos', '-resize', spec.fit, '-background', 'none', '-gravity', 'south',
    '-extent', spec.canvas.join('x'), '-strip', `PNG32:${file}`]);
  return { id, category, path: `res://assets/render/board/${id}.png`, source: `res://assets/source/board/${id}.png`,
    canvas: spec.canvas, pivot: spec.pivot, footprint: spec.footprint, anchor: 'ground_center', states: ['static'],
    directions: [], frame_ms: 0, rights: 'owner-confirmed-commercial-2026-10-16', runtime_use: 'match',
    cut_from: `references/newArtWork/${board}.jpg ${crop}`, source_sha256: sha(cut), export_sha256: sha(file),
    export_recipe: `scripts/export-board-art.mjs:${id}` };
});
fs.writeFileSync(path.join(assets, 'board-pack.json'), JSON.stringify({ schema_version: 1, pack: 'la-roma-board-art-v1',
  tile_ground_size: [48, 24], assets: records }, null, 2) + '\n');
console.log(`Exported ${records.length} board sprites`);
