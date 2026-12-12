// Renders the Ilustrado CDMX cast (owner-chosen direction for Hora Pico, 2026-12-11) from art/ilustrado.
//
//   node scripts/render-ilustrado-art.mjs      render art/ilustrado into game/assets/render/ilustrado + ilustrado-pack.json
//
// Needs Google Chrome (headless). Set CHROME_BIN to override the path. The pack records the hash of its
// sources, so scripts/validate-art-manifest.mjs fails when they change without a re-render.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const chrome = process.env.CHROME_BIN || '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const out = path.join(root, 'game/assets/render/ilustrado');
const page = path.join(root, 'art/ilustrado/render.html');
const sha = buf => crypto.createHash('sha256').update(buf).digest('hex');
export const SOURCES = ['art/ilustrado/cast.js', 'art/ilustrado/render.html'];
export const sourceHash = () => sha(Buffer.concat(SOURCES.map(f => fs.readFileSync(path.join(root, f)))));

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const html = execFileSync(chrome, ['--headless=new', '--disable-gpu', '--allow-file-access-from-files', '--force-device-scale-factor=1',
    '--virtual-time-budget=120000', '--dump-dom', 'file://' + page], { maxBuffer: 512 * 1024 * 1024, stdio: ['ignore', 'pipe', 'ignore'] }).toString();
  const match = html.match(/<pre id="out">([\s\S]*?)<\/pre>/);
  if (!match) throw new Error('render page produced no output');
  const text = match[1].replace(/&lt;/g, '<').replace(/&gt;/g, '>').replace(/&quot;/g, '"').replace(/&amp;/g, '&');
  if (text.startsWith('ERROR') || text === 'pending') throw new Error('render failed: ' + text.slice(0, 2000));
  const sprites = JSON.parse(text);
  // Keep Godot's .import files (their uids) for sprites that still exist; drop only stale sprites.
  fs.mkdirSync(out, { recursive: true });
  const keep = new Set(sprites.map(s => s.id + '.png'));
  for (const file of fs.readdirSync(out)) if (!keep.has(file.replace(/\.import$/, ''))) fs.rmSync(path.join(out, file));
  const assets = [];
  let bytes = 0;
  for (const s of sprites) {
    const file = path.join(out, s.id + '.png');
    fs.writeFileSync(file, Buffer.from(s.png.split(',')[1], 'base64'));
    execFileSync('magick', [file, '-define', 'png:color-type=6', '-define', 'png:compression-level=9', '-strip', file]);
    const png = fs.readFileSync(file);
    bytes += png.length;
    const record = { id: s.id, category: s.category, path: `res://assets/render/ilustrado/${s.id}.png`, canvas: s.canvas, scale: 3, pivot: s.pivot,
      rights: 'project-original-procedural', runtime_use: 'match', export_sha256: sha(png), export_recipe: `scripts/render-ilustrado-art.mjs:${s.id}` };
    if (s.frames) { record.frames = s.frames; record.faces = s.faces; }
    assets.push(record);
  }
  const pack = { schema_version: 1, pack: 'ilustrado', scale: 3, source_sha256: sourceHash(), sources: SOURCES, assets };
  fs.writeFileSync(path.join(root, 'game/assets/ilustrado-pack.json'), JSON.stringify(pack, null, 1) + '\n');
  console.log(`ilustrado: ${assets.length} sprites, ${(bytes / 1024 / 1024).toFixed(2)} MB`);
}
