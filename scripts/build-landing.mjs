#!/usr/bin/env node
// Builds the bilingual landing page from one template and one JSON copy file per locale.
// Usage: node scripts/build-landing.mjs [--out dist/landing] [--check]
//   --check validates the locales and template without writing output.
import { readFileSync, writeFileSync, mkdirSync, rmSync, cpSync, readdirSync, chmodSync, utimesSync } from 'node:fs';
import { join, dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { execFileSync } from 'node:child_process';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const landing = join(root, 'landing');
const args = process.argv.slice(2);
const checkOnly = args.includes('--check');
const outIndex = args.indexOf('--out');
const outDir = resolve(root, outIndex >= 0 ? args[outIndex + 1] : 'dist/landing');

const template = readFileSync(join(landing, 'src', 'index.html'), 'utf8');
// Frames of each character's drawings, cut from the game's own sheets: [x, y, width, height, foot x, foot y, milliseconds].
const actors = readFileSync(join(landing, 'src', 'actors.json'), 'utf8').trim();
const notFound = readFileSync(join(landing, 'src', '404.html'), 'utf8');
const pressPage = readFileSync(join(landing, 'src', 'press.html'), 'utf8');
const origin = 'https://battleforlaroma.com';
// Each game lives at /play/<game>/ in both languages; /en/play/<game>/ is only its link in English.
const gamePath = (game) => `/play/${game}/`;
const englishLinks = {
  rts: { NAME: 'Battle for La Roma', TITLE: 'Battle for La Roma: from rooftop room to rooftop bar, reservations only',
    DESCRIPTION: 'Build your base, raise your crew and take La Roma. Free on your phone or in your browser, nothing to install.',
    CARD: 'azotea', ALT: 'Two crews face off at the Cibeles roundabout in pixel art, with the Battle for La Roma logo' },
  pocket: { NAME: 'Battle for La Roma Pocket', TITLE: 'Battle for La Roma Pocket: five short one-thumb games',
    DESCRIPTION: 'The fight for the neighborhood, before your bus shows up. Free on your phone or in your browser, nothing to install.',
    CARD: 'pocket-cards', ALT: 'Three character cards with the taco cook in front, and the Battle for La Roma logo' },
  meteoro: { NAME: 'Meteoro', TITLE: 'Meteoro: toy-car races in La Roma',
    DESCRIPTION: 'Toy cars on the neighborhood’s tables and three rivals. Race your friends online, free, nothing to install.',
    ALT: 'Four toy cars crossing a wooden bridge on a checkered tablecloth, with the Battle for La Roma logo' },
};
const locales = readdirSync(join(landing, 'i18n'))
  .filter((f) => f.endsWith('.json'))
  .map((f) => ({ file: f, data: JSON.parse(readFileSync(join(landing, 'i18n', f), 'utf8')) }));

// One link per mission and language: its picture and its words for the chat, then straight into that mission.
// The same addresses are in game/mission_links.gd, for the share button.
const missionPages = locales.flatMap(({ data }) => ['ajolote', 'emos'].map((key) => ({ ...data.missions[key], key,
  lang: data.meta.lang, short: data.meta.lang.slice(0, 2), locale: data.meta.lang.startsWith('es') ? 'es_MX' : 'en_US' })));

const errors = [];
const warnings = [];

// Flatten nested copy into "a.b.0.c" paths so locales can be compared key by key.
function flatten(value, prefix = '', out = {}) {
  if (Array.isArray(value)) value.forEach((v, i) => flatten(v, prefix ? `${prefix}.${i}` : String(i), out));
  else if (value && typeof value === 'object') for (const [k, v] of Object.entries(value)) flatten(v, prefix ? `${prefix}.${k}` : k, out);
  else out[prefix] = value;
  return out;
}

function lookup(data, path) {
  return path.split('.').reduce((v, k) => (v == null ? undefined : v[k]), data);
}

// The text a reader sees, without inline markup such as <strong>. A <br> becomes a space.
function visibleText(text) {
  let out = '';
  let tag = null;
  for (const ch of text) {
    if (ch === '<') tag = '';
    else if (tag === null) out += ch;
    else if (ch === '>') { if (tag.startsWith('br')) out += ' '; tag = null; }
    else tag += ch;
  }
  return out;
}

const visibleLength = (text) => [...visibleText(text)].length;

// 1. Every locale must carry exactly the same keys (arrays must have the same length).
const flat = locales.map((l) => ({ ...l, flat: flatten(l.data) }));
const [base, ...others] = flat;
for (const other of others) {
  for (const key of Object.keys(base.flat)) if (!(key in other.flat)) errors.push(`${other.file} is missing "${key}"`);
  for (const key of Object.keys(other.flat)) if (!(key in base.flat)) errors.push(`${base.file} is missing "${key}"`);
  // 2. Flag strings that grew a lot between languages; long copy breaks card layouts.
  for (const [key, a] of Object.entries(base.flat)) {
    const b = other.flat[key];
    if (typeof a !== 'string' || typeof b !== 'string') continue;
    const la = visibleLength(a);
    const lb = visibleLength(b);
    if (Math.min(la, lb) >= 24 && Math.max(la, lb) / Math.min(la, lb) > 1.4) {
      warnings.push(`length differs >40% at "${key}" (${base.file} ${la}, ${other.file} ${lb})`);
    }
  }
}

// 3. Attribute values (meta tags, alt text, aria labels) must be plain text.
for (const l of flat) {
  for (const [key, v] of Object.entries(l.flat)) {
    if (typeof v === 'string' && /(^|\.)(meta|alt|aria)(\.|$)/.test(key) && /[<>"]/.test(v)) {
      errors.push(`${l.file} "${key}" is used in an attribute and must not contain < > or "`);
    }
  }
}

// Minimal template language: {{path}}, {{json:path}}, and {{#each path}}…{{@field}}…{{/each}}.
function render(tpl, data, used) {
  tpl = tpl.replace(/\{\{#each ([\w.]+)\}\}([\s\S]*?)\{\{\/each\}\}/g, (_, path, body) => {
    const list = lookup(data, path);
    if (!Array.isArray(list)) { errors.push(`template: "${path}" is not a list`); return ''; }
    return list.map((item, i) => body
      .replace(/\{\{@index\}\}/g, String(i))
      .replace(/\{\{@\}\}/g, () => { used.add(`${path}.${i}`); return String(item); })
      .replace(/\{\{@([\w.]+)\}\}/g, (m, field) => {
        used.add(`${path}.${i}.${field}`);
        const v = lookup(item, field);
        if (v === undefined) { errors.push(`template: "${path}.${i}.${field}" is undefined`); return ''; }
        return String(v);
      })).join('');
  });
  tpl = tpl.replace(/\{\{json:([\w.]+)\}\}/g, (_, path) => {
    const v = lookup(data, path);
    for (const k of Object.keys(flatten(v, path))) used.add(k);
    return JSON.stringify(v).replace(/</g, '\\u003c');
  });
  return tpl.replace(/\{\{([\w.]+)\}\}/g, (_, path) => {
    const v = lookup(data, path);
    if (v === undefined || typeof v === 'object') { errors.push(`template: "${path}" is not a string`); return ''; }
    used.add(path);
    return String(v);
  });
}

const plain = (html) => visibleText(html).replace(/\s+/g, ' ').trim();

// What search engines and assistants read: only facts that are also written on the page.
function structuredData(d) {
  const free = { '@type': 'Offer', price: '0', priceCurrency: 'USD', availability: 'https://schema.org/InStock' };
  const maker = { '@id': `${origin}/#maker` };
  const game = (id, extra) => ({ '@type': ['VideoGame', 'WebApplication'], '@id': `${origin}/#${id}`, applicationCategory: 'GameApplication',
    inLanguage: ['es-MX', 'en'], isAccessibleForFree: true, publisher: maker, ...extra, offers: { ...free, url: extra.url } });
  return { '@context': 'https://schema.org', '@graph': [
    { '@type': 'Organization', '@id': maker['@id'], name: 'Battle for La Roma', url: `${origin}/`, logo: `${origin}/pwa-512.png`, sameAs: [d.links.itch] },
    { '@type': 'WebSite', '@id': `${origin}/#site`, name: 'Battle for La Roma', url: `${origin}/`, inLanguage: ['es-MX', 'en'], publisher: maker },
    { '@type': 'WebPage', '@id': `${d.meta.url}#page`, url: d.meta.url, name: d.meta.title, description: d.meta.description, inLanguage: d.meta.lang,
      isPartOf: { '@id': `${origin}/#site` }, mainEntity: { '@id': `${origin}/#rts` }, primaryImageOfPage: `${origin}/assets/${d.meta.card}` },
    game('rts', { name: 'Battle for La Roma', url: origin + gamePath('rts'), description: d.meta.description, image: `${origin}/assets/${d.meta.card}`,
      screenshot: `${origin}/assets/calle/rts.webp`, genre: ['Real-time strategy', 'Strategy'], gamePlatform: ['Android', 'iOS', 'Web browser', 'macOS'],
      operatingSystem: 'Android, iOS, Windows, macOS', playMode: ['SinglePlayer', 'MultiPlayer', 'CoOp'], numberOfPlayers: { '@type': 'QuantitativeValue', minValue: 1, maxValue: 4 },
      gameLocation: { '@type': 'Place', name: 'Roma Norte, Ciudad de México' }, downloadUrl: d.links.android, sameAs: [d.links.itch] }),
    game('pocket', { name: 'Battle for La Roma Pocket', url: origin + gamePath('pocket'), description: `${d.games.pocketBody} ${d.games.pocketJoke}`,
      image: `${origin}/assets/share-pocket-cards-${d.meta.lang.slice(0, 2)}.jpg`, genre: 'Casual', gamePlatform: ['Android', 'iOS', 'Web browser'], operatingSystem: 'Android, iOS, Windows, macOS' }),
    game('meteoro', { name: 'Meteoro', url: origin + gamePath('meteoro'), description: d.games.meteoroBody, image: `${origin}/assets/share-meteoro-${d.meta.lang.slice(0, 2)}.jpg`,
      genre: 'Racing', gamePlatform: ['Android', 'iOS', 'Web browser'], operatingSystem: 'Android, iOS, Windows, macOS', playMode: ['SinglePlayer', 'MultiPlayer'] }),
    { '@type': 'FAQPage', '@id': `${d.meta.url}#faq`, inLanguage: d.meta.lang, isPartOf: { '@id': `${d.meta.url}#page` },
      mainEntity: d.faq.items.map(({ q, a }) => ({ '@type': 'Question', name: plain(q), acceptedAnswer: { '@type': 'Answer', text: plain(a) } })) },
  ] };
}

function sitemap() {
  const alternates = locales.map((l) => `<xhtml:link rel="alternate" hreflang="${l.data.meta.lang}" href="${l.data.meta.url}"/>`).join('');
  const pressAlternates = locales.map((l) => `<xhtml:link rel="alternate" hreflang="${l.data.meta.lang}" href="${l.data.press.url}"/>`).join('');
  const urls = [...locales.map((l) => `<url><loc>${l.data.meta.url}</loc>${alternates}</url>`),
    ...locales.map((l) => `<url><loc>${l.data.press.url}</loc>${pressAlternates}</url>`),
    ...missionPages.map((page) => `<url><loc>${origin}/${page.path}</loc></url>`),
    ...Object.keys(englishLinks).map(gamePath).map((path) => `<url><loc>${origin}${path}</loc></url>`)];
  return `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9" xmlns:xhtml="http://www.w3.org/1999/xhtml">\n${urls.join('\n')}\n</urlset>\n`;
}

// A plain-text summary for AI assistants (llmstxt.org), written from the English copy so the facts can't drift.
function llms(d) {
  const list = (items) => items.map(([name, body]) => `- ${plain(name)}: ${plain(body)}`).join('\n');
  return `# Battle for La Roma

> ${d.meta.description}

## Play

- [Battle for La Roma](${origin}${gamePath('rts')}): ${d.games.rtsBody}
- [Battle for La Roma Pocket](${origin}${gamePath('pocket')}): ${d.games.pocketBody}
- [Meteoro](${origin}${gamePath('meteoro')}): ${d.games.meteoroBody}
- [Android and macOS downloads](${d.links.itch}): free, on itch.io

## Pages

- [English](${origin}/en/)
- [Español](${origin}/)
- [Press: facts, images and contact](${d.press.url})

## Modes

${list(d.modes.list.map((m) => [`${m.tag} (${m.title})`, m.body]))}

## Factions

${list(d.factions.list.map((f) => [f.name, f.detail]))}

## Maps

${list(d.city.playable.map((m) => [m.name, m.body]))}

## Questions

${d.faq.items.map(({ q, a }) => `### ${plain(q)}\n\n${plain(a)}`).join('\n\n')}
`;
}

const pages = flat.map((l) => {
  const used = new Set();
  const html = render(template, l.data, used)
    .replace('{{actor-frames}}', () => actors)
    .replace('{{structured-data}}', () => JSON.stringify(structuredData(l.data)).replace(/</g, '\\u003c'));
  const missing = render(notFound, l.data, used);
  const press = render(pressPage, l.data, used);
  if (html.includes('{{') || press.includes('{{')) errors.push(`${l.file}: unrendered template tag remains`);
  for (const key of Object.keys(l.flat)) {
    if (key !== "meta.path" && key !== "press.path" && !key.startsWith('shareCard.') && !used.has(key) && ![...used].some((u) => key.startsWith(`${u}.`))) warnings.push(`${l.file}: unused key "${key}"`);
  }
  return { path: l.data.meta.path, html, missing, press, pressPath: l.data.press.path };
});

for (const w of [...new Set(warnings)]) console.warn(`warn  ${w}`);
if (errors.length) {
  for (const e of [...new Set(errors)]) console.error(`error ${e}`);
  process.exit(1);
}
if (checkOnly) { console.log(`ok    ${flat.length} locales, ${Object.keys(base.flat).length} keys each`); process.exit(0); }

rmSync(outDir, { recursive: true, force: true });
for (const page of pages) {
  const dir = join(outDir, page.path);
  mkdirSync(dir, { recursive: true });
  writeFileSync(join(dir, 'index.html'), page.html);
  writeFileSync(join(dir, '404.html'), page.missing);
  mkdirSync(join(outDir, page.pressPath), { recursive: true });
  writeFileSync(join(outDir, page.pressPath, 'index.html'), page.press);
}
cpSync(join(landing, 'assets'), join(outDir, 'assets'), { recursive: true });
// Everything a newsroom may want, in one download. One fixed date and mode, so the same files always give the same ZIP.
const pressDir = join(outDir, 'assets/prensa');
const pressFiles = readdirSync(pressDir).filter((f) => !f.startsWith('.')).sort().map((f) => join(pressDir, f));
for (const file of pressFiles) { chmodSync(file, 0o644); utimesSync(file, 1767225600, 1767225600); }
execFileSync('zip', ['-qjX0', join(pressDir, 'battle-for-la-roma-prensa.zip'), ...pressFiles], { env: { ...process.env, TZ: 'UTC' } });
cpSync(join(landing, 'static'), outDir, { recursive: true });
const door = readFileSync(join(landing, 'src', 'play-en.html'), 'utf8');
for (const [game, words] of Object.entries(englishLinks)) {
  const dir = join(outDir, 'en', gamePath(game));
  mkdirSync(dir, { recursive: true });
  writeFileSync(join(dir, 'index.html'), door.replace(/%([A-Z]+)%/g, (_, key) => key === 'GAME' ? game : words[key] ?? (key === 'CARD' ? game : undefined)));
}
const missionDoor = readFileSync(join(landing, 'src', 'mission.html'), 'utf8');
for (const page of missionPages) {
  mkdirSync(join(outDir, page.path), { recursive: true });
  writeFileSync(join(outDir, page.path, 'index.html'), missionDoor.replace(/%([A-Z]+)%/g, (_, key) => page[key.toLowerCase()]));
}
writeFileSync(join(outDir, 'sitemap.xml'), sitemap());
writeFileSync(join(outDir, 'llms.txt'), llms(locales.find((l) => l.data.meta.lang === 'en').data));
console.log(`built ${pages.map((p) => "/" + (p.path ? p.path + "/" : "")).join(", ")} → ${outDir}`);
