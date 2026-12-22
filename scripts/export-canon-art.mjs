// Builds the cast's art from the owner's concept boards (rights: docs/art/reference-inventory.md).
//
//   node scripts/export-canon-art.mjs --extract   re-cut the tracked sources from references/newArtWork (local only)
//   node scripts/export-canon-art.mjs             export cards, sprite strips, icons and home stages
//
// Sprite strips hold four 64x64 frames: idle, walk_a, walk_b, attack. Frames the boards do not draw are
// posed from the nearest one (a small lean), so every archetype moves; a colored outline marks the team.
import fs from 'node:fs';
import path from 'node:path';
import crypto from 'node:crypto';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const root = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');
const assets = path.join(root, 'game/assets');
const cuts = path.join(assets, 'source/canon');
const output = path.join(assets, 'render/canon');
const boards = path.join(root, 'references/newArtWork');
const sha = file => crypto.createHash('sha256').update(fs.readFileSync(file)).digest('hex');
const magick = args => execFileSync('magick', args.map(String));
const FRAMES = ['idle', 'walk_a', 'walk_b', 'attack'];
const TEAMS = { blue: '#4fa8e8', red: '#e8584a' };
const BACKDROP = 'rgb(5,15,21)';

// card: [board, crop]
const CARDS = {
  foraneo: ['civilians', '78x116+236+70'], godin: ['civilians', '76x116+518+70'], asambleista: ['civilians', '74x116+781+70'],
  taquero: ['civilians', '78x116+1039+70'], repartidor: ['civilians', '78x116+1298+70'], bicitaxista: ['civilians', '74x114+238+342'],
  barista: ['civilians', '78x114+494+342'], ciclista: ['civilians', '74x114+1281+342'], contadora: ['civilians', '72x112+707+608'],
  influencer: ['civilians', '78x112+1230+608'], mirrey: ['regional-factions', '75x98+94+827'], broker: ['civilians', '70x112+962+608'],
  casero: ['full-hud', '84x90+1200+710'], desarrollador: ['BUILDINGS', '94x126+928+328']
};
// sprite: height in pixels, then [board, crop] for each drawn frame (one frame is posed into four)
const SPRITES = {
  foraneo: [54, ['props', '46x74+1234+694']], bicitaxista: [50, ['props', '70x62+24+788']],
  ciclista: [50, ['civilians', '34x40+1370+342'], ['civilians', '34x40+1406+342'], ['civilians', '34x40+1445+342'], ['civilians', '34x40+1481+342']],
  repartidor: [52, ['effects', '64x62+236+266'], ['effects', '62x62+314+264']],
  godin: [52, ['civilians', '26x46+604+68'], ['civilians', '30x46+632+68'], ['civilians', '30x46+660+68'], ['civilians', '30x46+694+68']],
  asambleista: [52, ['civilians', '26x46+868+68'], ['civilians', '28x46+896+68'], ['civilians', '28x46+924+68'], ['civilians', '28x46+954+68']],
  barista: [58, ['props', '84x92+900+148']], taquero: [54, ['civilians', '46x74+427+886'], ['civilians', '46x74+476+886'], ['civilians', '48x74+608+884'], ['civilians', '68x76+532+882']],
  contadora: [54, ['props', '48x72+1466+692']], mirrey: [46, ['regional-factions', '78x56+322+733']],
  influencer: [54, ['props', '46x74+1394+692']], broker: [54, ['props', '44x78+1394+788']]
};
const WHEELS = new Set(['bicitaxista', 'barista', 'mirrey', 'repartidor', 'ciclista']); // vehicles rock, they don't lean
const steps = {
  // A sign makes the assembly readable from any distance.
  asambleista: ['-background', 'none', '-gravity', 'southwest', '-extent', '42x54', '-fill', '#6b4a2c', '-draw', 'rectangle 29,8 30,40',
    '-fill', '#f4ecd6', '-stroke', '#7c2230', '-strokewidth', '1', '-draw', 'rectangle 17,0 41,14', '-stroke', 'none', '-fill', '#b3283c',
    '-draw', 'rectangle 21,3 37,5', '-draw', 'rectangle 21,8 33,10', '-fill', 'none'],
  influencer: ['-background', 'none', '-gravity', 'southwest', '-extent', '60x78', '-stroke', '#cfd5da', '-strokewidth', '1', '-draw', 'line 38,28 52,10',
    '-stroke', '#ff7ab8', '-fill', '#20252c', '-draw', 'roundrectangle 47,0 57,14 2,2', '-stroke', 'none', '-fill', 'none']
};

const GLYPH = {
  foraneo: '<rect x="15" y="22" width="34" height="26" rx="4"/><path d="M25 22v-6h14v6" fill="none"/><path d="M15 33h34" fill="none"/>',
  godin: '<rect x="14" y="17" width="36" height="32" rx="3"/><path d="M14 27h36M26 27v22M38 27v22M14 38h36" fill="none"/>',
  activista: '<path d="M14 28l24-11v30L14 36z"/><path d="M20 38v11h7v-9M43 25q6 7 0 14" fill="none"/>',
  hipster: '<path d="M16 24h28v12q0 12-14 12T16 36z"/><path d="M44 28h5q4 6-5 10M24 12q4 4 0 8M34 12q4 4 0 8" fill="none"/>',
  mirrey: '<path d="M12 25h40v6q-2 11-10 11t-9-10h-2q-1 10-9 10t-10-11z"/>',
  regios: '<path d="M10 46l14-26 8 13 6-9 16 22z"/>',
  poblanos: '<circle cx="32" cy="32" r="6"/><path d="M32 12q7 8 0 14-7-6 0-14zM32 52q7-8 0-14-7 6 0 14zM12 32q8-7 14 0-6 7-14 0zM52 32q-8-7-14 0 6 7 14 0z"/>',
  oaxaquenos: '<path d="M32 10l10 11-10 11-10-11zM32 32l10 11-10 11-10-11z" fill="none" stroke-width="4"/><circle cx="32" cy="32" r="3"/>',
  veracruzanos: '<circle cx="32" cy="16" r="5" fill="none"/><path d="M32 21v30M22 28h20M14 38q4 13 18 13t18-13" fill="none"/>',
  hora_pico: '<path d="M12 40v-8l6-11h28l6 11v8z"/><circle cx="21" cy="42" r="5"/><circle cx="43" cy="42" r="5"/>',
  quincena: '<rect x="11" y="19" width="42" height="26" rx="3"/><circle cx="32" cy="32" r="7" fill="#1a222c"/>',
  se_fue_la_luz: '<path d="M36 9L17 35h12l-3 20 21-28H34z"/>',
  marcha: '<rect x="13" y="12" width="38" height="20" rx="2"/><path d="M32 32v22" fill="none"/>',
  lluvia: '<path d="M18 34a9 9 0 0 1 2-18 12 12 0 0 1 23 2 8 8 0 0 1 2 16z"/><path d="M22 41l-3 8M33 41l-3 8M44 41l-3 8" fill="none"/>',
  aguas_locas: '<path d="M15 20h34l-5 32H20z"/><path d="M15 20q17 10 34 0" fill="none"/><path d="M40 8l-6 14" fill="none"/>',
  subio_la_renta: '<path d="M12 33l20-18 20 18v19H12z"/><path d="M32 48V32m-6 6l6-7 6 7" stroke="#1a222c" fill="none"/>',
  tianguis: '<path d="M10 27l5-13h34l5 13q-5 7-11 0-5 7-11 0-5 7-11 0-6 7-11 0z"/><path d="M15 33v19h34V33" fill="none"/>',
  obra_eterna: '<path d="M26 12h12l9 36H17z"/><path d="M11 50h42" fill="none"/><path d="M23 27h18M20 38h24" stroke="#1a222c" fill="none"/>',
  simulacro: '<path d="M8 33h9l5-15 8 31 8-25 5 9h13" fill="none" stroke-width="4"/>',
  contingencia: '<path d="M11 24h29a6 6 0 1 0-6-6M11 33h37a6 6 0 1 1-6 7M11 42h20a5 5 0 1 1-5 6" fill="none" stroke-width="4"/>',
  partido: '<circle cx="32" cy="32" r="20"/><path d="M32 23l9 6-3 11H26l-3-11z" fill="#1a222c"/>',
  se_fue_el_agua: '<path d="M32 10q16 21 16 29a16 16 0 0 1-32 0q0-8 16-29z"/><path d="M15 15l34 35" stroke="#e8584a" stroke-width="5"/>',
  puente: '<path d="M8 44h48M14 44q18-34 36 0M23 44V32M32 44V27M41 44V32" fill="none" stroke-width="4"/>'
};
const CARD_GLYPH = {
  fotocopias: '<path d="M20 12h20l8 8v28H20z"/><path d="M14 20v34h26" fill="none"/><path d="M26 26h15M26 33h15M26 40h10" stroke="#1a222c" fill="none"/>',
  vales: '<path d="M10 20h44v8q-5 4 0 8v8H10v-8q5-4 0-8z"/><path d="M38 22v20" stroke="#1a222c" stroke-dasharray="3 5" fill="none"/><circle cx="24" cy="32" r="5" fill="#1a222c"/>',
  horas_extra: '<circle cx="32" cy="32" r="19"/><path d="M32 20v13l9 6" stroke="#1a222c" stroke-width="4" fill="none"/>',
  renta_congelada: '<path d="M32 11v42M14 21l36 22M50 21L14 43M26 14l6 6 6-6M26 50l6-6 6 6" fill="none"/>',
  caseta: '<path d="M12 48V24l10-8 10 8v24z"/><path d="M32 38h22M46 32v12" fill="none" stroke-width="5"/><path d="M17 28h10v8H17z" fill="#1a222c"/>'
};
const CLASS_TINT = { foraneo: '#e8b45a', godin: '#7fb2e5', activista: '#e8786a', hipster: '#8fcf9b', mirrey: '#c9a2ec', regios: '#5b9be0', poblanos: '#e0655f', oaxaquenos: '#b07ae0', veracruzanos: '#4fc0c8' };

// home stages: sky gradient, then board cuts placed as [board, crop, width, x, y]
const B = (crop, w, x, y) => ['BUILDINGS', crop, w, x, y];
const STAGES = {
  stage_1: ['#31445f-#d98a5b', B('106x124+706+344', 250, 115, 22), B('92x62+1330+850', 120, 14, 40), B('60x58+1060+852', 74, 384, 52), B('94x100+1044+680', 110, 360, 190)],
  stage_2: ['#5c8fc4-#f1d9a4', B('106x124+404+344', 232, 12, 34), B('120x112+138+528', 250, 222, 64)],
  stage_3: ['#7f98ad-#dfe3df', B('112x126+1300+470', 250, 14, 18), B('112x128+1180+470', 222, 252, 44)],
  stage_4: ['#1c1c42-#c2557a', B('110x124+812+344', 236, 4, 34), B('116x118+1410+472', 258, 220, 40)]
};

fs.mkdirSync(cuts, { recursive: true });
fs.mkdirSync(output, { recursive: true });
const isolate = (board, crop, file, fuzz = 9) => magick([path.join(boards, `${board}.jpg`), '-crop', crop, '+repage', '-alpha', 'set', '-bordercolor', BACKDROP,
  '-border', 2, '-fuzz', `${fuzz}%`, '-fill', 'none', '-draw', 'alpha 0,0 floodfill', '-shave', '2x2',
  '(', '+clone', '-alpha', 'extract', '-threshold', '50%', '-define', 'connected-components:area-threshold=40',
  '-define', 'connected-components:mean-color=true', '-connected-components', 8, ')', '-compose', 'CopyOpacity', '-composite', '-trim', '+repage', '-strip', `PNG32:${file}`]);
if (process.argv.includes('--extract')) {
  for (const [id, [board, crop]] of Object.entries(CARDS)) magick([path.join(boards, `${board}.jpg`), '-crop', crop, '+repage', '-strip', `PNG32:${path.join(cuts, `card_${id}.png`)}`]);
  for (const [id, [, ...frames]] of Object.entries(SPRITES)) frames.forEach(([board, crop], i) => isolate(board, crop, path.join(cuts, `unit_${id}_${i}.png`), 4.5));
  for (const [id, [, ...parts]] of Object.entries(STAGES)) parts.forEach(([board, crop], i) => isolate(board, crop, path.join(cuts, `${id}_${i}.png`)));
}

const records = [];
const record = (id, category, file, canvas, pivot, sources, extra = {}) => records.push({ id, category, path: `res://assets/render/canon/${path.basename(file)}`,
  canvas, pivot, rights: 'owner-confirmed-commercial-2026-10-16', runtime_use: 'match', sources: Object.fromEntries(sources.map(s => [`res://assets/source/canon/${path.basename(s)}`, sha(s)])),
  export_sha256: sha(file), export_recipe: `scripts/export-canon-art.mjs:${id}`, ...extra });

for (const id of Object.keys(CARDS)) {
  const source = path.join(cuts, `card_${id}.png`), file = path.join(output, `card_${id}.png`);
  const tint = id === 'desarrollador' ? ['-background', '#5a1626', '-alpha', 'remove', '-fill', '#b3283c', '-colorize', '22'] : id === 'casero' ? ['-modulate', '92,70,100'] : [];
  magick([source, ...tint, '-filter', 'Lanczos', '-resize', '156x208^', '-gravity', 'north', '-extent', '156x208', '-strip', `PNG32:${file}`]);
  record(`card_${id}`, 'card', file, [156, 208], [78, 104], [source]);
}

const POSE = { idle: [0, 0, 0], walk_a: [-5, 0, -2], walk_b: [5, 1, 0], attack: [13, 4, 0] }; // lean degrees, forward, up
for (const [id, [height, ...drawn]] of Object.entries(SPRITES)) {
  const sources = drawn.map((_, i) => path.join(cuts, `unit_${id}_${i}.png`));
  for (const [team, color] of Object.entries(TEAMS)) {
    const strip = [];
    FRAMES.forEach((frame, i) => {
      const own = i < sources.length;
      const pose = own && i > 0 ? [0, 0, 0] : POSE[frame];
      const [lean, dx, dy] = WHEELS.has(id) ? [Math.sign(pose[0]) * 2, 0, pose[2]] : pose;
      strip.push('(', sources[own ? i : 0], ...(steps[id] ?? []), '-trim', '+repage', '-background', 'none', '-filter', 'Lanczos', '-resize', `60x${height}`,
        ...(lean ? ['-distort', 'SRT', `${lean}`] : []), '-trim', '+repage', '-gravity', 'south', '-extent', '64x62',
        '-gravity', 'northwest', '-roll', `+${dx}+${dy < 0 ? 62 + dy : dy}`, '-extent', '64x64',
        // team outline under the sprite
        '(', '+clone', '-alpha', 'extract', '-morphology', 'Dilate', 'Disk:1.2', '-background', color, '-alpha', 'shape', ')', '+swap', '-compose', 'over', '-composite', ')');
    });
    const file = path.join(output, `unit_canon_${id}_${team}.png`);
    magick([...strip, '+append', '-strip', `PNG32:${file}`]);
    record(`unit_canon_${id}_${team}`, 'unit', file, [64, 64], [32, 61], sources, { frames: FRAMES, footprint: [1, 1], faces: id === 'mirrey' ? 'left' : 'right' });
  }
}

const icon = (id, glyph, tint) => {
  const svg = path.join(cuts, `${id}.svg`), file = path.join(output, `${id}.png`);
  fs.writeFileSync(svg, `<svg xmlns="http://www.w3.org/2000/svg" width="64" height="64" viewBox="0 0 64 64"><circle cx="32" cy="32" r="30" fill="#1a222c" stroke="${tint}" stroke-width="3"/><g fill="${tint}" stroke="${tint}" stroke-width="3" stroke-linejoin="round" stroke-linecap="round">${glyph}</g></svg>\n`);
  execFileSync('rsvg-convert', ['-w', '64', '-h', '64', svg, '-o', file]);
  magick([file, '-strip', `PNG32:${file}`]);
  record(id, 'icon', file, [64, 64], [32, 32], [svg]);
};
const canon = JSON.parse(fs.readFileSync(path.join(root, 'game/content/canon.v1.json'), 'utf8'));
for (const t of canon.traits) icon(t.art.icon, GLYPH[t.id], CLASS_TINT[t.id]);
for (const e of canon.events) icon(e.art.icon, GLYPH[e.id], '#f1cf88');
for (const c of canon.cards) icon(c.art.icon, c.id === 'aguas_locas' ? GLYPH.aguas_locas : CARD_GLYPH[c.id], '#4fa8e8');

// The Metro entrance for the pixel style: stairs down, orange rails and the sign.
{
  const svg = path.join(cuts, 'prop_metro.svg'), file = path.join(output, 'prop_metro.png');
  fs.writeFileSync(svg, `<svg xmlns="http://www.w3.org/2000/svg" width="56" height="56" viewBox="0 0 56 56" shape-rendering="crispEdges"><path d="M28 29L52 41 28 53 4 41z" fill="#8f8a86"/><path d="M28 33L44 41 28 49 12 41z" fill="#15131c"/><path d="M28 33l4 2-16 8-4-2z" fill="#6d6872"/><path d="M34 36l4 2-16 8-4-2z" fill="#3b3745"/><path d="M4 33h3v9H4zM26 21h3v10h-3zM4 33l24-12v4L4 37z" fill="#e8672a"/><path d="M28 21l22 11v4L28 25z" fill="#b84a18"/><path d="M41 12h3v32h-3z" fill="#4a4d55"/><path d="M32 2h21v18H32z" fill="#e8672a"/><path d="M34 4h17v14H34z" fill="#fff6e8"/><path d="M36 16V6h3l3.500 5L46 6h3v10h-3v-5l-3.500 4.500L39 11v5z" fill="#e8672a"/></svg>\n`);
  execFileSync('rsvg-convert', ['-w', '56', '-h', '56', svg, '-o', file]);
  magick([file, '-strip', `PNG32:${file}`]);
  record('prop_metro', 'prop', file, [56, 56], [28, 45], [svg], { footprint: [1, 1] });
}

for (const [id, [sky, ...parts]] of Object.entries(STAGES)) {
  const sources = parts.map((_, i) => path.join(cuts, `${id}_${i}.png`)), file = path.join(output, `${id}.png`);
  magick(['-size', '480x320', `gradient:${sky}`, '-fill', '#2a3038', '-draw', 'rectangle 0,286 480,320',
    ...parts.flatMap(([, , w, x, y], i) => ['(', sources[i], '-filter', 'point', '-resize', `${w}x`, ')', '-gravity', 'northwest', '-geometry', `+${x}+${y}`, '-composite']),
    '-strip', `PNG32:${file}`]);
  record(id, 'stage', file, [480, 320], [240, 160], sources);
}

fs.writeFileSync(path.join(assets, 'canon-pack.json'), JSON.stringify({ schema_version: 1, pack: 'la-roma-canon-art-v1', tile_ground_size: [48, 24], assets: records }, null, 2) + '\n');
console.log(`Exported ${records.length} canon textures`);
