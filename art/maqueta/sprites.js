// Battle for La Roma · Maqueta sprite sheet for the RTS.
// Every sprite the match draws, described as a call into engine.js, rendered at 2x and trimmed.
// Ground geometry matches the game: a tile is 48x24 px at 1x, so the engine (40x20 per tile) draws at 1.2.
"use strict";
const SCALE = 2;
const TILE_S = 1.2;          // engine px -> game px for world pieces
const UNIT_S = 2.3;          // units are exaggerated (Clash-style); the game draws them at 0.75
const TEAMS = { blue: '#3d7bff', red: '#ff4f45' };
const KIND_ARCH = { worker: 'foraneo', melee: 'asambleista', ranged: 'godin', armored: 'mirrey', siege: 'broker', bicitaxi: 'bicitaxista', support: 'barista' };
const ST = STYLES.maqueta;
const QUIET = { grass: '#7fb866', plaza: '#e8d3a4', street: '#596079', sidewalk: '#cfc3ae' };

/* ---------- small helpers on top of the engine ---------- */
function jacaranda(R, x, y, s) { s = s || 1; R.shadow(x, y, 0.55 * s, 0.22); R.box(x - 0.07, y - 0.07, 0, 0.14, 0.14, 0.7 * s, 'trunk'); R.box(x - 0.42 * s, y - 0.38 * s, 0.62 * s, 0.8 * s, 0.76 * s, 0.42 * s, 'jacaranda'); R.box(x - 0.26 * s, y - 0.24 * s, 1.0 * s, 0.52 * s, 0.5 * s, 0.3 * s, 'jacaranda'); R.box(x + 0.06 * s, y + 0.08 * s, 0.8 * s, 0.36 * s, 0.34 * s, 0.26 * s, mix(R.col('jacaranda'), '#ffffff', 0.25)); }
function wins(R, b, o) {
  o = o || {};
  const floors = Math.max(1, Math.round(b.h / (o.fh || 0.72))), cy = Math.max(1, Math.round(b.w / 0.5)), cx = Math.max(1, Math.round(b.d / 0.5));
  for (let f = (o.skipGround ? 1 : 0); f < floors; f++) {
    for (let i = 0; i < cy; i++) {
      const broken = o.broken && ((i * 13 + f * 7) % o.broken === 0);
      R.face(b, 'y', (i + 0.22) / cy, (f + 0.3) / floors, (i + 0.74) / cy, (f + 0.8) / floors, broken ? '#141020' : (o.lit && (i + f) % 3 === 0 ? 'lit' : o.win || 'window'));
      if (broken) R.face(b, 'y', (i + 0.22) / cy, (f + 0.56) / floors, (i + 0.42) / cy, (f + 0.8) / floors, '#bfe6ff');
    }
    for (let j = 0; j < cx; j++) {
      const broken = o.broken && ((j * 11 + f * 5 + 3) % o.broken === 0);
      R.face(b, 'x', (j + 0.22) / cx, (f + 0.3) / floors, (j + 0.74) / cx, (f + 0.8) / floors, broken ? '#141020' : (o.lit && (j + f) % 4 === 1 ? 'lit' : o.win || 'window'));
    }
  }
}
function tinaco(R, x, y, z) { R.box(x, y, z, 0.3, 0.3, 0.32, 'tinaco'); R.box(x + 0.05, y + 0.05, z + 0.32, 0.2, 0.2, 0.05, 'tinaco'); }
function crackLine(R, b, f, u, len, seed) {
  const r = rng(seed); let uu = u, vv = 0.98; const c = R.ctx; c.strokeStyle = 'rgba(29,21,48,.85)'; c.lineWidth = 0.9; c.beginPath();
  for (let i = 0; i < 6; i++) { const p = f === 'y' ? R.P(b.x + uu * b.w, b.y + b.d, b.z + vv * b.h) : R.P(b.x + b.w, b.y + uu * b.d, b.z + vv * b.h); i ? c.lineTo(p[0], p[1]) : c.moveTo(p[0], p[1]); uu += (r() - 0.5) * 0.14; vv -= len / 6; }
  c.stroke();
}
function damage(R, b, state, seed) {
  if (state >= 1) { crackLine(R, b, 'y', 0.3, 0.55, seed + 3); crackLine(R, b, 'x', 0.62, 0.45, seed + 7); }
  if (state >= 2) {
    crackLine(R, b, 'y', 0.78, 0.8, seed + 9); crackLine(R, b, 'x', 0.2, 0.7, seed + 12);
    R.face(b, 'y', 0.06, 0.35, 0.56, 0.95, 'lona'); R.face(b, 'y', 0.06, 0.62, 0.56, 0.66, '#1f56c8');
    for (let i = 0; i <= 4; i++) R.box(b.x + i * b.w / 4 - 0.02, b.y + b.d + 0.1, 0, 0.03, 0.03, b.h + 0.12, 'rim');
    for (let k = 1; k <= Math.floor(b.h / 0.6); k++) R.box(b.x - 0.02, b.y + b.d + 0.06, k * 0.6, b.w + 0.04, 0.1, 0.03, 'wood');
    for (let i = 0; i <= 3; i++) R.box(b.x + b.w + 0.1, b.y + i * b.d / 3 - 0.02, 0, 0.03, 0.03, b.h + 0.12, 'rim');
  }
}

/* ---------- the five RTS buildings (2x2 lots) ---------- */
const BUILDINGS = {
  roma_command_post(R, s) { // Casa de la colonia: cantera, balconies, tinacos
    const b = R.box(0.25, 0.25, 0, 1.5, 1.5, 2.2, 'cantera'); wins(R, b, { broken: s ? (s === 2 ? 3 : 5) : 0 });
    R.face(b, 'y', 0.38, 0, 0.62, 0.3, 'brown'); R.face(b, 'y', 0.4, 0.3, 0.6, 0.34, 'stone');
    for (let f = 1; f < 3; f++) { R.box(0.4, 1.75, f * 0.73, 0.4, 0.1, 0.04, 'white'); R.box(1.1, 1.75, f * 0.73, 0.4, 0.1, 0.04, 'white'); R.box(1.75, 0.45, f * 0.73, 0.1, 0.4, 0.04, 'white'); R.box(1.75, 1.1, f * 0.73, 0.1, 0.4, 0.04, 'white'); }
    damage(R, b, s, 1);
    R.box(0.18, 0.18, 2.2, 1.64, 1.64, 0.12, 'stone');
    if (s < 2) { tinaco(R, 0.35, 0.35, 2.32); tinaco(R, 0.75, 0.3, 2.32); R.box(1.0, 0.9, 2.32, 0.6, 0.6, 0.4, 'white'); R.box(1.05, 1.5, 2.32, 0.05, 0.05, 0.25, 'plant'); }
    return b;
  },
  barracks(R, s) { // Centro de reclutamiento: a coworking with a neon sign
    const b = R.box(0.25, 0.25, 0, 1.5, 1.5, 1.8, '#ece6da'); wins(R, b, { win: '#3d6b8a', lit: true, broken: s ? (s === 2 ? 3 : 5) : 0 });
    const sh = R.box(0.55, 1.75, 0, 0.9, 0.02, 0.5, 'metal'); for (let i = 1; i < 5; i++) R.face(sh, 'y', 0, i * 0.2, 1, i * 0.2 + 0.04, '#6b7385');
    const sg = R.box(0.35, 1.76, 0.95, 1.3, 0.04, 0.28, 'dark'); R.face(sg, 'y', 0.06, 0.2, 0.94, 0.8, 'neon');
    damage(R, b, s, 2);
    R.box(0.2, 0.2, 1.8, 1.6, 1.6, 0.08, 'dark');
    if (s < 2) { R.box(0.4, 0.4, 1.88, 0.45, 0.35, 0.25, 'metal'); R.box(1.0, 0.45, 1.88, 0.5, 0.4, 0.3, 'glass'); }
    return b;
  },
  depot(R, s) { // Bodega: low, wide, corrugated roof, roll-up doors, boxes outside
    const b = R.box(0.2, 0.3, 0, 1.6, 1.3, 1.05, 'ochre');
    for (let d = 0; d < 2; d++) { const u0 = 0.1 + d * 0.46; R.face(b, 'y', u0, 0, u0 + 0.36, 0.72, 'metal'); for (let i = 1; i < 6; i++) R.face(b, 'y', u0, i * 0.12, u0 + 0.36, i * 0.12 + 0.025, '#6b7385'); }
    R.face(b, 'x', 0.3, 0.55, 0.7, 0.8, 'window');
    damage(R, b, s, 3);
    const roof = R.box(0.15, 0.25, 1.05, 1.7, 1.4, 0.1, '#9aa3b5'); for (let i = 1; i < 8; i++) R.face(roof, 'top', i / 8 - 0.02, 0, i / 8 + 0.02, 1, '#7d8594');
    if (s < 2) { [[1.55, 1.68, 0], [1.72, 1.6, 0], [1.6, 1.65, 0.2]].forEach(p => { const bx = R.box(p[0], p[1], p[2], 0.2, 0.2, 0.2, 'wood'); R.face(bx, 'top', 0.4, 0, 0.6, 1, '#c99a5b'); }); }
    return b;
  },
  housing(R, s) { // Vecindad: laundry, tinacos, plants
    const b = R.box(0.25, 0.25, 0, 1.5, 1.5, 1.55, 'ochre'); wins(R, b, { broken: s ? (s === 2 ? 3 : 5) : 0 });
    R.face(b, 'y', 0.42, 0, 0.58, 0.38, 'brown');
    R.box(0.35, 1.75, 0.55, 1.1, 0.12, 0.04, 'white'); [0, 1, 2].forEach(i => R.box(0.45 + i * 0.35, 1.78, 0.59, 0.12, 0.08, 0.14, 'plant'));
    damage(R, b, s, 4);
    R.box(0.2, 0.2, 1.55, 1.6, 1.6, 0.08, 'stone');
    if (s < 2) { tinaco(R, 0.35, 0.35, 1.63); tinaco(R, 0.75, 0.3, 1.63); R.line([0.4, 1.4, 1.98], [1.6, 1.4, 1.98], 'dark', 0.6); ['tarp', 'water', 'gold', 'white'].forEach((c, i) => R.box(0.5 + i * 0.28, 1.38, 1.76, 0.12, 0.03, 0.2, c)); }
    return b;
  },
  registry(R, s) { // Registro civil: columns, pediment, clock
    R.box(0.15, 0.15, 0, 1.7, 1.7, 0.12, 'stone'); R.box(0.15, 1.65, 0.12, 1.7, 0.2, 0.06, 'stone');
    const b = R.box(0.3, 0.3, 0.12, 1.4, 1.3, 1.6, '#e3d7c2'); wins(R, b, { win: '#3a4f6e', skipGround: true, broken: s ? (s === 2 ? 3 : 5) : 0 });
    for (let i = 0; i < 4; i++) R.box(0.35 + i * 0.4, 1.68, 0.12, 0.12, 0.12, 1.2, 'white');
    R.box(0.28, 1.6, 1.32, 1.44, 0.22, 0.12, 'white');
    damage(R, b, s, 5);
    const roof = R.box(0.25, 0.25, 1.72, 1.5, 1.5, 0.1, 'stone');
    if (s < 2) { const t = R.box(0.75, 0.75, 1.82, 0.5, 0.5, 0.45, '#e3d7c2'); R.face(t, 'y', 0.25, 0.3, 0.75, 0.8, 'white'); R.face(t, 'y', 0.45, 0.5, 0.55, 0.75, 'dark'); R.face(t, 'x', 0.25, 0.3, 0.75, 0.8, 'white'); R.box(0.8, 0.8, 2.27, 0.4, 0.4, 0.12, 'bronze'); }
    return b;
  },
  talavera(R, s) { // Muro de Talavera: blue on white tiles, a low wall that means it
    R.box(0.12, 0.12, 0, 1.76, 1.76, 0.12, 'stone');
    const b = R.box(0.25, 0.25, 0.12, 1.5, 1.5, 1.0, '#f4f1e8');
    for (const f of ['y', 'x']) for (let i = 0; i < 5; i++) for (let j = 0; j < 3; j++) {
      const u = i / 5, v = j / 3, c = (i + j) % 2 ? '#1f56c8' : '#f4f1e8', d = (i + j) % 2 ? '#f4f1e8' : '#1f56c8';
      R.face(b, f, u + 0.01, v + 0.015, u + 0.19, v + 0.318, c); R.face(b, f, u + 0.07, v + 0.11, u + 0.13, v + 0.22, i === 2 && j === 1 ? '#f2b632' : d);
    }
    damage(R, b, s, 6);
    const cap = R.box(0.18, 0.18, 1.12, 1.64, 1.64, 0.14, '#1f56c8'); R.face(cap, 'top', 0.1, 0.1, 0.9, 0.9, '#f4f1e8'); R.face(cap, 'top', 0.3, 0.3, 0.7, 0.7, '#1f56c8'); R.face(cap, 'top', 0.42, 0.42, 0.58, 0.58, '#f2b632');
    if (s < 2) [[0.25, 1.55], [1.55, 0.25], [1.55, 1.55]].forEach(p => { R.box(p[0], p[1], 1.26, 0.2, 0.2, 0.2, 'terracotta'); R.box(p[0] + 0.03, p[1] + 0.03, 1.46, 0.14, 0.14, 0.18, 'plant'); });
    return b;
  },
  bocina(R, s) { // La Bocina: a wall of speakers nobody asked permission for
    R.box(0.25, 0.3, 0, 1.5, 1.4, 0.14, 'wood');
    const b = R.box(0.35, 0.5, 0.14, 1.3, 0.95, 1.5, '#3a3444');
    const cone = (u, v, r) => { R.face(b, 'y', u - r, v - r * 0.9, u + r, v + r * 0.9, '#15111d'); R.face(b, 'y', u - r * 0.62, v - r * 0.56, u + r * 0.62, v + r * 0.56, '#8d879c'); R.face(b, 'y', u - r * 0.25, v - r * 0.22, u + r * 0.25, v + r * 0.22, '#15111d'); };
    cone(0.27, 0.3, 0.19); cone(0.73, 0.3, 0.19); cone(0.27, 0.72, 0.13); cone(0.73, 0.72, 0.13);
    R.face(b, 'x', 0.15, 0.12, 0.85, 0.5, '#15111d'); R.face(b, 'x', 0.15, 0.6, 0.85, 0.88, 'neon');
    damage(R, b, s, 8);
    const top = R.box(0.5, 0.6, 1.64, 1.0, 0.7, 0.42, '#4a4358'); R.face(top, 'y', 0.08, 0.2, 0.92, 0.8, 'gold'); R.face(top, 'y', 0.2, 0.38, 0.34, 0.66, '#15111d'); R.face(top, 'y', 0.66, 0.38, 0.8, 0.66, '#15111d');
    if (s < 2) { R.box(0.62, 0.8, 2.06, 0.1, 0.1, 0.3, 'tarp'); R.box(1.25, 0.8, 2.06, 0.1, 0.1, 0.3, 'water'); R.line([0.66, 0.86, 2.36], [1.3, 0.86, 2.36], 'dark', 0.7); }
    return b;
  }
};
function lot(R) { // Nobody's yet: an empty building with a banner and its curb painted for the valet
  const b = R.box(0.25, 0.25, 0, 1.5, 1.5, 1.9, '#cfc9bd'); wins(R, b, { win: '#6d7688', skipGround: true });
  R.face(b, 'y', 0.1, 0, 0.42, 0.24, 'metal'); for (let i = 1; i < 5; i++) R.face(b, 'y', 0.1, i * 0.05, 0.42, i * 0.05 + 0.012, '#6b7385'); R.face(b, 'y', 0.55, 0, 0.75, 0.24, 'brown');
  R.box(0.2, 0.2, 1.9, 1.6, 1.6, 0.1, '#b3ab9c'); tinaco(R, 0.4, 0.4, 2.0);
  const sg = R.box(0.3, 1.77, 0.72, 1.4, 0.03, 0.62, '#ffe23a'); R.text(sg, 'y', 'SE RENTA', 0.5, 0.64, 5.4, '#c0392b'); R.text(sg, 'y', 'O LO QUE SEA', 0.5, 0.26, 3.4, 'dark');
}
function rubble(R, seed) { // SE VENDE: a fenced lot where a building stood
  const r = rng(seed); const mats = ['brick', 'stone', 'ochre', 'cantera', 'white'];
  for (let i = 0; i < 16; i++) R.box(0.35 + r() * 1.2, 0.35 + r() * 1.2, 0, 0.15 + r() * 0.2, 0.15 + r() * 0.2, 0.05 + r() * 0.16, mats[i % mats.length]);
  for (let i = 0; i < 6; i++) { R.box(0.15 + i * 0.32, 1.85, 0, 0.04, 0.04, 0.45, 'metal'); R.box(1.85, 0.15 + i * 0.32, 0, 0.04, 0.04, 0.45, 'metal'); }
  R.box(0.15, 1.85, 0.32, 1.74, 0.02, 0.04, 'metal'); R.box(1.85, 0.15, 0.32, 0.02, 1.74, 0.04, 'metal');
  R.box(1.2, 1.95, 0, 0.05, 0.05, 1.1, 'wood'); const sg = R.box(0.6, 1.98, 0.7, 1.25, 0.03, 0.55, '#ffe23a');
  R.text(sg, 'y', 'SE VENDE', 0.5, 0.66, 4.6, '#c0392b'); R.text(sg, 'y', 'TERRENO', 0.5, 0.28, 3.2, 'dark');
}

/* ---------- landmarks, sites, props ---------- */
function cibeles(R) {
  R.shadow(1, 1, 1.5, 0.18);
  R.box(0.15, 0.15, 0, 1.7, 1.7, 0.12, 'stone'); R.box(0.3, 0.3, 0.12, 1.4, 1.4, 0.22, 'stone'); R.box(0.42, 0.42, 0.33, 1.16, 1.16, 0.02, 'water');
  R.box(0.78, 0.78, 0.34, 0.44, 0.44, 0.4, 'stone'); R.box(0.72, 0.84, 0.74, 0.56, 0.38, 0.2, 'bronze');
  R.box(0.66, 1.12, 0.74, 0.16, 0.14, 0.18, 'bronze'); R.box(1.14, 0.66, 0.74, 0.14, 0.16, 0.18, 'bronze'); R.box(0.92, 0.9, 0.94, 0.18, 0.18, 0.4, 'bronze'); R.box(0.94, 0.92, 1.34, 0.14, 0.14, 0.1, '#7fbfa8');
  const c = R.ctx; c.strokeStyle = 'rgba(255,255,255,.85)'; c.lineWidth = 0.8;
  [[0.5, 0.5], [1.5, 0.5], [0.5, 1.5], [1.5, 1.5]].forEach(p => { const a = R.P(1, 1, 0.8), b = R.P(p[0], p[1], 0.36), m = R.P((1 + p[0]) / 2, (1 + p[1]) / 2, 1.0); c.beginPath(); c.moveTo(a[0], a[1]); c.quadraticCurveTo(m[0], m[1], b[0], b[1]); c.stroke(); });
  [[0.25, 1.7], [1.7, 0.25]].forEach(p => jacaranda(R, p[0], p[1], 0.55));
}
function medallion(R) {
  const c = R.ctx; const ring = (r, col) => { const s = R.P(1, 1, 0.02); c.fillStyle = R.col(col); c.beginPath(); c.ellipse(s[0], s[1], r * TW / 2, r * TH / 2, 0, 0, 7); c.fill(); };
  ring(1.0, '#d8c39a'); ring(0.85, 'stone'); ring(0.55, '#d8c39a'); ring(0.4, 'water');
  R.box(0.92, 0.92, 0, 0.16, 0.16, 0.32, 'stone'); R.box(0.95, 0.95, 0.32, 0.1, 0.1, 0.06, 'water');
}
const SITES = {
  comida(R) { R.shadow(0.5, 0.5, 0.6, 0.2); const c = R.box(0.2, 0.25, 0, 0.6, 0.45, 0.4, 'white'); R.face(c, 'y', 0, 0.55, 1, 0.75, 'tarp'); R.text(c, 'y', 'TACOS', 0.5, 0.3, 4.2, 'tarp');
    R.box(0.22, 0.3, 0.4, 0.04, 0.04, 0.42, 'metal'); R.box(0.74, 0.62, 0.4, 0.04, 0.04, 0.42, 'metal'); R.box(0.12, 0.15, 0.82, 0.78, 0.65, 0.05, 'tarp');
    R.box(0.3, 0.32, 0.4, 0.06, 0.06, 0.12, 'metal'); R.box(0.26, 0.28, 0.52, 0.14, 0.14, 0.2, 'trompo'); R.box(0.29, 0.31, 0.72, 0.08, 0.08, 0.06, 'pineapple');
    R.box(0.55, 0.82, 0, 0.1, 0.1, 0.18, 'tarp'); R.box(0.8, 0.62, 0, 0.1, 0.1, 0.18, 'lona'); },
  materiales(R) { R.shadow(0.5, 0.5, 0.6, 0.2); R.box(0.15, 0.2, 0, 0.45, 0.4, 0.06, 'wood');
    for (let z = 0; z < 3; z++) for (let i = 0; i < 2; i++) { const b = R.box(0.17 + i * 0.21, 0.22, 0.06 + z * 0.1, 0.2, 0.36, 0.1, 'brick'); R.face(b, 'y', 0, 0.45, 1, 0.55, '#8a3a2a'); }
    [[0.62, 0.3], [0.62, 0.52], [0.7, 0.41]].forEach((p, i) => R.box(p[0], p[1], i === 2 ? 0.12 : 0, 0.22, 0.18, 0.12, '#c9c3b8'));
    R.box(0.25, 0.65, 0, 0.35, 0.28, 0.08, '#d8b878'); R.box(0.32, 0.7, 0.08, 0.2, 0.17, 0.06, '#d8b878'); },
  varos(R) { R.shadow(0.5, 0.5, 0.45, 0.2); const k = R.box(0.32, 0.32, 0, 0.36, 0.34, 0.7, 'lona'); R.face(k, 'y', 0.15, 0.35, 0.85, 0.7, 'screen'); R.face(k, 'y', 0.25, 0.42, 0.75, 0.62, 'plant'); R.face(k, 'x', 0.1, 0.75, 0.9, 0.92, 'white');
    R.text(k, 'x', '$', 0.5, 0.83, 5, 'gold'); R.box(0.3, 0.3, 0.7, 0.4, 0.38, 0.06, 'white'); R.box(0.75, 0.2, 0, 0.04, 0.04, 0.3, 'metal'); R.box(0.75, 0.75, 0, 0.04, 0.04, 0.3, 'metal'); R.box(0.75, 0.2, 0.28, 0.04, 0.59, 0.03, 'tarp'); },
  terrenos(R) { for (let i = 0; i < 5; i++) { R.box(0.1 + i * 0.2, 0.9, 0, 0.03, 0.03, 0.22, 'wood'); R.box(0.9, 0.1 + i * 0.2, 0, 0.03, 0.03, 0.22, 'wood'); }
    R.box(0.1, 0.9, 0.17, 0.83, 0.02, 0.02, 'gold'); R.box(0.9, 0.1, 0.17, 0.02, 0.83, 0.02, 'gold'); R.box(0.3, 0.3, 0, 0.35, 0.3, 0.05, '#a8866a');
    R.box(0.55, 0.92, 0, 0.03, 0.03, 0.55, 'wood'); const sg = R.box(0.32, 0.93, 0.36, 0.5, 0.02, 0.24, '#ffe23a'); R.text(sg, 'y', 'SE VENDE', 0.5, 0.5, 2.2, '#c0392b'); },
  field(R) { for (let i = 0; i < 3; i++) { const b = R.box(0.12 + i * 0.27, 0.15, 0, 0.2, 0.7, 0.1, 'wood'); R.face(b, 'top', 0.1, 0.05, 0.9, 0.95, '#5a3a2a'); for (let j = 0; j < 4; j++) R.box(0.16 + i * 0.27, 0.2 + j * 0.16, 0.1, 0.1, 0.1, 0.08 + ((i + j) % 2) * 0.05, j % 2 ? 'plant' : '#7fbf5a'); }
    R.box(0.85, 0.82, 0, 0.12, 0.08, 0.1, 'tarp'); }
};
function treeProp(R) { jacaranda(R, 0.5, 0.5, 1.15); }
function flowersProp(R) { const b = R.box(0.3, 0.3, 0, 0.4, 0.4, 0.16, 'terracotta'); R.face(b, 'top', 0.1, 0.1, 0.9, 0.9, '#5a3a2a'); [[0.35, 0.35, 'tarp'], [0.5, 0.42, 'gold'], [0.42, 0.55, 'neon'], [0.58, 0.58, 'tarp']].forEach(p => { R.box(p[0], p[1], 0.16, 0.04, 0.04, 0.1, 'plant'); R.box(p[0] - 0.03, p[1] - 0.03, 0.26, 0.1, 0.1, 0.07, p[2]); }); }
function barricade(R) { R.box(0.12, 0.45, 0, 0.04, 0.04, 0.32, 'metal'); R.box(0.82, 0.45, 0, 0.04, 0.04, 0.32, 'metal'); const b = R.box(0.08, 0.47, 0.16, 0.84, 0.05, 0.16, 'white'); for (let i = 0; i < 4; i++) R.face(b, 'y', i * 0.25, 0, i * 0.25 + 0.12, 1, '#ff7a2a');
  R.box(0.3, 0.7, 0, 0.14, 0.14, 0.04, '#ff7a2a'); R.box(0.33, 0.73, 0.04, 0.08, 0.08, 0.18, '#ff7a2a'); R.box(0.33, 0.73, 0.11, 0.08, 0.08, 0.03, 'white'); }
// A Metro entrance: the stairs down, a railing and the orange sign everyone looks for.
function metroStation(R) { R.shadow(0.5, 0.5, 0.6, 0.2); const slab = R.box(0.08, 0.14, 0, 0.84, 0.72, 0.1, 'stone'); R.face(slab, 'top', 0.1, 0.12, 0.72, 0.88, '#1c1826');
  for (let i = 0; i < 4; i++) R.face(slab, 'top', 0.1 + i * 0.15, 0.12, 0.17 + i * 0.15, 0.88, ['#8b8494', '#6b6577', '#4b465a', '#322d40'][i]);
  R.box(0.12, 0.14, 0.1, 0.6, 0.05, 0.26, '#ff7a2a'); R.box(0.12, 0.8, 0.1, 0.6, 0.05, 0.16, '#ff7a2a');
  R.box(0.8, 0.46, 0.1, 0.07, 0.07, 0.86, 'metal'); const sign = R.box(0.58, 0.44, 0.92, 0.46, 0.12, 0.44, '#ff7a2a'); R.face(sign, 'y', 0.1, 0.1, 0.9, 0.9, 'white'); R.text(sign, 'y', 'M', 0.5, 0.5, 9, '#ff7a2a'); }
const BLOCK_STYLES = [
  ['cantera', 2.6, 'stone', true], ['ochre', 1.6, 'stone', false], ['#2f4f66', 3.4, 'white', false], ['terracotta', 2.0, 'stone', true], ['#b7d8c8', 2.3, 'white', false], ['#e9e4da', 2.9, 'dark', false]
];
function block(R, i) {
  const [m, h, cap, balc] = BLOCK_STYLES[i];
  const b = R.box(0.2, 0.2, 0, 1.6, 1.6, h, m); wins(R, b, { win: m === '#2f4f66' ? 'glass' : 'window', lit: i % 2 === 0 });
  if (balc) for (let f = 1; f < Math.floor(h / 0.72); f++) R.box(0.35, 1.8, f * 0.72, 1.3, 0.1, 0.04, 'white');
  R.box(0.15, 0.15, h, 1.7, 1.7, 0.1, cap);
  if (m === '#2f4f66') R.box(0.4, 0.4, h + 0.1, 1.0, 0.6, 0.05, 'pool'); else { tinaco(R, 0.35, 0.35, h + 0.1); if (i % 3 === 1) tinaco(R, 0.8, 0.3, h + 0.1); }
}

/* ---------- terrain tiles (48x27 at 1x, pivot 24,12) ---------- */
function terrainTile(ctx, kind, v) {
  const r = rng(kind.length * 31 + v * 7 + 3);
  const base = QUIET[kind === 'asphalt' ? 'street' : kind];
  const P = (x, y) => [24 * SCALE + (x - y) * 24 * SCALE, 12 * SCALE + (x + y - 1) * 12 * SCALE];
  const poly = (pts, fill) => { ctx.beginPath(); pts.forEach((p, i) => { const s = P(p[0], p[1]); i ? ctx.lineTo(s[0], s[1]) : ctx.moveTo(s[0], s[1]); }); ctx.closePath(); ctx.fillStyle = fill; ctx.fill(); };
  // the slab under the tile (seen only at the map edge)
  ctx.fillStyle = mix(base, '#2b2147', 0.55); ctx.beginPath(); const a = P(0, 1), b = P(1, 1), c = P(1, 0);
  ctx.moveTo(a[0], a[1]); ctx.lineTo(b[0], b[1]); ctx.lineTo(c[0], c[1]); ctx.lineTo(c[0], c[1] + 3 * SCALE); ctx.lineTo(b[0], b[1] + 3 * SCALE); ctx.lineTo(a[0], a[1] + 3 * SCALE); ctx.closePath(); ctx.fill();
  // the top, grown half a pixel so neighbours never show a seam
  ctx.save(); ctx.translate(24 * SCALE, 12 * SCALE); ctx.scale(1.02, 1.04); ctx.translate(-24 * SCALE, -12 * SCALE);
  poly([[0, 0], [1, 0], [1, 1], [0, 1]], mix(base, v % 2 ? '#ffffff' : '#000000', 0.035 * (1 + (v >> 1))));
  ctx.restore();
  if (kind === 'grass') { for (let i = 0; i < 5; i++) { const x = 0.15 + r() * 0.7, y = 0.15 + r() * 0.7; poly([[x, y], [x + 0.08, y], [x + 0.08, y + 0.04], [x, y + 0.04]], mix(base, '#3f7a3a', 0.35)); } if (v === 3) { poly([[0.55, 0.3], [0.63, 0.3], [0.63, 0.38], [0.55, 0.38]], '#ff9db0'); } }
  if (kind === 'plaza') { ctx.strokeStyle = mix(base, '#8a6a3a', 0.25); ctx.lineWidth = SCALE * 0.6; [[0.5, 0, 0.5, 1], [0, 0.5, 1, 0.5]].forEach(l => { const p = P(l[0], l[1]), q = P(l[2], l[3]); ctx.beginPath(); ctx.moveTo(p[0], p[1]); ctx.lineTo(q[0], q[1]); ctx.stroke(); }); }
  if (kind === 'sidewalk') { ctx.strokeStyle = mix(base, '#6a5a4a', 0.25); ctx.lineWidth = SCALE * 0.5; [0.33, 0.66].forEach(u => { let p = P(u, 0), q = P(u, 1); ctx.beginPath(); ctx.moveTo(p[0], p[1]); ctx.lineTo(q[0], q[1]); ctx.stroke(); p = P(0, u); q = P(1, u); ctx.beginPath(); ctx.moveTo(p[0], p[1]); ctx.lineTo(q[0], q[1]); ctx.stroke(); }); }
  if (kind === 'asphalt') { if (v % 2 === 0) { ctx.strokeStyle = 'rgba(244,233,200,.45)'; ctx.lineWidth = SCALE * 0.9; ctx.setLineDash([3 * SCALE, 3 * SCALE]); const p = P(0.5, 0.1), q = P(0.5, 0.9); ctx.beginPath(); ctx.moveTo(p[0], p[1]); ctx.lineTo(q[0], q[1]); ctx.stroke(); ctx.setLineDash([]); } if (v === 3) { ctx.strokeStyle = 'rgba(20,16,32,.5)'; ctx.lineWidth = SCALE * 0.6; const p = P(0.2, 0.6), q = P(0.45, 0.75); ctx.beginPath(); ctx.moveTo(p[0], p[1]); ctx.lineTo(q[0], q[1]); ctx.stroke(); } }
}

/* ---------- rendering + trimming ---------- */
function freshCanvas(w, h) { const c = document.createElement('canvas'); c.width = w; c.height = h; return c; }
// Draw fn(R) on a big canvas with the engine scaled by s; the ground point (gx, gy) in engine tile coords is the pivot.
// Buildings and city blocks pivot on their lot's bottom corner (2, 2), like the game's buildings; everything else on its centre.
function shoot(s, fn, gx, gy, opts) {
  opts = opts || {};
  const W = 900, H = 900, ox = W / (2 * s * SCALE), oy = H * 0.7 / (s * SCALE) - (gx + gy) * TH / 2;
  const c = freshCanvas(W, H), ctx = c.getContext('2d'); ctx.setTransform(s * SCALE, 0, 0, s * SCALE, 0, 0);
  const R = makeR(ctx, ST, ox, oy); R.k = 0.5;
  fn(R, ctx, ox, oy);
  const g = R.P(gx, gy, 0); return { canvas: c, ground: [g[0] * s * SCALE, g[1] * s * SCALE] };
}
function shootUnit(kind, color, tier, frame) {
  MQ.walk = frame === 'walk_a' || frame === 'walk_b'; MQ.step = frame === 'walk_a' ? 1 : -1; MQ.attack = frame === 'attack';
  const t = frame === 'walk_b' ? 0.47 : frame === 'walk_a' ? 0.2 : 0.35;
  const out = shoot(UNIT_S, (R, ctx, ox, oy) => drawTurned(ctx, ST, ox, oy, 3, KIND_ARCH[kind], tier, t, 0.5, { team: TEAMS[color] }), 0.5, 0.5);
  MQ.walk = false; MQ.attack = false; return out;
}
function bbox(canvas) {
  const d = canvas.getContext('2d').getImageData(0, 0, canvas.width, canvas.height).data; let x0 = 1e9, y0 = 1e9, x1 = -1, y1 = -1;
  for (let y = 0; y < canvas.height; y++) for (let x = 0; x < canvas.width; x++) if (d[(y * canvas.width + x) * 4 + 3] > 6) { if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; }
  return [x0, y0, x1, y1];
}
// Crop one or more frames to their shared box (on even pixels so the 1x size stays whole) and pack them in a strip.
function pack(shots, pad) {
  pad = pad || 2; let b = [1e9, 1e9, -1, -1];
  shots.forEach(sh => { const q = bbox(sh.canvas); b = [Math.min(b[0], q[0]), Math.min(b[1], q[1]), Math.max(b[2], q[2]), Math.max(b[3], q[3])]; });
  const g = shots[0].ground; b[3] = Math.max(b[3], Math.ceil(g[1]) + 1);
  let x0 = Math.floor((b[0] - pad) / SCALE) * SCALE, y0 = Math.floor((b[1] - pad) / SCALE) * SCALE;
  let x1 = Math.ceil((b[2] + pad) / SCALE) * SCALE, y1 = Math.ceil((b[3] + pad) / SCALE) * SCALE;
  // centre the pivot horizontally so mirroring around it stays exact
  const half = Math.max(g[0] - x0, x1 - g[0]); x0 = Math.floor((g[0] - half) / SCALE) * SCALE; x1 = x0 + Math.ceil(2 * half / SCALE) * SCALE;
  const w = x1 - x0, h = y1 - y0, strip = freshCanvas(w * shots.length, h), sc = strip.getContext('2d');
  shots.forEach((sh, i) => sc.drawImage(sh.canvas, x0, y0, w, h, i * w, 0, w, h));
  return { png: strip.toDataURL('image/png'), canvas: [w, h], pivot: [Math.round((g[0] - x0) / SCALE), Math.min(h / SCALE - 1, Math.round((g[1] - y0) / SCALE))] };
}
const FRAMES = ['idle', 'walk_a', 'walk_b', 'attack'];
function spec() {
  const out = [];
  for (const kind of Object.keys(KIND_ARCH)) for (const color of Object.keys(TEAMS)) for (let tier = 1; tier <= 3; tier++) {
    const p = pack(FRAMES.map(f => shootUnit(kind, color, tier, f)));
    out.push(Object.assign({ id: `mq_unit_${kind}_${color}_t${tier}`, category: 'unit', frames: FRAMES, faces: 'right' }, p));
  }
  for (const [kind, fn] of Object.entries(BUILDINGS)) {
    for (let st = 0; st < 3; st++) out.push(Object.assign({ id: `mq_building_${kind}` + (st ? `_d${st}` : ''), category: 'building' }, pack([shoot(TILE_S, R => { R.shadow(1, 1, 1.5, 0.22); fn(R, st); }, 2, 2)])));
  }
  out.push(Object.assign({ id: 'mq_prop_lot', category: 'prop' }, pack([shoot(TILE_S, R => { R.shadow(1, 1, 1.5, 0.22); lot(R); }, 2, 2)])));
  out.push(Object.assign({ id: 'mq_prop_rubble', category: 'prop' }, pack([shoot(TILE_S, R => rubble(R, 7), 2, 2)])));
  out.push(Object.assign({ id: 'mq_prop_cibeles', category: 'prop' }, pack([shoot(TILE_S, R => cibeles(R), 1, 1)])));
  out.push(Object.assign({ id: 'mq_prop_plaza_medallion', category: 'prop' }, pack([shoot(TILE_S, R => medallion(R), 1, 1)])));
  for (const [k, fn] of Object.entries(SITES)) out.push(Object.assign({ id: k === 'field' ? 'mq_prop_food_field' : `mq_prop_site_${k}`, category: 'prop' }, pack([shoot(TILE_S * 1.1, R => fn(R), 0.5, 0.5)])));
  out.push(Object.assign({ id: 'mq_prop_jacaranda', category: 'prop' }, pack([shoot(TILE_S, treeProp, 0.5, 0.5)])));
  out.push(Object.assign({ id: 'mq_prop_owned_flowers', category: 'prop' }, pack([shoot(TILE_S, flowersProp, 0.5, 0.5)])));
  // Same 56x56 frame and foot point as the Classic station, so the two styles swap without moving.
  const metro = shoot(TILE_S * 1.1, metroStation, 0.5, 0.5);
  out.push({ id: 'mq_prop_metro', category: 'prop', png: crop(metro, 112, 112, 56, 90).toDataURL('image/png'), canvas: [112, 112], pivot: [28, 45] });
  out.push(Object.assign({ id: 'mq_prop_barricade', category: 'prop' }, pack([shoot(TILE_S, barricade, 0.5, 0.5)])));
  for (let i = 0; i < BLOCK_STYLES.length; i++) out.push(Object.assign({ id: `mq_prop_block_${i}`, category: 'prop' }, pack([shoot(TILE_S, R => { R.shadow(1, 1, 1.4, 0.2); block(R, i); }, 2, 2)])));
  // Critters wander the La Roma maps (view-only). Idle at t=0, legs out at t=0.098 / 0.29.
  for (const k of ['firulais', 'tlacuache', 'palomas']) out.push(Object.assign({ id: `mq_critter_${k}`, category: 'critter', frames: ['idle', 'walk_a', 'walk_b'], faces: 'right' },
    pack([0, 0.098, 0.29].map(t => shoot(TILE_S * 1.25, R => CR[k].draw(R, 0.5, 0.5, t), 0.5, 0.5)))));
  for (const kind of ['grass', 'sidewalk', 'asphalt', 'plaza']) for (let v = 0; v < 4; v++) {
    const c = freshCanvas(48 * SCALE, 27 * SCALE); terrainTile(c.getContext('2d'), kind, v);
    out.push({ id: `mq_terrain_${kind}_${v}`, category: 'terrain', png: c.toDataURL('image/png'), canvas: [48 * SCALE, 27 * SCALE], pivot: [24, 12] });
  }
  return out;
}

/* ================= La Roma Pocket ================= */
const ARCHS = ['foraneo', 'bicitaxista', 'ciclista', 'repartidor', 'godin', 'asambleista', 'barista', 'taquero', 'contadora', 'mirrey', 'influencer', 'broker'];
const FAC_OF = { foraneo: 'oaxaquenos', bicitaxista: 'veracruzanos', ciclista: 'poblanos', repartidor: 'veracruzanos', godin: 'poblanos', asambleista: 'oaxaquenos', barista: 'veracruzanos', taquero: 'poblanos', contadora: 'oaxaquenos', mirrey: 'regios', influencer: 'regios', broker: 'regios' };
// Bosses of the canon: the landlord and the developer.
A.casero = { n: 'El Casero', f: 'regios', draw(R, tr, cx, cy, team, t) { R.shadow(cx, cy, 0.45);
  const p = person(R, cx, cy, 0, '#8a5a3b', { hair: 'buzz', hairc: '#c9c3b8', mustache: true, skin: 'skin2', vest: '#5a3b22', collar: 'white', armR: 'fwd', s: 1.1, phase: 0.8 }, t);
  const k = R.box(p.HR[0] - 0.02, cy - 0.12, p.HR[2] - 0.08, 0.04, 0.24, 0.3, 'paper'); R.face(k, 'x', 0.15, 0.6, 0.85, 0.68, 'dark'); R.face(k, 'x', 0.15, 0.4, 0.85, 0.48, 'dark'); R.face(k, 'x', 0.5, 0.12, 0.85, 0.25, '#c0392b');
  R.box(p.HL[0] - 0.03, p.HL[1], p.HL[2] - 0.1, 0.07, 0.03, 0.1, 'gold'); } };
A.desarrollador = { n: 'El Desarrollador', f: 'regios', draw(R, tr, cx, cy, team, t) { A.broker.draw(R, 3, cx, cy, '#2f4f66', t); } };
// Two clubs field their own people in the RTS (Canon.CLUB_UNITS): the Poblanos' cook, the Oaxaqueños' catapult and the Veracruzanos' boat.
const CLUB_ARCHS = ['cocinera', 'alebrije', 'trajinera'];
A.cocinera = { n: 'Cocinera de Batalla', f: 'poblanos', draw(R, tr, cx, cy, team, t) { R.shadow(cx, cy, 0.45);
  if (tr === 3) { const st = R.box(cx - 0.42, cy + 0.2, 0, 0.5, 0.26, 0.34, 'brick' in BASE ? 'brick' : '#b0563a'); R.face(st, 'y', 0.3, 0.1, 0.7, 0.55, 'dark'); R.box(cx - 0.34, cy + 0.22, 0.34, 0.32, 0.22, 0.16, '#a8482c'); R.box(cx - 0.32, cy + 0.24, 0.5, 0.28, 0.18, 0.02, '#4a1d12'); steam(R, cx - 0.18, cy + 0.33, 0.55, t, 3); }
  const p = person(R, cx, cy, 0, 'white', { hair: 'bun', hairc: '#2a1712', skin: 'skin2', apron: team, pants: '#7049b4', armR: MQ.attack ? 'fwd' : 'down', armL: 'fwd', phase: 2.2, trim: tr === 3 ? 'gold' : tr === 2 ? '#e23c93' : null, blush: true }, t);
  R.box(cx - 0.19, cy - 0.19, 0.93, 0.38, 0.38, 0.06, team); R.box(cx + 0.08, cy + 0.1, 0.97, 0.13, 0.13, 0.08, '#e23c93'); R.box(cx - 0.15, cy - 0.15, 0.24, 0.3, 0.3, 0.1, '#7049b4');
  const pot = R.box(p.HL[0] - 0.08, p.HL[1] - 0.1, p.HL[2] - 0.05, 0.24, 0.24, 0.16, '#b8502f'); R.face(pot, 'top', 0.14, 0.14, 0.86, 0.86, '#4a1d12'); R.both(pot, 0, 0.7, 1, 0.84, 'gold'); steam(R, p.HL[0] + 0.03, p.HL[1], p.HL[2] + 0.12, t, 2);
  if (MQ.attack) { R.box(p.HR[0], p.HR[1] - 0.02, p.HR[2], 0.34, 0.04, 0.04, 'wood'); R.box(p.HR[0] + 0.32, p.HR[1] - 0.06, p.HR[2] - 0.02, 0.12, 0.12, 0.07, 'wood'); }
  else { R.box(p.HR[0] - 0.02, p.HR[1] - 0.02, p.HR[2] - 0.16, 0.04, 0.04, 0.3, 'wood'); R.box(p.HR[0] - 0.06, p.HR[1] - 0.06, p.HR[2] - 0.22, 0.12, 0.12, 0.08, 'wood'); } } };
A.alebrije = { n: 'Catapulta de Alebrije', f: 'oaxaquenos', draw(R, tr, cx, cy, team, t) { R.shadow(cx, cy, 0.62);
  const skin = '#7049b4', dot = ['#ffd04f', '#e23c93', '#2a9a94'], w = MQ.walk ? MQ.step * 0.05 : 0, bob = MQ.walk ? 0 : Math.sin(t * 6) * 0.01;
  [[0.2, -0.15, w], [0.2, 0.07, -w], [-0.3, -0.15, -w], [-0.3, 0.07, w]].forEach(([x, y, d], i) => { R.box(cx + x + d, cy + y, 0, 0.12, 0.1, 0.07, '#2a9a94'); R.box(cx + x + d * 0.6, cy + y, 0.07, 0.11, 0.1, 0.14, 'gold'); R.box(cx + x, cy + y, 0.21, 0.12, 0.1, 0.12, skin); });
  const b = R.box(cx - 0.36, cy - 0.17, 0.32 + bob, 0.72, 0.34, 0.28, skin);
  [[0.06, 0.6], [0.14, 0.25], [0.84, 0.62], [0.92, 0.2]].forEach(([u, v], i) => { R.face(b, 'y', u, v, u + 0.07, v + 0.2, dot[i % 3]); }); [[0.2, 0.2], [0.6, 0.55]].forEach(([u, v], i) => R.face(b, 'x', u, v, u + 0.18, v + 0.2, dot[i]));
  const bl = R.box(cx - 0.17, cy - 0.185, 0.36 + bob, 0.36, 0.37, 0.26, team); R.face(bl, 'y', 0, 0, 1, 0.14, 'gold'); R.face(bl, 'y', 0.2, 0.2, 0.28, 0.95, 'white'); R.face(bl, 'y', 0.7, 0.2, 0.78, 0.95, 'white');
  for (let i = 0; i < 4; i++) R.box(cx - 0.3 + i * 0.17, cy - 0.03, 0.6 + bob + (i === 1 || i === 2 ? 0.02 : 0), 0.08, 0.06, 0.09, dot[(i + 2) % 3]);
  R.box(cx + 0.3, cy - 0.12, 0.52 + bob, 0.14, 0.24, 0.16, team);
  const h = R.box(cx + 0.32, cy - 0.17, 0.66 + bob, 0.28, 0.34, 0.27, 'gold'); R.both(h, 0.5, 0.45, 0.78, 0.8, 'white'); R.both(h, 0.62, 0.45, 0.78, 0.7, 'dark'); R.face(h, 'top', 0.1, 0.35, 0.9, 0.65, '#e23c93'); R.face(h, 'y', 0.08, 0.5, 0.24, 0.72, '#e23c93');
  const m = R.box(cx + 0.6, cy - 0.1, 0.68 + bob, 0.12, 0.2, 0.13, '#ffe9b0'); R.face(m, 'x', 0.3, 0.6, 0.7, 0.95, 'dark');
  for (const g of [-1, 1]) { R.box(cx + 0.34, cy + g * 0.16 - 0.04, 0.92 + bob, 0.08, 0.08, 0.08, '#2a9a94'); const a = cy + g * 0.09 - 0.02; R.box(cx + 0.42, a, 0.93 + bob, 0.04, 0.04, 0.24, 'gold'); R.box(cx + 0.42, a + g * 0.04, 1.03 + bob, 0.04, 0.1, 0.04, 'gold'); R.box(cx + 0.42, a + g * 0.1, 1.05 + bob, 0.04, 0.04, 0.12, 'gold'); if (tr > 1) R.box(cx + 0.42, a, 1.17 + bob, 0.05, 0.05, 0.05, dot[tr - 2]); }
  // the tail: wound back at rest, over the top when it throws
  const T = MQ.attack ? [[-0.42, 0.62], [-0.46, 0.76], [-0.42, 0.9], [-0.32, 1.0], [-0.2, 1.06]] : [[-0.42, 0.6], [-0.5, 0.7], [-0.54, 0.82], [-0.52, 0.94]];
  T.forEach(([x, z], i) => R.box(cx + x, cy - 0.05, z + bob, 0.1, 0.1, 0.13, i % 2 ? skin : dot[i % 3]));
  const [ex, ez] = T[T.length - 1]; R.box(cx + ex - 0.05, cy - 0.1, ez + 0.12 + bob, 0.2, 0.2, 0.06, 'wood');
  if (!MQ.attack) { R.box(cx + ex - 0.03, cy - 0.08, ez + 0.18 + bob, 0.16, 0.16, 0.11, '#4a4a5c'); R.box(cx + ex - 0.01, cy - 0.06, ez + 0.29 + bob, 0.12, 0.12, 0.02, 'plant'); }
  if (tr === 3) { R.box(cx - 0.18, cy - 0.2, 0.62 + bob, 0.38, 0.4, 0.03, 'gold'); } } };
A.trajinera = { n: 'Trajinera de Asalto', f: 'veracruzanos', draw(R, tr, cx, cy, team, t) { R.shadow(cx, cy, 0.66);
  const z = MQ.walk ? 0 : Math.sin(t * 6) * 0.012, flower = ['#e23c93', '#ffd04f', '#d8322f', '#ffffff'];
  for (const x of [-0.36, 0.26]) for (const y of [-0.24, 0.16]) { const w = R.box(cx + x, cy + y, 0, 0.16, 0.08, 0.16, '#2a2140'); R.face(w, 'y', 0.3, 0.3, 0.7, 0.7, 'gold'); }
  const hull = R.box(cx - 0.52, cy - 0.22, 0.12 + z, 1.04, 0.44, 0.15, '#c22a3a'); for (let i = 0; i < 5; i++) R.face(hull, 'y', 0.08 + i * 0.18, 0.3, 0.17 + i * 0.18, 0.75, flower[i % 4]);
  R.box(cx - 0.54, cy - 0.24, 0.27 + z, 1.08, 0.48, 0.04, 'gold'); R.box(cx - 0.48, cy - 0.18, 0.31 + z, 0.96, 0.36, 0.01, 'wood');
  for (const [x, y] of [[-0.3, -0.1], [-0.14, 0.05], [0.04, -0.1]]) { R.box(cx + x, cy + y, 0.31 + z, 0.12, 0.12, 0.22, x < -0.2 ? team : '#2a2140'); R.box(cx + x + 0.015, cy + y + 0.015, 0.53 + z, 0.09, 0.09, 0.1, 'skin2'); R.box(cx + x - 0.03, cy + y - 0.03, 0.62 + z, 0.18, 0.18, 0.03, 'gold'); }
  const push = MQ.attack ? 0.05 : 0; for (const [y, h] of [[-0.19, 0], [0.01, 0], [-0.09, 0.19]]) { const s = R.box(cx + 0.28 + push, cy + y, 0.31 + h + z, 0.17, 0.18, 0.19, '#2a2140'); R.face(s, 'x', 0.18, 0.18, 0.82, 0.82, MQ.attack ? 'white' : '#8a8aa6'); R.face(s, 'x', 0.36, 0.36, 0.64, 0.64, 'gold'); }
  for (const x of [-0.42, 0.18]) for (const y of [-0.2, 0.16]) R.box(cx + x, cy + y, 0.31 + z, 0.035, 0.035, 0.5, 'gold');
  for (let i = 0; i < 6; i++) R.box(cx - 0.46 + i * 0.115, cy - 0.23, 0.8 + z, 0.115, 0.46, 0.07, i % 2 ? 'white' : team);
  [[-0.22, 0.86], [-0.17, 0.95], [-0.08, 1.01], [0.02, 1.01], [0.11, 0.95], [0.16, 0.86]].forEach(([y, h], i) => R.box(cx + 0.2, cy + y, h + z, 0.1, 0.1, 0.1, flower[i % 4]));
  R.box(cx + 0.21, cy - 0.12, 0.87 + z, 0.05, 0.25, 0.1, '#7049b4'); if (tr > 1) R.box(cx - 0.5, cy - 0.05, 0.87 + z, 0.06, 0.1, tr === 3 ? 0.2 : 0.12, tr === 3 ? 'gold' : '#e23c93'); } };
// Fixed frames for Pocket: the art keeps the canon's canvas and pivot so every layout stays put.
function fitted(make, s0, maxW, maxH) {
  const probe = make(s0); const b = bbox(probe.canvas); const g = probe.ground;
  const halfW = Math.max(g[0] - b[0], b[2] - g[0]), top = g[1] - b[1];
  const f = Math.min(1, maxW / 2 / halfW, maxH / top);
  return f < 1 ? make(s0 * f) : probe;
}
function crop(shot, w, h, px, py) { const c = freshCanvas(w, h); c.getContext('2d').drawImage(shot.canvas, Math.round(shot.ground[0] - px), Math.round(shot.ground[1] - py), w, h, 0, 0, w, h); return c; }
function strip(canvases) { const w = canvases[0].width, h = canvases[0].height, c = freshCanvas(w * canvases.length, h); canvases.forEach((x, i) => c.getContext('2d').drawImage(x, i * w, 0)); return c; }
function pocketUnit(arch, color, tier, view, frames) {
  const k = view === undefined ? 3 : view; const poses = frames || FRAMES;
  const team = TEAMS[color] || color;
  const make = (s, frame) => { MQ.walk = frame === 'walk_a' || frame === 'walk_b'; MQ.step = frame === 'walk_a' ? 1 : -1; MQ.attack = frame === 'attack';
    const t = frame === 'walk_b' ? 0.47 : frame === 'walk_a' ? 0.2 : 0.35;
    const out = shoot(s, (R, ctx, ox, oy) => drawTurned(ctx, ST, ox, oy, k, arch, tier, t, 0.5, { team }), 0.5, 0.5); MQ.walk = false; MQ.attack = false; return out; };
  // one scale for all four poses: fit the widest pose into 64x64 (2x: 128) around the foot pivot (32, 61)
  let s = 2.2; for (const f of poses) { const b = bbox(make(s, f).canvas), g = make(s, f).ground; const fit = Math.min(1, 60 / Math.max(g[0] - b[0], b[2] - g[0]), 118 / (g[1] - b[1])); s *= fit; }
  return { png: strip(poses.map(f => crop(make(s, f), 128, 128, 64, 122))).toDataURL('image/png'), canvas: [128, 128], pivot: [32, 61] };
}
const CARD_BG = { regios: ['#cfe0ff', '#3d7bff'], poblanos: ['#ffd9d4', '#ff4f45'], oaxaquenos: ['#e6d6ff', '#9b4dff'], veracruzanos: ['#cdf3ee', '#12b5a5'] };
function card(arch) {
  const fac = A[arch].f, [hi, lo] = CARD_BG[fac], W = 312, H = 416, c = freshCanvas(W, H), x = c.getContext('2d');
  const g = x.createLinearGradient(0, 0, 0, H); g.addColorStop(0, hi); g.addColorStop(1, mix(lo, '#ffffff', 0.35)); x.fillStyle = g; x.fillRect(0, 0, W, H);
  x.fillStyle = 'rgba(255,255,255,.35)'; for (let yy = 10; yy < H; yy += 16) for (let xx = (yy / 16 % 2) * 8; xx < W; xx += 16) { x.beginPath(); x.arc(xx, yy, 2, 0, 7); x.fill(); }
  const tile = shoot(4.2, R => { R.box(0, 0, -0.12, 1, 1, 0.12, 'board'); R.poly([[0, 0, 0], [1, 0, 0], [1, 1, 0], [0, 1, 0]], R.col('plaza'), 'rgba(20,10,40,.14)'); }, 0.5, 0.5);
  // Hub tiles and portraits crop this card: keep the figure centred with room above the head and below the feet.
  x.drawImage(tile.canvas, W / 2 - tile.ground[0], 352 - tile.ground[1]);
  const shot = fitted(s => shoot(s, (R, ctx, ox, oy) => drawTurned(ctx, ST, ox, oy, 0, arch, arch === 'broker' ? 2 : 1, 0.35, 0.5, { team: FAC[fac] }), 0.5, 0.55), 5.6, 300, 280);
  x.drawImage(shot.canvas, W / 2 - shot.ground[0], 352 - shot.ground[1]);
  return { png: c.toDataURL('image/png'), canvas: [W, H], pivot: [78, 104] };
}
const ICONS = {
  trait_foraneo: ['#9b4dff', R => { R.box(0.25, 0.3, 0, 0.5, 0.35, 0.42, 'brown'); R.box(0.42, 0.42, 0.42, 0.16, 0.1, 0.08, 'dark'); R.box(0.25, 0.3, 0.18, 0.5, 0.35, 0.04, 'gold'); }],
  trait_godin: ['#ff4f45', R => { R.box(0.2, 0.25, 0, 0.6, 0.5, 0.05, 'metal'); const sc = R.box(0.2, 0.25, 0.05, 0.06, 0.5, 0.38, 'screen'); R.face(sc, 'x', 0.15, 0.6, 0.85, 0.7, 'plant'); R.face(sc, 'x', 0.15, 0.35, 0.6, 0.45, 'plant'); }],
  trait_activista: ['#12b5a5', R => { R.box(0.3, 0.42, 0.1, 0.12, 0.16, 0.16, 'white'); R.box(0.42, 0.37, 0.07, 0.12, 0.26, 0.22, 'white'); const m = R.box(0.54, 0.32, 0.04, 0.08, 0.36, 0.28, '#ff4fa3'); R.face(m, 'x', 0.15, 0.15, 0.85, 0.85, 'dark'); R.box(0.36, 0.47, -0.12, 0.05, 0.05, 0.22, 'dark'); }],
  trait_hipster: ['#a8743f', R => { R.box(0.32, 0.32, 0, 0.36, 0.36, 0.4, 'white'); R.box(0.34, 0.34, 0.4, 0.32, 0.32, 0.02, 'brown'); R.box(0.68, 0.44, 0.12, 0.1, 0.1, 0.18, 'white'); steam(R, 0.5, 0.5, 0.5, 0.3, 3); }],
  trait_mirrey: ['#3d7bff', R => { R.box(0.18, 0.4, 0.2, 0.26, 0.06, 0.16, 'dark'); R.box(0.56, 0.4, 0.2, 0.26, 0.06, 0.16, 'dark'); R.box(0.44, 0.42, 0.3, 0.12, 0.03, 0.03, 'gold'); R.box(0.2, 0.42, 0.24, 0.08, 0.06, 0.05, '#9fd8ff'); R.box(0.25, 0.3, 0, 0.5, 0.4, 0.05, 'gold'); }],
  trait_regios: ['#3d7bff', R => { R.box(0.15, 0.2, 0, 0.7, 0.6, 0.15, 'grey'); R.box(0.25, 0.3, 0.15, 0.25, 0.4, 0.35, 'grey'); R.box(0.55, 0.3, 0.15, 0.22, 0.4, 0.5, 'grey'); R.box(0.55, 0.3, 0.65, 0.22, 0.4, 0.05, 'white'); }],
  trait_poblanos: ['#ff4f45', R => { const b = R.box(0.2, 0.2, 0, 0.6, 0.6, 0.12, 'white'); R.face(b, 'top', 0.35, 0.1, 0.65, 0.9, 'lona'); R.face(b, 'top', 0.1, 0.35, 0.9, 0.65, 'lona'); R.face(b, 'top', 0.42, 0.42, 0.58, 0.58, 'gold'); R.both(b, 0, 0.3, 1, 0.7, 'lona'); }],
  trait_oaxaquenos: ['#9b4dff', R => { const b = R.box(0.2, 0.2, 0, 0.6, 0.6, 0.3, '#e9dcc8'); for (let i = 0; i < 3; i++) { R.face(b, 'y', 0.1 + i * 0.3, 0.2, 0.2 + i * 0.3, 0.8, 'oaxaca' in BASE ? 'oaxaca' : '#9b4dff'); R.face(b, 'y', 0.1 + i * 0.3, 0.7, 0.3 + i * 0.3, 0.8, '#9b4dff'); R.face(b, 'x', 0.1 + i * 0.3, 0.2, 0.2 + i * 0.3, 0.8, '#9b4dff'); } }],
  trait_veracruzanos: ['#12b5a5', R => { R.box(0.46, 0.46, 0.05, 0.08, 0.08, 0.6, 'rim'); R.box(0.3, 0.46, 0.5, 0.4, 0.08, 0.06, 'rim'); R.box(0.25, 0.46, 0.05, 0.5, 0.08, 0.06, 'rim'); R.box(0.25, 0.46, 0.05, 0.06, 0.08, 0.2, 'rim'); R.box(0.69, 0.46, 0.05, 0.06, 0.08, 0.2, 'rim'); R.box(0.44, 0.44, 0.65, 0.12, 0.12, 0.08, 'gold'); }],
  age_card_fotocopias: ['#3b5b9a', R => { const c = R.box(0.24, 0.28, 0, 0.5, 0.42, 0.36, 'white'); R.face(c, 'y', 0.1, 0.15, 0.9, 0.35, 'dark'); R.face(c, 'top', 0.12, 0.15, 0.88, 0.85, '#4cc9f0'); for (let i = 0; i < 3; i++) R.box(0.72, 0.36 + i * 0.02, 0.1 + i * 0.05, 0.22, 0.28, 0.03, 'paper'); R.box(0.24, 0.24, 0.36, 0.5, 0.06, 0.16, 'metal'); }],
  age_card_aguas_locas: ['#ff4fa3', R => { const c = R.box(0.34, 0.34, 0, 0.32, 0.32, 0.5, 'tarp'); R.face(c, 'y', 0, 0.85, 1, 1, 'white'); R.box(0.48, 0.44, 0.5, 0.03, 0.03, 0.22, 'white'); R.box(0.38, 0.38, 0.5, 0.1, 0.1, 0.06, 'pineapple'); R.box(0.55, 0.36, 0.5, 0.08, 0.08, 0.05, 'plant'); }],
  age_card_vales: ['#3f9e4f', R => { const b = R.box(0.28, 0.3, 0, 0.44, 0.4, 0.42, '#d8b878'); R.face(b, 'y', 0.12, 0.2, 0.88, 0.62, 'white'); R.text(b, 'y', 'VALE', 0.5, 0.42, 4.6, 'tarp'); R.box(0.34, 0.36, 0.42, 0.12, 0.12, 0.2, 'trompo'); R.box(0.5, 0.4, 0.42, 0.08, 0.08, 0.26, 'plant'); R.box(0.6, 0.38, 0.42, 0.08, 0.14, 0.12, 'gold'); }],
  age_card_horas_extra: ['#24305e', R => { const d = R.box(0.18, 0.3, 0.2, 0.64, 0.42, 0.05, 'wood'); R.box(0.22, 0.34, 0, 0.05, 0.05, 0.2, 'metal'); R.box(0.74, 0.64, 0, 0.05, 0.05, 0.2, 'metal'); const m = R.box(0.3, 0.38, 0.25, 0.32, 0.06, 0.26, 'dark'); R.face(m, 'y', 0.08, 0.1, 0.92, 0.9, 'screen'); R.box(0.68, 0.52, 0.25, 0.09, 0.09, 0.11, 'tarp'); R.glow(0.5, 0.5, 0.5, 16, 'rgba(120,200,255,.5)'); }],
  age_card_renta_congelada: ['#4cc9f0', R => { R.box(0.25, 0.3, 0, 0.45, 0.45, 0.35, '#bfe6f5'); R.box(0.22, 0.27, 0.35, 0.51, 0.51, 0.08, 'white'); for (let i = 0; i < 4; i++) R.box(0.26 + i * 0.13, 0.76, 0.35 - 0.08 - (i % 2) * 0.06, 0.05, 0.03, 0.1 + (i % 2) * 0.06, 'white'); R.box(0.42, 0.74, 0, 0.12, 0.03, 0.2, '#3b5b9a'); }],
  age_card_caseta: ['#9b4dff', R => { const b = R.box(0.2, 0.34, 0, 0.3, 0.3, 0.46, 'white'); R.face(b, 'y', 0.15, 0.45, 0.85, 0.85, 'window'); R.face(b, 'x', 0.15, 0.45, 0.85, 0.85, 'window'); R.box(0.17, 0.31, 0.46, 0.36, 0.36, 0.05, 'tarp'); const p = R.box(0.5, 0.7, 0.2, 0.44, 0.04, 0.06, 'white'); for (let i = 0; i < 3; i++) R.face(p, 'y', 0.05 + i * 0.33, 0, 0.2 + i * 0.33, 1, 'tarp'); R.box(0.48, 0.68, 0, 0.07, 0.07, 0.28, 'metal'); }],
  event_hora_pico: ['#ff4fa3', R => { taxiIcon(R); }],
  event_quincena: ['#3f9e4f', R => { for (let i = 0; i < 4; i++) R.box(0.3 + (i % 2) * 0.02, 0.3, i * 0.1, 0.4, 0.4, 0.08, 'gold'); R.box(0.6, 0.2, 0, 0.2, 0.2, 0.06, 'gold'); }],
  event_se_fue_la_luz: ['#24305e', R => { R.box(0.38, 0.38, 0, 0.24, 0.24, 0.3, 'cream'); R.box(0.47, 0.47, 0.3, 0.06, 0.06, 0.08, 'gold'); R.glow(0.5, 0.5, 0.5, 18, 'rgba(255,200,90,.6)'); R.box(0.3, 0.3, 0, 0.4, 0.4, 0.03, 'metal'); }],
  event_marcha: ['#9b4dff', R => { R.box(0.5, 0.5, 0, 0.05, 0.05, 0.6, 'wood'); const sg = R.box(0.25, 0.52, 0.45, 0.55, 0.04, 0.32, 'paper'); R.face(sg, 'y', 0.1, 0.55, 0.9, 0.8, '#9b4dff'); R.face(sg, 'y', 0.1, 0.2, 0.7, 0.4, 'dark'); }],
  event_lluvia: ['#3b5b9a', R => { R.box(0.25, 0.3, 0.45, 0.5, 0.4, 0.18, 'white'); R.box(0.35, 0.35, 0.6, 0.3, 0.3, 0.12, 'white'); for (let i = 0; i < 4; i++) R.box(0.3 + i * 0.12, 0.45, 0.05 + (i % 2) * 0.12, 0.03, 0.03, 0.14, 'water'); }],
  event_aguas_locas: ['#ff4fa3', R => { const c = R.box(0.34, 0.34, 0, 0.32, 0.32, 0.5, 'tarp'); R.face(c, 'y', 0, 0.85, 1, 1, 'white'); R.box(0.48, 0.44, 0.5, 0.03, 0.03, 0.22, 'white'); R.box(0.38, 0.38, 0.5, 0.1, 0.1, 0.06, 'pineapple'); R.box(0.55, 0.36, 0.5, 0.08, 0.08, 0.05, 'plant'); }],
  event_subio_la_renta: ['#c0392b', R => { R.box(0.25, 0.3, 0, 0.45, 0.45, 0.35, 'ochre'); R.box(0.22, 0.27, 0.35, 0.51, 0.51, 0.06, 'stone'); arrowUp(R, 0.72, 0.4); }],
  event_tianguis: ['#ff4fa3', R => { R.box(0.25, 0.3, 0, 0.5, 0.35, 0.25, 'white'); R.box(0.27, 0.32, 0.25, 0.04, 0.04, 0.3, 'metal'); R.box(0.69, 0.61, 0.25, 0.04, 0.04, 0.3, 'metal'); R.box(0.18, 0.22, 0.55, 0.64, 0.5, 0.05, 'tarp'); R.box(0.3, 0.38, 0.25, 0.12, 0.12, 0.08, 'trompo'); R.box(0.5, 0.4, 0.25, 0.12, 0.12, 0.08, 'plant'); }],
  event_obra_eterna: ['#ff7a2a', R => { barricade(R); }],
  event_simulacro: ['#c0392b', R => { R.box(0.3, 0.3, 0, 0.4, 0.4, 0.12, 'metal'); const s = R.box(0.36, 0.36, 0.12, 0.28, 0.28, 0.3, '#ff3b3b'); R.face(s, 'y', 0.2, 0.4, 0.8, 0.7, 'white'); R.glow(0.5, 0.5, 0.45, 16, 'rgba(255,80,80,.55)'); }],
  event_contingencia: ['#8d8f99', R => { R.box(0.2, 0.3, 0.35, 0.6, 0.35, 0.18, '#a9a39a'); R.box(0.3, 0.35, 0.5, 0.35, 0.3, 0.12, '#bdb7ad'); R.box(0.3, 0.42, 0, 0.45, 0.24, 0.14, 'taxi'); R.box(0.4, 0.44, 0.14, 0.22, 0.2, 0.1, 'white'); }],
  event_partido: ['#3f9e4f', R => { const b = R.box(0.32, 0.32, 0, 0.36, 0.36, 0.36, 'white'); R.face(b, 'y', 0.35, 0.35, 0.65, 0.65, 'dark'); R.face(b, 'x', 0.35, 0.35, 0.65, 0.65, 'dark'); R.face(b, 'top', 0.35, 0.35, 0.65, 0.65, 'dark'); }],
  event_se_fue_el_agua: ['#4cc9f0', R => { tinaco(R, 0.35, 0.35, 0); R.box(0.3, 0.3, 0, 0.4, 0.4, 0.02, 'metal'); R.box(0.68, 0.55, 0.05, 0.08, 0.08, 0.1, 'water'); }],
  event_puente: ['#f0b44c', R => { R.box(0.15, 0.4, 0, 0.12, 0.2, 0.35, 'stone'); R.box(0.73, 0.4, 0, 0.12, 0.2, 0.35, 'stone'); R.box(0.12, 0.38, 0.35, 0.76, 0.24, 0.08, 'stone'); R.box(0.4, 0.42, 0.43, 0.2, 0.16, 0.12, 'tarp'); }]
};
function taxiIcon(R) { R.box(0.2, 0.32, 0.04, 0.6, 0.36, 0.18, 'taxi'); const c = R.box(0.34, 0.35, 0.22, 0.32, 0.3, 0.14, 'white'); R.face(c, 'y', 0.1, 0.2, 0.9, 0.85, 'window'); R.box(0.26, 0.66, 0, 0.12, 0.03, 0.09, 'dark'); R.box(0.62, 0.66, 0, 0.12, 0.03, 0.09, 'dark'); }
function arrowUp(R, x, y) { R.box(x - 0.04, y - 0.04, 0, 0.08, 0.08, 0.45, '#c0392b'); R.box(x - 0.1, y - 0.1, 0.45, 0.2, 0.2, 0.06, '#c0392b'); R.box(x - 0.06, y - 0.06, 0.51, 0.12, 0.12, 0.06, '#c0392b'); R.box(x - 0.02, y - 0.02, 0.57, 0.04, 0.04, 0.05, '#c0392b'); }
function icon(color, fn) {
  const W = 128, c = freshCanvas(W, W), x = c.getContext('2d');
  x.fillStyle = mix(color, '#1d1530', 0.35); x.beginPath(); x.arc(W / 2, W / 2 + 3, 58, 0, 7); x.fill();
  const g = x.createRadialGradient(W / 2 - 18, W / 2 - 22, 6, W / 2, W / 2, 60); g.addColorStop(0, mix(color, '#ffffff', 0.45)); g.addColorStop(1, color);
  x.fillStyle = g; x.beginPath(); x.arc(W / 2, W / 2, 56, 0, 7); x.fill(); x.strokeStyle = 'rgba(255,255,255,.75)'; x.lineWidth = 3; x.beginPath(); x.arc(W / 2, W / 2, 52, 0, 7); x.stroke();
  const shot = fitted(s => shoot(s, R => fn(R), 0.5, 0.5), 3.4, 82, 74);
  const b = bbox(shot.canvas), cxp = (b[0] + b[2]) / 2, cyp = (b[1] + b[3]) / 2;
  x.drawImage(shot.canvas, W / 2 - cxp, W / 2 + 2 - cyp);
  return { png: c.toDataURL('image/png'), canvas: [W, W], pivot: [32, 32] };
}
const STAGE_SKY = [['#ffd9a8', '#ff9a8a'], ['#bfe6ff', '#fff3dc'], ['#a8d8ff', '#e8f4ff'], ['#3a2458', '#ff7a6a']];
function stageLot(R, st) {
  if (st === 1) { const b = R.box(0.4, 0.4, 0, 2.2, 2.2, 1.6, 'ochre'); wins(R, b, {}); R.box(0.34, 0.34, 1.6, 2.32, 2.32, 0.08, 'stone');
    const room = R.box(1.3, 0.6, 1.68, 0.9, 0.8, 0.6, 'cream'); R.face(room, 'y', 0.35, 0, 0.65, 0.8, 'brown'); R.face(room, 'x', 0.3, 0.4, 0.7, 0.8, 'window');
    tinaco(R, 0.6, 0.6, 1.68); tinaco(R, 0.6, 1.1, 1.68); R.line([0.6, 2.2, 2.2], [2.3, 2.2, 2.2], 'dark', 0.7); ['tarp', 'water', 'gold', 'white'].forEach((c, i) => R.box(0.8 + i * 0.35, 2.18, 1.95, 0.16, 0.04, 0.24, c)); }
  else if (st === 2) { const b = R.box(0.4, 0.4, 0, 2.2, 2.2, 2.0, 'cantera'); wins(R, b, {}); R.box(0.34, 0.34, 2.0, 2.32, 2.32, 0.1, 'white'); R.box(0.6, 2.6, 0.7, 1.8, 0.14, 0.05, 'white');
    for (let i = 0; i < 4; i++) R.box(0.7 + i * 0.42, 2.62, 0.75, 0.16, 0.1, 0.18, 'plant'); tinaco(R, 0.6, 0.6, 2.1); R.box(1.5, 1.2, 2.1, 0.35, 0.35, 0.3, 'plant'); }
  else if (st === 3) { const b = R.box(0.4, 0.4, 0, 2.2, 2.2, 2.8, '#ece6da'); wins(R, b, { win: '#3d6b8a', lit: true }); const sg = R.box(0.7, 2.6, 1.2, 1.6, 0.04, 0.32, 'dark'); R.face(sg, 'y', 0.06, 0.2, 0.94, 0.8, 'neon');
    R.box(0.34, 0.34, 2.8, 2.32, 2.32, 0.08, 'dark'); R.box(0.7, 0.7, 2.88, 0.8, 0.5, 0.3, 'glass'); R.box(1.7, 0.8, 2.88, 0.3, 0.3, 0.25, 'plant'); }
  else { const b = R.box(0.4, 0.4, 0, 2.2, 2.2, 3.6, '#2f4f66'); wins(R, b, { win: 'glass' }); R.box(0.34, 0.34, 3.6, 2.32, 2.32, 0.1, 'white'); R.box(0.65, 0.65, 3.7, 1.7, 1.1, 0.06, 'pool');
    R.box(2.0, 2.0, 3.7, 0.12, 0.12, 0.4, 'trunk'); R.box(1.82, 1.82, 4.08, 0.46, 0.46, 0.1, 'plant'); R.box(0.7, 2.1, 3.7, 0.45, 0.2, 0.1, 'white'); }
}
function homeStage(st) {
  const W = 960, H = 640, c = freshCanvas(W, H), x = c.getContext('2d'), [top, bot] = STAGE_SKY[st - 1];
  const g = x.createLinearGradient(0, 0, 0, H); g.addColorStop(0, top); g.addColorStop(1, bot); x.fillStyle = g; x.fillRect(0, 0, W, H);
  const r = rng(st * 13); x.fillStyle = st === 4 ? 'rgba(20,12,40,.45)' : 'rgba(80,70,110,.22)';
  for (let i = 0; i < 18; i++) { const w = 30 + r() * 50, h = 60 + r() * 160, xx = i * 56 - 20; x.fillRect(xx, H * 0.62 - h, w, h); }
  const shot = shoot(2.15, R => { R.box(-0.6, -0.6, -0.4, 4.2, 4.2, 0.4, 'board'); for (let i = -1; i < 4; i++) for (let j = -1; j < 4; j++) R.poly([[i, j, 0], [i + 1, j, 0], [i + 1, j + 1, 0], [i, j + 1, 0]], (i < 0 || j < 0 || i > 2 || j > 2) ? R.col('street') : ((i + j) % 2 ? QUIET.plaza : QUIET.sidewalk), 'rgba(20,10,40,.14)');
    R.shadow(1.5, 1.5, 1.6, 0.22); stageLot(R, st); jacaranda(R, 3.3, 0.6, 0.9); if (st >= 2) jacaranda(R, 0.4, 3.3, 0.8); }, 1.5, 1.5);
  x.drawImage(shot.canvas, W / 2 - shot.ground[0], H * 0.66 - shot.ground[1]);
  return { png: c.toDataURL('image/png'), canvas: [W, H], pivot: [240, 160] };
}
function tamaleCart(R) { R.shadow(0.5, 0.5, 0.5, 0.2); const c = R.box(0.2, 0.3, 0.1, 0.55, 0.4, 0.3, 'lona'); R.face(c, 'y', 0.1, 0.3, 0.9, 0.7, 'white');
  R.box(0.15, 0.68, 0, 0.14, 0.04, 0.14, 'dark'); R.box(0.66, 0.68, 0, 0.14, 0.04, 0.14, 'dark'); R.box(0.3, 0.38, 0.4, 0.3, 0.26, 0.32, 'metal'); R.box(0.28, 0.36, 0.72, 0.34, 0.3, 0.05, 'rim'); steam(R, 0.45, 0.5, 0.8, 0.3, 3); R.box(0.75, 0.42, 0.3, 0.2, 0.04, 0.04, 'wood'); }

/* ---------- Hora Pico's surprise actors ---------- */
function gasTruck(R) { R.shadow(0.4, 0.5, 1.0, 0.22); const cab = R.box(0.62, 0.28, 0.1, 0.38, 0.44, 0.42, '#f0f0ea'); R.face(cab, 'x', 0.15, 0.45, 0.85, 0.85, 'window'); R.face(cab, 'y', 0.5, 0.45, 0.95, 0.85, 'window');
  R.box(-0.5, 0.26, 0.1, 1.12, 0.48, 0.12, '#e8e2d4'); for (let i = 0; i < 4; i++) for (let j = 0; j < 2; j++) { R.box(-0.45 + i * 0.26, 0.3 + j * 0.22, 0.22, 0.18, 0.18, 0.42, '#9aa3b5'); R.box(-0.43 + i * 0.26, 0.32 + j * 0.22, 0.64, 0.14, 0.14, 0.04, '#ff7a2a'); }
  const sg = R.box(-0.5, 0.74, 0.22, 1.0, 0.02, 0.16, '#ff7a2a'); R.text(sg, 'y', 'GAS', 0.5, 0.5, 6, 'white'); R.box(0.72, 0.42, 0.52, 0.14, 0.14, 0.08, 'dark'); R.box(0.76, 0.44, 0.6, 0.16, 0.1, 0.08, 'metal');
  [-0.35, 0.5, 0.8].forEach(x => R.box(x, 0.74, 0, 0.2, 0.05, 0.2, 'tire')); }
function tamaleroBike(R, t) { R.shadow(0.5, 0.5, 0.6, 0.2); wheel(R, 0.14, 0.48, 0, 0.15, t); R.box(0.2, 0.47, 0.17, 0.52, 0.03, 0.035, '#2c2c36'); R.box(0.5, 0.44, 0.37, 0.14, 0.1, 0.03, 'dark');
  R.box(-0.2, 0.3, 0.12, 0.34, 0.34, 0.32, 'metal'); R.box(-0.22, 0.28, 0.44, 0.38, 0.38, 0.04, 'rim'); steam(R, -0.03, 0.47, 0.5, t, 3); R.box(-0.18, 0.68, 0.25, 0.3, 0.04, 0.12, '#e8e2d4');
  person(R, 0.45, 0.5, 0.22, '#c0392b', { seated: true, hat: 'cap', hatc: '#e8e2d4', skin: 'skin3', mustache: true, armR: 'fwd', armL: 'fwd' }, t); wheel(R, 0.8, 0.48, 0, 0.15, t); R.box(0.68, 0.35, 0.42, 0.03, 0.3, 0.03, 'metal'); R.box(0.72, 0.42, 0.48, 0.08, 0.12, 0.1, 'dark'); }
function peseroBus(R) { R.shadow(0.3, 0.5, 1.2, 0.22); const body = R.box(-0.6, 0.22, 0.12, 1.5, 0.56, 0.32, '#3f9e4f'); const top = R.box(-0.6, 0.22, 0.44, 1.5, 0.56, 0.3, '#f4f1ea');
  for (let i = 0; i < 5; i++) R.face(top, 'y', 0.06 + i * 0.18, 0.25, 0.18 + i * 0.18, 0.85, 'window'); R.face(top, 'x', 0.15, 0.3, 0.85, 0.85, 'window'); R.face(body, 'y', 0, 0.7, 1, 0.82, '#2a6b35');
  const rb = R.box(-0.2, 0.32, 0.74, 0.7, 0.08, 0.18, '#ffd23f'); R.text(rb, 'y', 'ROMA · METRO', 0.5, 0.5, 4.5, 'dark'); R.box(0.86, 0.3, 0.2, 0.04, 0.4, 0.08, 'lit');
  [-0.45, 0.6].forEach(x => R.box(x, 0.76, 0, 0.24, 0.05, 0.24, 'tire')); }
A.actor_gas = { f: 'regios', draw(R, tr, cx, cy, team, t) { gasTruck(R); } };
A.actor_tamalero = { f: 'regios', draw(R, tr, cx, cy, team, t) { tamaleroBike(R, t); } };
A.actor_pesero = { f: 'regios', draw(R, tr, cx, cy, team, t) { peseroBus(R); } };
A.actor_perro = { f: 'regios', draw(R, tr, cx, cy, team, t) { CR.firulais.draw(R, 0.5, 0.5, t); } };
// 96x96 frames (2x: 192), pivot on the ground point; two driving frames per view.
function pocketActor(key, view) {
  const times = [0.05, 0.17], make = (s, t) => shoot(s, (R, ctx, ox, oy) => drawTurned(ctx, ST, ox, oy, view, key, 1, t, 0.5, {}), 0.5, 0.5);
  let s = key === 'actor_perro' ? 2.6 : 1.7; for (const t of times) { const sh = make(s, t), b = bbox(sh.canvas), g = sh.ground; s *= Math.min(1, 92 / Math.max(g[0] - b[0], b[2] - g[0]), 168 / (g[1] - b[1])); }
  return { png: strip(times.map(t => crop(make(s, t), 192, 192, 96, 176))).toDataURL('image/png'), canvas: [192, 192], pivot: [48, 88] };
}

/* ---------- Hora Pico landmarks: one per map, on a 2x2 lot (parody street names stay; places are real) ---------- */
function palm(R, x, y, h) { R.box(x - 0.04, y - 0.04, 0, 0.08, 0.08, h, 'trunk'); [[-0.22, 0], [0.06, 0], [-0.08, -0.16], [-0.08, 0.12]].forEach(d => R.box(x + d[0], y + d[1] - 0.04, h, 0.18, 0.12, 0.05, 'plant')); }
const LANDMARKS = {
  roma(R) { // the camellón on Álvaro Obregón: grass strip, benches, a bronze sculpture
    const g = R.box(0.2, 0.55, 0, 1.6, 0.9, 0.08, '#7fb866'); R.face(g, 'top', 0, 0, 1, 0.06, 'stone'); R.face(g, 'top', 0, 0.94, 1, 1, 'stone');
    [0.4, 1.3].forEach(x => { R.box(x, 0.62, 0.08, 0.36, 0.12, 0.06, 'wood'); R.box(x, 0.62, 0.14, 0.36, 0.04, 0.12, 'wood'); });
    R.box(0.9, 0.9, 0.08, 0.24, 0.24, 0.3, 'stone'); R.box(0.95, 0.95, 0.38, 0.14, 0.14, 0.36, 'bronze'); R.box(0.92, 0.98, 0.6, 0.2, 0.08, 0.06, 'bronze'); jacaranda(R, 1.6, 1.1, 0.7); },
  condesa(R) { // Parque México's clock tower
    R.box(0.4, 0.4, 0, 1.2, 1.2, 0.08, '#7fb866'); R.box(0.75, 0.75, 0.08, 0.5, 0.5, 0.12, 'stone'); const t = R.box(0.82, 0.82, 0.2, 0.36, 0.36, 1.3, '#e9dcc8');
    for (const f of ['y', 'x']) { R.face(t, f, 0.18, 0.78, 0.82, 0.96, 'white'); R.face(t, f, 0.45, 0.86, 0.55, 0.93, 'dark'); R.face(t, f, 0.3, 0.1, 0.7, 0.6, '#d8c9ae'); }
    R.box(0.78, 0.78, 1.5, 0.44, 0.44, 0.08, '#ec9a8a'); R.box(0.86, 0.86, 1.58, 0.28, 0.28, 0.14, '#ec9a8a'); jacaranda(R, 0.45, 1.5, 0.7); jacaranda(R, 1.55, 0.5, 0.65); },
  doctores(R) { // a lucha arena (generic, no brand)
    const b = R.box(0.25, 0.3, 0, 1.5, 1.4, 1.1, '#c9c3b8'); wins(R, b, { skipGround: true });
    const sg = R.box(0.45, 1.7, 0.45, 1.1, 0.04, 0.5, '#c0392b'); R.face(sg, 'y', 0.36, 0.15, 0.64, 0.85, '#1d1530'); R.face(sg, 'y', 0.41, 0.45, 0.48, 0.62, 'white'); R.face(sg, 'y', 0.52, 0.45, 0.59, 0.62, 'white'); R.face(sg, 'y', 0.46, 0.7, 0.54, 0.82, 'gold');
    R.text(sg, 'y', 'LUCHA', 0.18, 0.5, 4, 'white'); R.box(0.2, 0.25, 1.1, 1.6, 1.5, 0.08, 'stone'); },
  narvarte(R) { // a taco stand under a pink tarp, stools, a parked car
    R.box(-0.04, 0, 0, 0.01, 0.01, 0.01, 'dark'); SITES.comida(R); R.box(1.0, 1.1, 0.04, 0.8, 0.42, 0.2, '#8fa3c9'); R.box(1.15, 1.14, 0.24, 0.42, 0.34, 0.14, 'window'); R.box(1.05, 1.5, 0, 0.16, 0.04, 0.1, 'tire'); R.box(1.55, 1.5, 0, 0.16, 0.04, 0.1, 'tire'); },
  tepito(R) { // wall-to-wall tianguis tarps
    for (let i = 0; i < 3; i++) { const x = 0.15 + i * 0.6; R.box(x, 0.6, 0, 0.5, 0.7, 0.28, i % 2 ? 'cream' : 'white'); [['tarp', 0.05], ['lona', 0.25], ['gold', 0.42]].forEach(([c, dx]) => R.box(x + dx, 0.7, 0.28, 0.12, 0.12, 0.1, c)); R.box(x - 0.05, 0.52, 0.72, 0.6, 0.86, 0.04, i === 1 ? 'lona' : 'tarp'); R.box(x - 0.03, 0.55, 0.28, 0.03, 0.03, 0.44, 'metal'); R.box(x + 0.5, 1.33, 0.28, 0.03, 0.03, 0.44, 'metal'); } },
  polanco(R) { // luxury shop fronts, palms and valet cones
    const b = R.box(0.25, 0.25, 0, 1.4, 1.2, 1.0, '#2f2f3a'); R.face(b, 'y', 0.08, 0.05, 0.92, 0.75, 'glass'); R.face(b, 'y', 0, 0.82, 1, 0.9, 'gold'); R.face(b, 'x', 0.1, 0.05, 0.9, 0.75, 'glass');
    R.box(0.2, 0.2, 1.0, 1.5, 1.3, 0.06, 'gold'); palm(R, 1.75, 1.6, 0.9); palm(R, 0.3, 1.7, 0.8); [[1.0, 1.65], [1.25, 1.7]].forEach(([x, y]) => { R.box(x, y, 0, 0.1, 0.1, 0.03, '#ff7a2a'); R.box(x + 0.02, y + 0.02, 0.03, 0.06, 0.06, 0.12, '#ff7a2a'); R.box(x + 0.02, y + 0.02, 0.08, 0.06, 0.06, 0.02, 'white'); }); },
  santa_maria(R) { // the Kiosco Morisco
    R.box(0.3, 0.3, 0, 1.4, 1.4, 0.14, 'stone'); R.box(0.4, 0.4, 0.14, 1.2, 1.2, 0.06, '#c0392b');
    for (let i = 0; i < 8; i++) { const a = i * Math.PI / 4; R.box(1.0 + Math.cos(a) * 0.5 - 0.04, 1.0 + Math.sin(a) * 0.5 - 0.04, 0.2, 0.08, 0.08, 0.6, '#e9dcc8'); }
    R.box(0.45, 0.45, 0.8, 1.1, 1.1, 0.08, '#c0392b'); R.box(0.55, 0.55, 0.88, 0.9, 0.9, 0.12, 'gold'); R.box(0.68, 0.68, 1.0, 0.64, 0.64, 0.14, 'gold'); R.box(0.82, 0.82, 1.14, 0.36, 0.36, 0.12, 'gold'); R.box(0.95, 0.95, 1.26, 0.1, 0.1, 0.2, 'gold'); },
  santa_fe(R) { // glass towers and a crane
    const a = R.box(0.25, 0.3, 0, 0.7, 0.7, 2.6, '#2f4f66'); wins(R, a, { win: 'glass' }); const b = R.box(1.05, 0.9, 0, 0.6, 0.6, 1.8, '#3f6b82'); wins(R, b, { win: 'glass' });
    R.box(1.5, 0.3, 0, 0.08, 0.08, 2.4, 'gold'); R.box(1.0, 0.3, 2.36, 1.1, 0.08, 0.08, 'gold'); R.line([1.2, 0.34, 2.36], [1.2, 0.34, 1.6], 'dark', 0.8); R.box(1.15, 0.3, 1.5, 0.1, 0.1, 0.1, 'metal'); }
};
function pocketSpec() {
  const out = [];
  for (const arch of ARCHS) for (const color of Object.keys(TEAMS)) for (let tier = 1; tier <= 3; tier++)
    out.push(Object.assign({ id: `mq_unit_canon_${arch}_${color}` + (tier > 1 ? `_t${tier}` : ''), category: 'unit', frames: FRAMES, faces: 'right' }, pocketUnit(arch, color, tier)));
  for (const arch of CLUB_ARCHS) for (const color of Object.keys(TEAMS)) for (let tier = 1; tier <= 3; tier++)
    out.push(Object.assign({ id: `mq_unit_canon_${arch}_${color}` + (tier > 1 ? `_t${tier}` : ''), category: 'unit', frames: FRAMES, faces: 'right' }, pocketUnit(arch, color, tier)));
  for (const [map, fn] of Object.entries(LANDMARKS)) out.push(Object.assign({ id: `mq_landmark_${map}`, category: 'landmark' }, pack([shoot(TILE_S, R => { R.shadow(1, 1, 1.3, 0.2); fn(R); }, 1, 1)])));
  for (const key of ['gas', 'tamalero', 'pesero', 'perro']) for (const [suffix, view] of [['', 3], ['_front', 0], ['_back', 2]])
    out.push(Object.assign({ id: `mq_actor_${key}${suffix}`, category: 'actor', frames: ['drive_a', 'drive_b'], faces: 'right' }, pocketActor('actor_' + key, view)));
  // Hora Pico's crew stand in their club colour and turn to face the street (idle and attack only).
  for (const arch of ['taquero', 'asambleista', 'bicitaxista', 'godin', 'barista']) for (let tier = 1; tier <= 3; tier++) for (const [suffix, view] of [['', 3], ['_front', 0], ['_back', 2]])
    out.push(Object.assign({ id: `mq_unit_canon_${arch}_club` + (tier > 1 ? `_t${tier}` : '') + suffix, category: 'unit', frames: ['idle', 'attack'], faces: 'right' }, pocketUnit(arch, FAC[A[arch].f], tier, view, ['idle', 'attack'])));
  // The gentrifiers wear suits: charcoal with gold trim, so no club colour is lost to the enemy.
  MQ.suit = true;
  for (const arch of ['broker', 'influencer', 'mirrey', 'repartidor']) for (const [suffix, view] of [['', 3], ['_front', 0], ['_back', 2]])
    out.push(Object.assign({ id: `mq_unit_canon_${arch}_suit${suffix}`, category: 'unit', frames: FRAMES, faces: 'right' }, pocketUnit(arch, '#34323f', 1, view)));
  MQ.suit = false;
  // Walkers turn: front (walking down the screen) and back (walking up); right is the strip above, left mirrors it.
  for (const arch of ARCHS) for (const [suffix, view] of [['front', 0], ['back', 2]])
    out.push(Object.assign({ id: `mq_unit_canon_${arch}_red_${suffix}`, category: 'unit', frames: FRAMES, faces: 'right' }, pocketUnit(arch, 'red', 1, view)));
  for (const arch of [...ARCHS, 'casero', 'desarrollador']) out.push(Object.assign({ id: `mq_card_${arch}`, category: 'card' }, card(arch)));
  for (const [id, [color, fn]] of Object.entries(ICONS)) out.push(Object.assign({ id: 'mq_' + id, category: 'icon' }, icon(color, fn)));
  for (let st = 1; st <= 4; st++) out.push(Object.assign({ id: `mq_stage_${st}`, category: 'stage' }, homeStage(st)));
  out.push(Object.assign({ id: 'mq_prop_gold_cart', category: 'prop' }, pack([shoot(TILE_S * 1.1, tamaleCart, 0.5, 0.5)])));
  // Bichos del barrio (Pocket's own critters): idle, two steps, and their move (the tlacuache plays dead).
  for (const k of ['palomas', 'tlacuache', 'ardilla', 'xolo', 'ajolote']) out.push(Object.assign({ id: `mq_bicho_${k}`, category: 'bicho', frames: ['idle', 'walk_a', 'walk_b', 'act'], faces: 'right' },
    pack([0, 0.098, 0.29, k === 'tlacuache' ? 4.2 : 0.5].map(t => shoot(TILE_S * 1.25, R => CR[k].draw(R, 0.5, 0.5, t), 0.5, 0.5)))));
  return out;
}
