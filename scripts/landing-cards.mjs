#!/usr/bin/env node
// Photographs landing/share/card.html into the pictures shown when a link is shared (1200×630, under 300 KB for WhatsApp).
// Usage: npm run landing:cards [-- share-pocket-cards-es …]   (needs Google Chrome and ImageMagick; run it only when the art or the hooks change)
import { execFileSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join } from 'node:path';
import { fileURLToPath, pathToFileURL } from 'node:url';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const chrome = process.env.CHROME_BIN ?? '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome';
const template = readFileSync(join(root, 'landing/share/card.html'), 'utf8');
const locale = name => JSON.parse(readFileSync(join(root, `landing/i18n/${name}.json`), 'utf8')).shareCard;
const [es, en] = [locale('es-MX'), locale('en')];
const missions = name => JSON.parse(readFileSync(join(root, `landing/i18n/${name}.json`), 'utf8')).missions;
// Every link has a picture in its own language. The home page and the RTS share one: same game, same tagline.
const cards = {
  'share-azotea-es': { kind: 'rts', hook: es.hook, pill: es.pill },
  'share-azotea-en': { kind: 'rts', hook: en.hook, pill: en.pill },
  'share-pocket-cards-es': { kind: 'pocket', hook: 'Pocket', pill: 'Juega gratis en tu celular' },
  'share-pocket-cards-en': { kind: 'pocket', hook: 'Pocket', pill: 'Play free on your phone' },
  'share-meteoro-es': { kind: 'meteoro', hook: 'Meteoro', sub: 'Carreritas de La Roma', pill: 'Corre gratis en línea' },
  'share-meteoro-en': { kind: 'meteoro', hook: 'Meteoro', sub: 'Toy-car races in La Roma', pill: 'Race free online' },
  ...Object.fromEntries(['es-MX', 'en'].flatMap(name => ['ajolote', 'emos'].map(key => [`share-mision-${key}-${name.slice(0, 2)}`,
    { kind: 'mission', scene: `mision-${key}.webp`, hook: missions(name)[key].hook, pill: missions(name).pill }]))),
};
const work = mkdtempSync(join(tmpdir(), 'cards-'));
try {
  for (const [name, data] of Object.entries(cards).filter(([name]) => process.argv.length < 3 || process.argv.includes(name))) {
    const page = join(root, 'landing/share', `.${name}.html`);
    const shot = join(work, `${name}.png`);
    const out = join(root, 'landing/assets', `${name}.jpg`);
    writeFileSync(page, template.replace('%DATA%', () => JSON.stringify(data)));
    try {
      execFileSync(chrome, ['--headless=new', `--user-data-dir=${join(work, name)}`, '--allow-file-access-from-files', '--hide-scrollbars',
        '--force-device-scale-factor=1', '--window-size=1200,630', '--virtual-time-budget=4000', `--screenshot=${shot}`,
        pathToFileURL(page).href], { stdio: 'ignore', timeout: 60_000 });
    } finally { rmSync(page, { force: true }); }
    execFileSync('magick', [shot, '-crop', '1200x630+0+0', '+repage', '-strip', '-sampling-factor', '4:4:4',
      '-define', 'jpeg:extent=290KB', out]);
    if (statSync(out).size < 60 * 1024) throw new Error(`${name}.jpg came out nearly empty: open landing/share/card.html and check its script`);
    console.log(`${name}.jpg ${(statSync(out).size / 1024).toFixed(0)} KB`);
  }
} finally { rmSync(work, { recursive: true, force: true, maxRetries: 5 }); }
