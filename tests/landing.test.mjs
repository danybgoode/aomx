import { test } from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { existsSync, readFileSync, mkdtempSync } from 'node:fs';
import { join } from 'node:path';
import { tmpdir } from 'node:os';

test('landing locales share keys and the template renders both languages', () => {
  const out = mkdtempSync(join(tmpdir(), 'landing-'));
  execFileSync(process.execPath, ['scripts/build-landing.mjs', '--out', out], { stdio: 'pipe' });
  const es = readFileSync(join(out, 'index.html'), 'utf8');
  const en = readFileSync(join(out, 'en', 'index.html'), 'utf8');
  assert.match(es, /<html lang="es-MX">/);
  assert.match(en, /<html lang="en">/);
  for (const html of [es, en]) {
    assert.doesNotMatch(html, /\{\{/);
    assert.match(html, /hreflang="en" href="https:\/\/battleforlaroma\.com\/en\/"/);
    assert.match(html, /danybgoode\.itch\.io\/battle-for-la-roma-play/);
  }
});

test('each language has its own share card, and crawlers get real files', () => {
  const out = mkdtempSync(join(tmpdir(), 'landing-'));
  execFileSync(process.execPath, ['scripts/build-landing.mjs', '--out', out], { stdio: 'pipe' });
  for (const [path, card, url] of [['', 'share-azotea-es.jpg', '/'], ['en', 'share-azotea-en.jpg', '/en/']]) {
    const html = readFileSync(join(out, path, 'index.html'), 'utf8');
    assert.ok(html.includes(`property="og:image" content="https://battleforlaroma.com/assets/${card}"`));
    assert.ok(html.includes(`property="og:url" content="https://battleforlaroma.com${url}"`));
    assert.ok(readFileSync(join(out, 'assets', card)).length < 300 * 1024, 'WhatsApp drops heavy pictures');
    assert.ok(html.match(/<title>([^<]*)/)[1].length <= 60);
    assert.ok(html.match(/name="description" content="([^"]*)/)[1].length <= 160);
    const graph = JSON.parse(html.match(/ld\+json">(.*?)<\/script>/s)[1])['@graph'];
    assert.equal(graph.filter(node => node['@type'].includes('VideoGame')).length, 3);
    assert.equal(graph.find(node => node['@type'] === 'FAQPage').mainEntity.length, html.match(/<details>/g).length);
    assert.match(html, /google-site-verification/, 'Search Console drops the site without it');
    assert.match(readFileSync(join(out, path, '404.html'), 'utf8'), /noindex/);
  }
  assert.match(readFileSync(join(out, 'robots.txt'), 'utf8'), /Sitemap: https:\/\/battleforlaroma\.com\/sitemap\.xml/);
  assert.match(readFileSync(join(out, 'sitemap.xml'), 'utf8'), /<loc>https:\/\/battleforlaroma\.com\/en\/<\/loc>/);
  assert.doesNotMatch(readFileSync(join(out, 'llms.txt'), 'utf8'), /undefined|<[a-z]/);
});

test('Spanish copy follows the voice guide spelling rules', () => {
  const es = readFileSync('landing/i18n/es-MX.json', 'utf8');
  assert.doesNotMatch(es, /sólo/i, 'use "solo" without an accent');
  assert.doesNotMatch(es, /cóctel/i, 'use the Mexican spelling "coctel"');
  assert.doesNotMatch(es, /[“”]/, 'use « » quotes in Spanish copy');
});

test('the site buttons leave the top left corner to Pocket\'s own back button', () => {
  const css = readFileSync('landing/static/pocket-controls.css', 'utf8');
  assert.match(css, /body\.bflr-pocket-playing \.bflr-pocket-tools\{display:none\}/);
  const game = readFileSync('game/pocket/pocket_main.gd', 'utf8');
  assert.match(game, /func _open\(next: Control\) -> void:\n(?:\t.*\n)*?\t_set_pocket_playing\(true\)\n/, 'every screen hides them');
  assert.match(game, /func show_home\(\) -> void:\n(?:\t.*\n)*?\t_open\(home\)\n\t_set_pocket_playing\(false\)\n/, 'the hub brings them back');
});

test('the games always go by their full names, and the old tagline stays gone', () => {
  const files = ['landing/i18n/es-MX.json', 'landing/i18n/en.json', 'landing/src/index.html', 'landing/static/manifest.webmanifest', 'landing/static/pocket-controls.js',
    'web/rts/manifest.webmanifest', 'game/web_shell.html', 'scripts/assemble-first-party-site.mjs', 'scripts/build-landing.mjs', 'scripts/landing-cards.mjs', 'src/pocket/page.mjs'];
  for (const file of files) {
    // The offline cache of older builds keeps the name it was saved under.
    const text = readFileSync(file, 'utf8').replaceAll("'La Roma Pocket-sw-cache-'", '');
    assert.doesNotMatch(text, /(?<!Battle for )La Roma Pocket/, file);
    assert.doesNotMatch(text, /(?:short_name": |app-title" content=)"(?:La Roma|Pocket)"/, file);
    assert.doesNotMatch(text, /conquist(?:a|ar) sola|conquer itself|cuántos más\?|what army\?/i, file);
  }
  for (const locale of ['es-MX', 'en']) {
    assert.doesNotMatch(readFileSync(`landing/i18n/${locale}.json`, 'utf8'), /(?<!Battle for La Roma )\bPocket\b/, locale);
  }
});

test('every game has a link per language, and both open the same game', () => {
  const out = mkdtempSync(join(tmpdir(), 'landing-'));
  execFileSync(process.execPath, ['scripts/build-landing.mjs', '--out', out], { stdio: 'pipe' });
  const [home, homeEn] = ['index.html', 'en/index.html'].map(file => readFileSync(join(out, file), 'utf8'));
  for (const [game, card] of [['rts', 'azotea'], ['pocket', 'pocket-cards'], ['meteoro', 'meteoro']]) {
    const en = readFileSync(join(out, 'en/play', game, 'index.html'), 'utf8');
    assert.ok(en.includes(`property="og:url" content="https://battleforlaroma.com/en/play/${game}/"`));
    assert.ok(en.includes(`property="og:image" content="https://battleforlaroma.com/assets/share-${card}-en.jpg"`));
    assert.doesNotMatch(en, /Levanta|Juega|gratis|Carreritas|%[A-Z]+%|undefined/, 'the English link is only in English');
    assert.ok(en.includes(`location.replace('/play/${game}/' + location.search + location.hash)`), 'a challenge, a duel or a room survives the trip');
    for (const lang of ['es', 'en']) assert.ok(readFileSync(join(out, `assets/share-${card}-${lang}.jpg`)).length < 300 * 1024, 'WhatsApp drops heavy pictures');
    assert.ok(home.includes(`href="/play/${game}/"`) && homeEn.includes(`href="/en/play/${game}/"`));
  }
  const spanish = [readFileSync('game/web_shell.html', 'utf8').split('<style>')[0], readFileSync('scripts/assemble-first-party-site.mjs', 'utf8')];
  assert.ok(spanish[0].includes('assets/share-azotea-es.jpg'));
  for (const text of spanish) assert.doesNotMatch(text, /Build your|Play free|nothing to install|Race your|Five short/, 'the Spanish links are only in Spanish');
});

test('every mission has a link per language that lands right in it, and the share button sends the same ones', () => {
  const out = mkdtempSync(join(tmpdir(), 'landing-'));
  execFileSync(process.execPath, ['scripts/build-landing.mjs', '--out', out], { stdio: 'pipe' });
  const game = readFileSync('game/mission_links.gd', 'utf8');
  const sitemap = readFileSync(join(out, 'sitemap.xml'), 'utf8');
  for (const lang of ['es-MX', 'en']) {
    const { missions } = JSON.parse(readFileSync(`landing/i18n/${lang}.json`, 'utf8'));
    for (const key of ['ajolote', 'emos']) {
      const { path, title } = missions[key];
      const page = readFileSync(join(out, path, 'index.html'), 'utf8');
      const picture = `assets/share-mision-${key}-${lang.slice(0, 2)}.jpg`;
      assert.ok(page.includes(`location.replace('/play/rts/?mision=${key}')`) && page.includes(`<html lang="${lang}">`));
      assert.ok(page.includes(`property="og:title" content="${title}"`) && page.includes(`content="https://battleforlaroma.com/${picture}"`));
      assert.ok(page.includes(`property="og:url" content="https://battleforlaroma.com/${path}"`) && sitemap.includes(`<loc>https://battleforlaroma.com/${path}</loc>`));
      assert.doesNotMatch(page, /%[A-Z]+%|undefined/);
      assert.ok(readFileSync(join(out, picture)).length < 300 * 1024, 'WhatsApp drops heavy pictures');
      assert.ok(game.includes(`"${key}": {`) && game.includes(`"${path}"`), 'the game shares this address');
    }
  }
});

test('the first address sends pages to the new one and nothing else changes', async () => {
  const { default: worker } = await import('../landing/static/_worker.js');
  const env = { ASSETS: { fetch: async () => new Response('page') } };
  const ask = url => worker.fetch(new Request(url), env);
  const moved = await ask('https://battle-for-la-roma.pages.dev/play/rts/?reto=abc');
  assert.equal(moved.status, 301);
  assert.equal(moved.headers.get('location'), 'https://battleforlaroma.com/play/rts/?reto=abc');
  assert.equal(await (await ask('https://battleforlaroma.com/')).text(), 'page');
  assert.equal(await (await ask('https://abc123.battle-for-la-roma.pages.dev/')).text(), 'page', 'previews stay where they are');
  const { include } = JSON.parse(readFileSync('landing/static/_routes.json', 'utf8'));
  assert.ok(!include.some(path => /^\/(play\/)?\*|worker/.test(path)), 'service workers must stay reachable at the first address');
});

test('the page starts with the game: real logo and icon, one button straight into a match, every picture in place', () => {
  const out = mkdtempSync(join(tmpdir(), 'landing-'));
  execFileSync(process.execPath, ['scripts/build-landing.mjs', '--out', out], { stdio: 'pipe' });
  for (const [path, play] of [['', '/play/rts/'], ['en', '/en/play/rts/']]) {
    const html = readFileSync(join(out, path, 'index.html'), 'utf8');
    const hero = html.slice(html.indexOf('id="inicio"'), html.indexOf('class="tick"'));
    assert.ok(hero.includes(`<a class="btn big" href="${play}">`), 'the first button plays');
    assert.ok(html.indexOf('id="inicio"') < html.indexOf('id="juegos"'), 'the hero comes first');
    for (const club of ['Regios', 'Poblanos', 'Oaxaqueños', 'Veracruzanos', 'Taquero', 'Foráneo']) assert.ok(html.includes(`>${club}<`), `${club} is written on the page`);
    const files = new Set([...html.matchAll(/(?:src|href|data-poster)="(\/assets\/[^"?]+)/g)].map(m => m[1]));
    for (const [, name] of html.matchAll(/data-strip="([^"]+)"/g)) files.add(`/assets/calle/${name}.webp`);
    for (const [, name] of html.matchAll(/data-sound="([^"]+)"/g)) files.add(`/assets/calle/${name}.mp3`);
    assert.ok(files.size > 40);
    for (const file of files) assert.ok(existsSync(join(out, file)), file);
    const coming = html.slice(html.indexOf('id="preventa"'), html.indexOf('id="juegos"'));
    assert.equal(coming.match(/<article>/g).length, coming.match(/<em>[^<]*(?:Todavía no se juega|Not playable yet)\./g).length, 'nothing unbuilt looks playable');
  }
  assert.equal(readFileSync(join(out, 'assets/calle/logo.svg'), 'utf8'), readFileSync('game/assets/brand/logo.svg', 'utf8'));
  assert.equal(readFileSync(join(out, 'assets/favicon.svg'), 'utf8'), readFileSync('game/assets/brand/app-icon.svg', 'utf8'));
  // What the page's script asks for by name.
  const js = readFileSync('landing/src/index.html', 'utf8');
  const actors = Object.keys(JSON.parse(readFileSync('landing/src/actors.json', 'utf8')));
  for (const who of actors) assert.ok(existsSync(join(out, `assets/calle/${who}_${who === 'ella' ? 'street' : 'blue'}.webp`)), who);
  for (const [, name] of js.matchAll(/D\('(px_\w+)'/g)) assert.ok(existsSync(join(out, `assets/calle/${name}.webp`)), name);
  for (const club of ['regios', 'poblanos', 'oaxaquenos', 'veracruzanos']) for (const building of ['depot', 'barracks', 'roma_command_post', 'housing', 'registry']) {
    assert.ok(existsSync(join(out, `assets/calle/px_building_${building}_${club}.webp`)), `${building} ${club}`);
  }
});

test('journalists get facts, an address and pictures that download, in both languages', () => {
  const out = mkdtempSync(join(tmpdir(), 'landing-'));
  execFileSync(process.execPath, ['scripts/build-landing.mjs', '--out', out], { stdio: 'pipe' });
  const again = mkdtempSync(join(tmpdir(), 'landing-'));
  execFileSync(process.execPath, ['scripts/build-landing.mjs', '--out', again], { stdio: 'pipe', env: { ...process.env, TZ: 'Asia/Tokyo' } });
  const zip = 'assets/prensa/battle-for-la-roma-prensa.zip';
  assert.ok(readFileSync(join(out, zip)).equals(readFileSync(join(again, zip))), 'the same files give the same ZIP');
  const zipped = execFileSync('unzip', ['-Z1', join(out, 'assets/prensa/battle-for-la-roma-prensa.zip')], { encoding: 'utf8' }).trim().split('\n');
  for (const [path, home, play] of [['prensa', 'index.html', '/play/rts/'], ['en/press', 'en/index.html', '/en/play/rts/']]) {
    const html = readFileSync(join(out, path, 'index.html'), 'utf8');
    assert.doesNotMatch(html, /\{\{|undefined/);
    assert.ok(readFileSync(join(out, home), 'utf8').includes(`href="/${path}/"`), 'the footer leads here');
    assert.ok(html.includes(`rel="canonical" href="https://battleforlaroma.com/${path}/"`));
    assert.ok(html.includes(`<a class="btn" href="${play}">`));
    // Without these marks Cloudflare swaps the address for "[email protected]" until a script runs.
    assert.match(html, /<!--email_off--><a [^>]*href="mailto:prensa@battleforlaroma\.com">prensa@battleforlaroma\.com<\/a><!--\/email_off-->/);
    const files = [...html.matchAll(/(?:src|href|poster)="(\/assets\/[^"?]+)/g)].map(m => m[1]);
    for (const file of files) assert.ok(existsSync(join(out, file)), file);
    for (const file of files.filter(f => /prensa\/.*\.(jpg|png|svg|gif|mp4)$/.test(f))) assert.ok(zipped.includes(file.split('/').pop()), `${file} is in the ZIP`);
    assert.ok(readFileSync(join(out, 'sitemap.xml'), 'utf8').includes(`<loc>https://battleforlaroma.com/${path}/</loc>`));
  }
});
