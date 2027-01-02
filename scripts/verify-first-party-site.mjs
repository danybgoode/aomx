#!/usr/bin/env node
// Verify the assembled first-party site locally or byte-for-byte from Cloudflare Pages.
import fs from 'node:fs';
import path from 'node:path';
import { createHash } from 'node:crypto';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const site = path.join(root, 'dist/landing');
const mode = process.argv.includes('--remote') ? 'remote' : 'local';
const origin = process.env.AOMX_FIRST_PARTY_SITE_ORIGIN ?? 'https://battleforlaroma.com';
const releasePath = path.join(site, 'site-release.json');
if (!fs.existsSync(releasePath)) throw new Error('dist/landing/site-release.json is missing; assemble the site first');
const release = JSON.parse(fs.readFileSync(releasePath, 'utf8'));
const checks = [];
const record = (name, ok, detail = '') => checks.push({ name, ok, detail });
const sha256 = bytes => createHash('sha256').update(bytes).digest('hex');
const withoutEmailMarks = item => {
  const local = fs.readFileSync(path.join(site, item.path));
  if (sha256(local) !== item.sha256) throw new Error(`dist/landing/${item.path} does not match its release manifest`);
  return Buffer.from(local.toString('utf8').replace(/<!--\/?email_off-->/g, ''));
};

if (mode === 'remote' && (new URL(origin).origin !== origin || new URL(origin).protocol !== 'https:')) {
  throw new Error('AOMX_FIRST_PARTY_SITE_ORIGIN must be one exact HTTPS origin');
}

if (mode === 'local') {
  for (const item of release.files) {
    const file = path.join(site, item.path);
    const exists = fs.existsSync(file);
    const bytes = exists ? fs.readFileSync(file) : null;
    record(`local ${item.path}`, !!bytes && bytes.length === item.bytes && sha256(bytes) === item.sha256);
  }
} else {
  const releaseResponse = await fetch(`${origin}/site-release.json`, { signal: AbortSignal.timeout(30000) }).catch(() => null);
  if (!releaseResponse?.ok) throw new Error(`${origin}/site-release.json returned ${releaseResponse?.status ?? 'no response'}`);
  const servedRelease = await releaseResponse.json();
  record('served site manifest matches source and game builds', servedRelease.source_commit === release.source_commit &&
    servedRelease.rts_build_id === release.rts_build_id && servedRelease.pocket_build_id === release.pocket_build_id &&
    servedRelease.meteoro_commit === release.meteoro_commit &&
    JSON.stringify(servedRelease.files) === JSON.stringify(release.files),
    `${servedRelease.source_commit?.slice(0, 12)} · ${servedRelease.rts_build_id} · ${servedRelease.pocket_build_id}`);

  let next = 0;
  const workers = Array.from({ length: 8 }, async () => {
    while (true) {
      const index = next++;
      if (index >= release.files.length) return;
      const item = release.files[index];
      const response = await fetch(`${origin}/${item.path}`, { signal: AbortSignal.timeout(60000) }).catch(() => null);
      if (!response?.ok) {
        record(`served ${item.path}`, false, String(response?.status ?? 'no response'));
        continue;
      }
      const bytes = Buffer.from(await response.arrayBuffer());
      const encoding = response.headers.get('content-encoding');
      const decodedOk = item.content_encoding
        ? encoding === item.content_encoding && bytes.length === item.decoded_bytes && sha256(bytes) === item.decoded_sha256
        : bytes.length === item.bytes && sha256(bytes) === item.sha256;
      // On the live domain Cloudflare reads the email_off marks and serves the page without them.
      const ok = decodedOk || (item.path.endsWith('.html') && bytes.equals(withoutEmailMarks(item)));
      record(`served ${item.path}`, ok, ok
        ? `${item.bytes} stored bytes${item.content_encoding ? ` · ${bytes.length} decoded · ${encoding}` : ''}`
        : `encoding ${encoding ?? 'none'}, decoded length ${bytes.length}`);
    }
  });
  await Promise.all(workers);

  const webAssembly = await fetch(`${origin}/play/pocket/index.wasm`, { method: 'HEAD' }).catch(() => null);
  if (webAssembly?.ok) record('Pocket WebAssembly MIME and encoding', /application\/wasm/i.test(webAssembly.headers.get('content-type') ?? '') &&
    webAssembly.headers.get('content-encoding') === 'br', `${webAssembly.headers.get('content-type') ?? 'missing'} · ${webAssembly.headers.get('content-encoding') ?? 'uncompressed'}`);
  else record('Pocket WebAssembly route', false, String(webAssembly?.status ?? 'no response'));

  // An address that doesn't exist must say so, and robots.txt must not be the home page.
  const lost = await fetch(`${origin}/no-such-street/`).catch(() => null);
  record('a wrong address answers 404', lost?.status === 404, String(lost?.status ?? 'no response'));
  if (origin === 'https://battleforlaroma.com') {
    for (const [from, to] of [['https://battle-for-la-roma.pages.dev/', '/'], ['https://battle-for-la-roma.pages.dev/play/rts/?reto=x', '/play/rts/?reto=x'], ['https://battle-for-la-roma.pages.dev/en/play/pocket/', '/en/play/pocket/'], ['https://www.battleforlaroma.com/en/', '/en/']]) {
      const moved = await fetch(from, { redirect: 'manual' }).catch(() => null);
      record(`${from} moves to the new address`, moved?.status === 301 && moved.headers.get('location') === origin + to, String(moved?.status ?? 'no response'));
    }
  }
  const robots = await fetch(`${origin}/robots.txt`).catch(() => null);
  record('robots.txt is plain text', /text\/plain/.test(robots?.headers.get('content-type') ?? ''), robots?.headers.get('content-type') ?? '');

  // Meteoro's online play needs its match server (Oracle VM tenant `meteoro`) up behind the socket URL it was built with.
  const meteoroHealthUrl = release.meteoro_ws_url?.replace(/^wss:/, 'https:').replace(/\/ws$/, '/api/health');
  const meteoroHealth = meteoroHealthUrl
    ? await fetch(meteoroHealthUrl, { signal: AbortSignal.timeout(15000) }).then(r => r.ok ? r.json() : null).catch(() => null)
    : null;
  record('Meteoro match server answers', meteoroHealth?.ok === true, meteoroHealthUrl ?? 'no meteoro_ws_url in the release');
}

const manifest = JSON.parse(fs.readFileSync(path.join(site, 'manifest.webmanifest'), 'utf8'));
record('install opens Pocket directly', manifest.start_url === '/play/pocket/' && manifest.display === 'standalone');
record('Pocket is in portrait', manifest.orientation === 'portrait');
record('every Web game route is in the site manifest', ['rts', 'pocket', 'meteoro'].every(game =>
  release.files.some(file => file.path === `play/${game}/index.html`)));
const pocketHtmlPath = path.join(site, 'play/pocket/index.html');
const pocketHtml = fs.readFileSync(pocketHtmlPath, 'utf8');
record('Pocket embeds offline-safe controls and iOS viewport settings', /bflr-pocket-tools/.test(pocketHtml) &&
  /viewport-fit=cover/.test(pocketHtml) && !/pocket-controls\.(?:css|js)/.test(pocketHtml));
const picture = file => fs.readFileSync(path.join(site, file)).toString('base64');
record('Browsers and search engines get our icon, not the engine\'s robot', fs.existsSync(path.join(site, 'favicon.ico')) &&
  picture('play/pocket/index.icon.png') === picture('pwa-192.png'));
const rtsHtml = fs.readFileSync(path.join(site, 'play/rts/index.html'), 'utf8');
const rtsManifest = JSON.parse(fs.readFileSync(path.join(site, 'play/rts/manifest.webmanifest'), 'utf8'));
record('RTS has its own loading page and opens full screen from a phone', /laRomaReady/.test(rtsHtml) && !/\$GODOT/.test(rtsHtml) &&
  rtsManifest.display === 'fullscreen' && rtsManifest.icons.every(icon => fs.existsSync(path.join(site, 'play/rts', icon.src))) &&
  ['loading.png', 'logo.png', 'letters.woff2', 'icon-180.png'].every(name => fs.existsSync(path.join(site, 'play/rts', name))));
const rtsWorker = fs.readFileSync(path.join(site, 'play/rts/service-worker.js'), 'utf8');
const rtsKept = JSON.parse(rtsWorker.match(/const FILES = (\{.*\});/)?.[1] ?? '{}');
record('RTS keeps its own whole build for playing without internet', rtsWorker.includes(JSON.stringify(release.rts_build_id)) &&
  rtsHtml.includes(`content="${release.rts_build_id}"`) && ['./', 'index.js', 'index.wasm', 'index.pck', 'loading.png'].every(name => rtsKept[name]) &&
  Object.entries(rtsKept).every(([name, print]) => {
    const served = release.files.find(entry => entry.path === `play/rts/${name === './' ? 'index.html' : name}`);
    return served && (served.decoded_sha256 ?? served.sha256) === print;
  }));
record('every game counts visits and started matches', ['rts', 'pocket', 'meteoro'].every(game =>
  (fs.readFileSync(path.join(site, `play/${game}/index.html`), 'utf8').match(/<script async src="https:\/\/tally\.goldenfrijoles\.com\/t\.js" data-site="laroma" data-coarse="1">/g) ?? []).length === 1));
record('offline copies at the first address move to the new one', ['play/rts/service-worker.js', 'play/pocket/index.service.worker.js'].every(name =>
  fs.readFileSync(path.join(site, name), 'utf8').includes("self.location.hostname === 'battle-for-la-roma.pages.dev'")));
for (const page of ['', 'en/', 'prensa/', 'en/press/', 'play/rts/', 'en/play/rts/', 'play/pocket/', 'en/play/pocket/', 'play/meteoro/', 'en/play/meteoro/',
  'ajolote/', 'en/axolotl/', 'emos-contra-punks/', 'en/emos-vs-punks/']) {
  const html = fs.readFileSync(path.join(site, page, 'index.html'), 'utf8');
  const image = html.match(/property="og:image" content="https:\/\/battleforlaroma\.com\/([^"]+)"/g) ?? [];
  const file = image[0]?.match(/battleforlaroma\.com\/([^"]+)"/)[1];
  record(`/${page} has one share picture`, image.length === 1 && release.files.some(entry => entry.path === file && entry.bytes < 300 * 1024), file ?? 'none');
}
const failed = checks.filter(check => !check.ok);
console.log(`${failed.length ? `${failed.length} failed` : `all ${checks.length} checks passed`} · ${mode} first-party site check`);
for (const check of failed) console.error(`FAIL ${check.name}${check.detail ? ` — ${check.detail}` : ''}`);
if (failed.length) process.exit(1);
