#!/usr/bin/env node
// Assemble the bilingual landing page with the matching RTS and Pocket Web exports, plus Meteoro's static build.
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { brotliCompressSync, constants as zlibConstants } from 'node:zlib';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const site = path.join(root, 'dist/landing');
const publicDist = path.join(root, 'dist/public');
const pocketDist = path.join(root, 'dist/pocket');
const maxFileBytes = 25 * 1024 * 1024;

function run(command, args, options = {}) {
  const result = spawnSync(command, args, { cwd: root, encoding: 'utf8', stdio: 'inherit', ...options });
  if (result.status !== 0) throw new Error(`${command} exited ${result.status ?? result.error?.message}`);
}

function readJson(file) {
  return JSON.parse(fs.readFileSync(file, 'utf8'));
}

function safeZipEntries(zip) {
  const result = spawnSync('unzip', ['-Z1', zip], { cwd: root, encoding: 'utf8' });
  if (result.status !== 0) throw new Error(`Could not list ${path.basename(zip)}`);
  const entries = result.stdout.split(/\r?\n/).filter(Boolean);
  if (!entries.length || entries.some(name => name.startsWith('/') || name.split('/').includes('..'))) {
    throw new Error(`${path.basename(zip)} contains an unsafe or empty path`);
  }
  return entries;
}

function walk(directory) {
  const files = [];
  for (const entry of fs.readdirSync(directory, { withFileTypes: true })) {
    const full = path.join(directory, entry.name);
    if (entry.isDirectory()) files.push(...walk(full));
    else if (entry.isFile()) files.push(full);
  }
  return files;
}

function sha256(file) {
  return createHash('sha256').update(fs.readFileSync(file)).digest('hex');
}

function compressGodotPayloads(directory) {
  const compressed = new Map();
  for (const file of walk(directory)) {
    if (!/\.(?:wasm|pck)$/i.test(file)) continue;
    const original = fs.readFileSync(file);
    const encoded = brotliCompressSync(original, { params: { [zlibConstants.BROTLI_PARAM_QUALITY]: 5 } });
    if (encoded.length >= original.length) throw new Error(`${path.basename(file)} did not shrink with Brotli`);
    fs.writeFileSync(file, encoded);
    compressed.set(file, { content_encoding: 'br', decoded_bytes: original.length,
      decoded_sha256: createHash('sha256').update(original).digest('hex') });
  }
  return compressed;
}

function extractWebPackage(zip, destination) {
  const entries = safeZipEntries(zip);
  if (!entries.includes('index.html')) throw new Error(`${path.basename(zip)} has no root index.html`);
  fs.mkdirSync(destination, { recursive: true });
  run('unzip', ['-q', zip, '-d', destination]);
}

// What a chat shows when someone shares a game's own link, in Spanish: the English links are in scripts/build-landing.mjs.
// The RTS carries its tags in game/web_shell.html.
function shareTags(game, title, description, alt, card = game) {
  const origin = 'https://battleforlaroma.com';
  return [
    `<meta name="description" content="${description}">`,
    `<link rel="canonical" href="${origin}/play/${game}/">`,
    '<meta property="og:type" content="website">',
    '<meta property="og:site_name" content="Battle for La Roma">',
    `<meta property="og:title" content="${title}">`,
    `<meta property="og:description" content="${description}">`,
    `<meta property="og:url" content="${origin}/play/${game}/">`,
    `<meta property="og:image" content="${origin}/assets/share-${card}-es.jpg">`,
    '<meta property="og:locale" content="es_MX">',
    '<meta property="og:image:type" content="image/jpeg">',
    '<meta property="og:image:width" content="1200">',
    '<meta property="og:image:height" content="630">',
    `<meta property="og:image:alt" content="${alt}">`,
    '<meta name="twitter:card" content="summary_large_image">',
  ];
}

// Visits and started matches for tally, as on the landing page. async: no game waits for it. coarse: no room codes or other parts of the address.
// The RTS has the same line in game/web_shell.html, because its offline copy checks that page.
const counter = '<script async src="https://tally.goldenfrijoles.com/t.js" data-site="laroma" data-coarse="1"></script>';

const publicBuild = process.argv.includes('--public-build') ? process.argv[process.argv.indexOf('--public-build') + 1] : null;
const pocketBuild = process.argv.includes('--pocket-build') ? process.argv[process.argv.indexOf('--pocket-build') + 1] : null;
const meteoroDistArg = process.argv.includes('--meteoro-dist') ? process.argv[process.argv.indexOf('--meteoro-dist') + 1] : null;
if (!publicBuild || !pocketBuild || !meteoroDistArg) {
  console.error('Usage: node scripts/assemble-first-party-site.mjs --public-build <id> --pocket-build <id> --meteoro-dist <meteoro/dist>');
  process.exit(2);
}

// Meteoro (danybgoode/meteoro) is a separate repo: `npm run build:site` there builds dist/ for /play/meteoro/ and
// stamps meteoro-build.json. Its online matches run on the Oracle VM tenant `meteoro`, not on the aomx match host.
const meteoroDist = path.resolve(meteoroDistArg);
const meteoroStamp = readJson(path.join(meteoroDist, 'meteoro-build.json'));
{
  const meteoroRepo = path.dirname(meteoroDist);
  const onMain = spawnSync('git', ['-C', meteoroRepo, 'merge-base', '--is-ancestor', meteoroStamp.commit ?? '', 'origin/main']).status === 0;
  const html = fs.existsSync(path.join(meteoroDist, 'index.html')) ? fs.readFileSync(path.join(meteoroDist, 'index.html'), 'utf8') : '';
  if (meteoroStamp.format !== 1 || meteoroStamp.game !== 'meteoro' || meteoroStamp.base !== '/play/meteoro/' ||
    meteoroStamp.source_clean !== true || !/^wss:\/\//.test(meteoroStamp.ws_url ?? '') || !onMain ||
    !/src="\/play\/meteoro\/assets\//.test(html)) {
    throw new Error('Meteoro must be a clean `npm run build:site` from a commit on its origin/main, built for /play/meteoro/ with a wss:// match server');
  }
}

const publicManifest = readJson(path.join(publicDist, `${publicBuild}.json`));
const pocketManifest = readJson(path.join(pocketDist, `${pocketBuild}.json`));
const commit = spawnSync('git', ['rev-parse', 'HEAD'], { cwd: root, encoding: 'utf8' }).stdout.trim();
if (publicManifest.build_id !== publicBuild || pocketManifest.build_id !== pocketBuild ||
  !publicManifest.commit || publicManifest.commit !== pocketManifest.commit || !commit.startsWith(publicManifest.commit) ||
  publicManifest.source_clean !== true || pocketManifest.source_clean !== true) {
  throw new Error('RTS and Pocket exports must be clean builds from the current same source commit');
}

run('npm', ['run', 'landing:build']);
const playRoot = path.join(site, 'play');
fs.rmSync(playRoot, { recursive: true, force: true });
{
  const rtsZip = path.join(publicDist, publicManifest.web.file);
  const pocketZip = path.join(pocketDist, pocketManifest.web.file);
  const rtsOut = path.join(site, 'play/rts');
  const pocketOut = path.join(site, 'play/pocket');
  extractWebPackage(rtsZip, rtsOut);
  extractWebPackage(pocketZip, pocketOut);
  fs.cpSync(meteoroDist, path.join(site, 'play/meteoro'), { recursive: true });
  const moved = fs.readFileSync(path.join(root, 'landing/src/old-address-worker.js'), 'utf8');
  for (const worker of [path.join(rtsOut, 'service-worker.js'), path.join(pocketOut, 'index.service.worker.js')]) {
    fs.writeFileSync(worker, moved + fs.readFileSync(worker, 'utf8'));
  }
  const meteoroHtmlPath = path.join(site, 'play/meteoro/index.html');
  const meteoroHtml = fs.readFileSync(meteoroHtmlPath, 'utf8')
    .replace(/\s*<meta\s[^>]*?(?:name="(?:description|twitter:card)"|property="og:[^"]*")[^>]*>/g, '');
  fs.writeFileSync(meteoroHtmlPath, meteoroHtml.replace('</head>', `${shareTags('meteoro', 'Meteoro: Carreritas de La Roma',
    'Carritos de juguete sobre las mesas de la colonia y tres rivales. Corre en línea contra tus cuates, gratis y sin instalar nada.',
    'Cuatro carritos de juguete cruzan un puente de madera sobre un mantel de cuadros, con el logo de Battle for La Roma').join('\n')}\n${counter}\n</head>`));
  const compressedPayloads = new Map([
    ...compressGodotPayloads(rtsOut),
    ...compressGodotPayloads(pocketOut),
  ]);

  const pocketHtmlPath = path.join(pocketOut, 'index.html');
  let pocketHtml = fs.readFileSync(pocketHtmlPath, 'utf8');
  if (!/<head\b[^>]*>/i.test(pocketHtml) || !/<\/head>/i.test(pocketHtml)) throw new Error('Pocket export has no complete <head> element');
  const controlsCss = fs.readFileSync(path.join(site, 'pocket-controls.css'), 'utf8');
  const controlsJs = fs.readFileSync(path.join(site, 'pocket-controls.js'), 'utf8');
  const viewport = pocketHtml.match(/<meta\b(?=[^>]*name=["']viewport["'])[^>]*>/i);
  if (!viewport || !/content=["'][^"']*["']/i.test(viewport[0])) throw new Error('Pocket export has no viewport meta tag');
  pocketHtml = pocketHtml.replace(/<link\b[^>]*rel=["']manifest["'][^>]*>/gi, '');
  pocketHtml = pocketHtml.replace(/<meta\b(?=[^>]*name=["']viewport["'])[^>]*>/i, tag =>
    tag.replace(/content=["']([^"']*)["']/i, (_, content) => `content="${content.includes('viewport-fit=') ? content : `${content},viewport-fit=cover`}"`));
  const pocketHead = [
    ...shareTags('pocket', 'Battle for La Roma Pocket: cinco juegos cortos para una mano',
      'La pelea por la colonia, en lo que llega el micro. Gratis en tu celular o navegador, sin instalar nada.',
      'Tres cartas de personajes con el taquero al frente, y el logo de Battle for La Roma', 'pocket-cards'),
    '<link rel="manifest" href="/manifest.webmanifest">',
    '<link rel="apple-touch-icon" href="/apple-touch-icon.png?v=2">',
    '<meta name="apple-mobile-web-app-capable" content="yes">',
    '<meta name="apple-mobile-web-app-title" content="Battle for La Roma Pocket">',
    '<meta name="apple-mobile-web-app-status-bar-style" content="black">',
    `<style>${controlsCss}</style>`,
    `<script>${controlsJs}</script>`,
    counter,
  ].join('\n');
  pocketHtml = pocketHtml.replace(/<\/head>/i, `${pocketHead}\n</head>`);
  fs.writeFileSync(pocketHtmlPath, pocketHtml);
  fs.rmSync(path.join(pocketOut, 'manifest.webmanifest'), { force: true });

  fs.rmSync(path.join(site, 'pocket-controls.css'), { force: true });
  fs.rmSync(path.join(site, 'pocket-controls.js'), { force: true });
  for (const name of ['manifest.webmanifest', 'apple-touch-icon.png', 'pwa-192.png', 'pwa-512.png', 'pwa-maskable-512.png']) {
    if (!fs.existsSync(path.join(site, name))) throw new Error(`landing/static is missing ${name}`);
  }
  const pwaManifest = readJson(path.join(site, 'manifest.webmanifest'));
  if (pwaManifest.start_url !== '/play/pocket/' || pwaManifest.scope !== '/' || pwaManifest.display !== 'standalone') {
    throw new Error('PWA must launch Pocket directly with a first-party site scope');
  }
  if (!walk(pocketOut).some(file => /service.?worker/i.test(path.basename(file)))) {
    throw new Error('Pocket Web export did not include its PWA service worker');
  }

  const files = walk(site).filter(file => !['_headers', '_redirects', '_worker.js', '_routes.json'].includes(path.relative(site, file))).sort().map(file => {
    const bytes = fs.statSync(file).size;
    if (bytes > maxFileBytes) throw new Error(`${path.relative(site, file)} is ${(bytes / 1048576).toFixed(1)} MiB; Pages Direct Upload allows at most 25 MiB per file`);
    return { path: path.relative(site, file).split(path.sep).join('/'), bytes, sha256: sha256(file), ...(compressedPayloads.get(file) ?? {}) };
  });
  if (files.length > 20_000) throw new Error(`Site has ${files.length} files; Cloudflare Pages Direct Upload allows at most 20,000`);
  const release = {
    format: 1,
    source_commit: commit,
    rts_build_id: publicBuild,
    pocket_build_id: pocketBuild,
    meteoro_commit: meteoroStamp.commit,
    meteoro_ws_url: meteoroStamp.ws_url,
    generated_at: new Date().toISOString(),
    files,
  };
  fs.writeFileSync(path.join(site, 'site-release.json'), `${JSON.stringify(release, null, 2)}\n`);
  console.log(`Assembled ${files.length} site files for ${publicBuild} + ${pocketBuild} + meteoro ${meteoroStamp.commit.slice(0, 12)} from ${commit.slice(0, 12)}.`);
}
