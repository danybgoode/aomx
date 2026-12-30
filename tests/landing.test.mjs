import { test } from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { readFileSync, mkdtempSync } from 'node:fs';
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
    assert.match(html, /hreflang="en" href="https:\/\/battle-for-la-roma\.pages\.dev\/en\/"/);
    assert.match(html, /danybgoode\.itch\.io\/battle-for-la-roma-play/);
  }
});

test('each language has its own share card, and crawlers get real files', () => {
  const out = mkdtempSync(join(tmpdir(), 'landing-'));
  execFileSync(process.execPath, ['scripts/build-landing.mjs', '--out', out], { stdio: 'pipe' });
  for (const [path, card, url] of [['', 'share-es.jpg', '/'], ['en', 'share-en.jpg', '/en/']]) {
    const html = readFileSync(join(out, path, 'index.html'), 'utf8');
    assert.ok(html.includes(`property="og:image" content="https://battle-for-la-roma.pages.dev/assets/${card}"`));
    assert.ok(html.includes(`property="og:url" content="https://battle-for-la-roma.pages.dev${url}"`));
    assert.ok(readFileSync(join(out, 'assets', card)).length < 300 * 1024, 'WhatsApp drops heavy pictures');
    assert.ok(html.match(/<title>([^<]*)/)[1].length <= 60);
    assert.ok(html.match(/name="description" content="([^"]*)/)[1].length <= 160);
    const graph = JSON.parse(html.match(/ld\+json">(.*?)<\/script>/s)[1])['@graph'];
    assert.equal(graph.filter(node => node['@type'].includes('VideoGame')).length, 3);
    assert.equal(graph.find(node => node['@type'] === 'FAQPage').mainEntity.length, html.match(/<details>/g).length);
    assert.match(html, /google-site-verification/, 'Search Console drops the site without it');
    assert.match(readFileSync(join(out, path, '404.html'), 'utf8'), /noindex/);
  }
  assert.match(readFileSync(join(out, 'robots.txt'), 'utf8'), /Sitemap: https:\/\/battle-for-la-roma\.pages\.dev\/sitemap\.xml/);
  assert.match(readFileSync(join(out, 'sitemap.xml'), 'utf8'), /<loc>https:\/\/battle-for-la-roma\.pages\.dev\/en\/<\/loc>/);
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
