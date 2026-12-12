// Ilustrado CDMX (owner call 2026-12-11, Hora Pico art audit, direction A): the cast drawn as flat
// cartoon parts with a thick ink line, big faces and props you can read at phone size. Each
// character is layered SVG; a pose moves the parts (cut-out animation): legs swing round the hip,
// arms round the shoulder, the head bobs. render.html rasterises every pose at 3x.
//
// Coordinates: a 100 x 140 box, feet on y = 134, centred on x = 50.

const INK = '#2b1b17';
const O = `stroke="${INK}" stroke-width="3" stroke-linejoin="round" stroke-linecap="round"`;
const O2 = `stroke="${INK}" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"`;
const LNF = `stroke="${INK}" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"`;
const LN = `fill="none" stroke="${INK}" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"`;
const CLUB = { regios: '#3d7bff', poblanos: '#ff4f45', oaxaquenos: '#9b4dff', veracruzanos: '#12b5a5' };
const SUIT = '#34323f', SUIT_LIGHT = '#4a4757', GOLD = '#ffcf3a';
const SKIN = { a: '#e8b48f', b: '#c98e62', c: '#b87650', d: '#8a5a3b', e: '#f3d2b8', f: '#f1c7a3' };

const rad = d => d * Math.PI / 180;
// A limb from a joint, `len` long, swung `deg` from straight down (positive swings forward, to the right).
function reach(x, y, len, deg) { return [x + Math.sin(rad(deg)) * len, y + Math.cos(rad(deg)) * len]; }
function limb(x, y, deg, len, fill, w) {
  const [hx, hy] = reach(x, y, len, deg); const bx = x + Math.sin(rad(deg)) * len * 0.5 + Math.cos(rad(deg)) * 4, by = y + Math.cos(rad(deg)) * len * 0.5;
  const d = `M${x} ${y} Q${bx.toFixed(1)} ${by.toFixed(1)} ${hx.toFixed(1)} ${hy.toFixed(1)}`;
  return { svg: `<path d="${d}" fill="none" stroke="${INK}" stroke-width="${w + 4}" stroke-linecap="round"/><path d="${d}" fill="none" stroke="${fill}" stroke-width="${w}" stroke-linecap="round"/>`, hand: [hx, hy] };
}
function leg(hipX, deg, fill, shoe, opt) {
  opt = opt || {};
  const w = opt.w || 12;
  return `<g transform="rotate(${-deg} ${hipX} 104)"><rect ${O} x="${hipX - w / 2}" y="102" width="${w}" height="28" rx="5" fill="${fill}"/>` +
    `<ellipse ${O} cx="${hipX + (opt.toe || 1.5)}" cy="133" rx="${opt.shoeW || 8.5}" ry="4.6" fill="${shoe}"/></g>`;
}
const hand = (x, y, skin) => `<circle ${O} cx="${x.toFixed(1)}" cy="${y.toFixed(1)}" r="5.5" fill="${skin}"/>`;

// Eyes, brows and mouth for a head at (cx, cy); `look` shifts them for a 3/4 view (0 front, 1 right).
function eyes(cx, cy, look, opt) {
  opt = opt || {};
  const dx = look * 5, l = cx - 9 + dx, r = cx + 9 + dx;
  let s = '';
  if (opt.shades === 'round') s += `<circle ${O2} cx="${l}" cy="${cy + 2}" r="7" fill="${opt.lens || '#c66b3d'}"/><circle ${O2} cx="${r}" cy="${cy + 2}" r="7" fill="${opt.lens || '#c66b3d'}"/><path d="M${l + 7} ${cy + 2}H${r - 7}" ${LN}/><circle cx="${l - 2}" cy="${cy}" r="1.8" fill="#fff" opacity=".7"/><circle cx="${r - 2}" cy="${cy}" r="1.8" fill="#fff" opacity=".7"/>`;
  else if (opt.shades === 'aviator') s += `<path ${O2} d="M${l - 9} ${cy - 2}H${r + 9}L${r + 7} ${cy + 6}Q${r} ${cy + 10} ${r - 6} ${cy + 4}H${l + 6}Q${l} ${cy + 10} ${l - 7} ${cy + 6}Z" fill="#2b1b17"/><path d="M${l - 5} ${cy}h6M${r - 3} ${cy}h6" stroke="#8fd3f4" stroke-width="2"/>`;
  else {
    s += `<ellipse cx="${l}" cy="${cy}" rx="3.3" ry="4.2" fill="${INK}"/><ellipse cx="${r}" cy="${cy}" rx="3.3" ry="4.2" fill="${INK}"/><circle cx="${l + 1}" cy="${cy - 1.5}" r="1.2" fill="#fff"/><circle cx="${r + 1}" cy="${cy - 1.5}" r="1.2" fill="#fff"/>`;
    if (opt.brows !== false) s += `<path d="M${l - 6} ${cy - 8} q6 ${opt.angry ? 3 : -4} 11 0M${r - 5} ${cy - 8} q5 ${opt.angry ? 3 : -4} 11 0" ${LN}/>`;
  }
  return s;
}

// The back of a head: ears either side and the hair over the skull, with a lighter crown.
function backHead(x, y, r, skin, hair) {
  return `<circle ${O} cx="${x - r + 1}" cy="${y + 3}" r="5" fill="${skin}"/><circle ${O} cx="${x + r - 1}" cy="${y + 3}" r="5" fill="${skin}"/>` +
    `<circle ${O} cx="${x}" cy="${y}" r="${r}" fill="${hair}"/><path d="M${x - r * 0.5} ${y - r * 0.55} q${r * 0.5} -${r * 0.3} ${r} 0" stroke="#fff" stroke-opacity=".25" stroke-width="3" fill="none" stroke-linecap="round"/>`;
}

/* ============ Taquero (crew, Poblanos red) ============ */
function taquero(view, pose, tier) {
  const club = CLUB.poblanos, skin = SKIN.c, b = pose.bob || 0, look = view === 'front' ? 0 : 1;
  const lean = pose.throw ? 4 : 0;
  let s = `<g transform="rotate(${lean} 50 130)">`;
  if (view === 'back') {
    s += leg(43, pose.step * 16, '#3a3f5e', INK) + leg(57, -pose.step * 16, '#3a3f5e', INK);
    s += `<path ${O} d="M24 112 Q22 76 50 72 Q78 76 76 112 Z" fill="#f6f2ea"/><path d="M33 84 H67" stroke="${club}" stroke-width="3"/>`;
    s += `<path d="M44 84 L50 98 L56 84" fill="none" stroke="#e0d8c8" stroke-width="3"/>`;
    const L = limb(28, 84, -12 - pose.swing * 10, 24, '#f6f2ea', 6), R = limb(72, 84, 12 + pose.swing * 10, 24, '#f6f2ea', 6);
    s += L.svg + hand(...L.hand, skin) + R.svg + hand(...R.hand, skin);
    s += backHead(50, 46 + b, 25, skin, '#3a2a22') + taqueroHat(50, 46 + b, tier, club, true);
    return s + '</g>';
  }
  s += leg(43, pose.step * 16, '#3a3f5e', INK) + leg(57, -pose.step * 16, '#3a3f5e', INK);
  // far arm: holds the paddle down at the side
  const far = limb(27, 84, -14 - pose.swing * 8, 24, '#f6f2ea', 6);
  s += far.svg + `<path d="M${far.hand[0] - 2} ${far.hand[1]} l-6 22" stroke="${INK}" stroke-width="4" stroke-linecap="round"/><rect ${O2} x="${far.hand[0] - 14}" y="${far.hand[1] + 18}" width="12" height="9" rx="2" fill="#c89b6d" transform="rotate(12 ${far.hand[0] - 8} ${far.hand[1] + 22})"/>` + hand(...far.hand, skin);
  s += `<path ${O} d="M24 112 Q22 76 50 72 Q78 76 76 112 Z" fill="#f6f2ea"/>`;
  s += `<path ${O} d="M33 86 H67 V114 Q50 120 33 114 Z" fill="#fff"/>`;
  if (tier >= 3) s += `<path d="M34 87H66V113Q50 118 34 113Z" fill="none" stroke="${GOLD}" stroke-width="2.5"/>`;
  s += `<path d="M38 98 q4 -3 7 1 M54 104 q3 -2 6 1" stroke="#d2413a" stroke-width="2.4" fill="none" stroke-linecap="round"/>`;
  s += `<path ${O} d="M38 74 L50 84 L62 74 L57 70 H43 Z" fill="${tier >= 2 ? GOLD : club}"/>`;
  // near arm: the taco, held up, thrown on attack
  const deg = pose.throw ? 150 : 160 - pose.swing * 6;
  const near = limb(73, 84, deg, 24, '#f6f2ea', 6);
  const [tx, ty] = near.hand;
  s += near.svg;
  s += `<g transform="translate(${(tx - 86).toFixed(1)} ${(ty - 62).toFixed(1)}) rotate(${pose.throw ? 25 : 0} 86 58)"><path ${O} d="M72 58 Q86 40 100 58 Z" fill="#f2c14e"/><path d="M76 56 q4-6 8 0 q4-6 8 0" stroke="#c0392b" stroke-width="3" fill="none"/><circle cx="80" cy="52" r="2" fill="#4caf50"/><circle cx="90" cy="51" r="2" fill="#4caf50"/></g>`;
  s += hand(tx, ty, skin);
  // head
  const hy = 46 + b, hx = 50 + look * 2;
  s += `<circle ${O} cx="${hx}" cy="${hy}" r="25" fill="${skin}"/>`;
  s += `<path ${O} d="M${hx - 24} ${hy - 4} Q${hx - 22} ${hy - 28} ${hx} ${hy - 28} Q${hx + 22} ${hy - 28} ${hx + 24} ${hy - 4} Q${hx + 16} ${hy - 16} ${hx} ${hy - 15} Q${hx - 16} ${hy - 16} ${hx - 24} ${hy - 4}Z" fill="#2b1b17"/>`;
  s += taqueroHat(hx, hy, tier, club, false);
  s += eyes(hx, hy - 1, look, { angry: pose.throw });
  const mx = hx + look * 4;
  s += `<path ${O} d="M${mx - 16} ${hy + 10} Q${mx - 8} ${hy + 4} ${mx} ${hy + 9} Q${mx + 8} ${hy + 4} ${mx + 16} ${hy + 10} Q${mx + 8} ${hy + 14} ${mx} ${hy + 11} Q${mx - 8} ${hy + 14} ${mx - 16} ${hy + 10}Z" fill="#2b1b17"/>`;
  s += pose.throw ? `<ellipse ${O2} cx="${mx}" cy="${hy + 18}" rx="5" ry="4" fill="#7a2f2a"/>` : `<path d="M${mx - 7} ${hy + 15} Q${mx} ${hy + 21} ${mx + 7} ${hy + 15}" ${LNF} fill="#7a2f2a"/>`;
  s += `<circle cx="${hx - 17 + look * 3}" cy="${hy + 7}" r="3.5" fill="#e07a5f" opacity=".45"/><circle cx="${hx + 17 + look * 3}" cy="${hy + 7}" r="3.5" fill="#e07a5f" opacity=".45"/>`;
  return s + '</g>';
}
function taqueroHat(x, y, tier, club, back) {
  if (tier >= 3) // a tall cook's toque, gold-banded
    return `<path ${O} d="M${x - 19} ${y - 14} Q${x - 26} ${y - 34} ${x - 12} ${y - 36} Q${x - 8} ${y - 48} ${x + 4} ${y - 42} Q${x + 18} ${y - 48} ${x + 20} ${y - 34} Q${x + 28} ${y - 26} ${x + 19} ${y - 14}Z" fill="#fff"/><path ${O2} d="M${x - 20} ${y - 18}H${x + 20}V${y - 12}H${x - 20}Z" fill="${GOLD}"/>`;
  return `<path ${O} d="M${x - 20} ${y - 20} Q${x} ${y - 40} ${x + 20} ${y - 20} L${x + 18} ${y - 15} H${x - 18} Z" fill="#fff"/><path d="M${x - 16} ${y - 18} H${x + 16}" stroke="${tier >= 2 ? GOLD : club}" stroke-width="3.5"/>`;
}

/* ============ Airbnb host (gentrifier: charcoal blazer, gold buttons) ============ */
function influencer(view, pose) {
  const skin = SKIN.e, b = pose.bob || 0, look = view === 'front' ? 0 : 1;
  let s = '';
  const suitcase = (x) => `<path ${O} d="M${x - 4} 98 V84 H${x + 10} V98" fill="none"/><rect ${O} x="${x - 9}" y="96" width="24" height="33" rx="5" fill="#f08a9c"/><path d="M${x - 5} 106 H${x + 11} M${x - 5} 115 H${x + 11}" stroke="#fff" stroke-width="2" opacity=".8"/><circle ${O2} cx="${x - 4}" cy="131" r="3.4" fill="${INK}"/><circle ${O2} cx="${x + 10}" cy="131" r="3.4" fill="${INK}"/>`;
  if (view === 'back') {
    s += suitcase(80);
    s += leg(43, pose.step * 18, '#f4ecd8', '#fff') + leg(57, -pose.step * 18, '#f4ecd8', '#fff');
    s += `<path ${O} d="M26 112 Q24 76 50 72 Q76 76 74 112 Z" fill="${SUIT}"/><path d="M50 78V112" stroke="${SUIT_LIGHT}" stroke-width="2"/>`;
    const L = limb(28, 84, -10 - pose.swing * 8, 24, SUIT, 6), R = limb(72, 84, 30, 22, SUIT, 6);
    s += L.svg + hand(...L.hand, skin) + R.svg + hand(...R.hand, skin);
    s += `<path ${O} d="M30 50 Q28 74 36 82 L64 82 Q72 74 70 50 Z" fill="#e7c06b"/>`;
    s += backHead(50, 46 + b, 24, skin, '#e7c06b') + bucketHat(50, 46 + b);
    return s;
  }
  // the suitcase rolls behind, pulled by the far hand
  s += suitcase(14);
  s += leg(43, pose.step * 18, '#f4ecd8', '#fff') + leg(57, -pose.step * 18, '#f4ecd8', '#fff');
  const far = limb(28, 84, -28, 20, SUIT, 6);
  s += far.svg + hand(...far.hand, skin);
  s += `<path ${O} d="M26 112 Q24 76 50 72 Q76 76 74 112 Z" fill="${SUIT}"/>`;
  s += `<path ${O2} d="M43 73 L50 96 L57 73" fill="#f4ecd8"/><path d="M38 76 L46 100 M62 76 L54 100" fill="none" stroke="${SUIT_LIGHT}" stroke-width="2"/>`;
  s += `<circle cx="47" cy="103" r="1.9" fill="${GOLD}"/><circle cx="47" cy="110" r="1.9" fill="${GOLD}"/>`;
  // the near hand holds the phone up for a selfie
  const near = limb(73, 84, 172 - pose.swing * 4, 26, SUIT, 6);
  const [px, py] = near.hand;
  s += near.svg + `<rect ${O} x="${px - 5}" y="${py - 30}" width="16" height="26" rx="3" fill="${INK}"/><rect x="${px - 2}" y="${py - 27}" width="10" height="18" rx="1" fill="#8fd3f4"/>` + hand(px, py, skin);
  const hy = 46 + b, hx = 50 + look * 2;
  s += `<path ${O} d="M${hx - 23} ${hy - 4} Q${hx - 26} ${hy + 20} ${hx - 18} ${hy + 30} L${hx - 12} ${hy + 6}Z" fill="#e7c06b"/><path ${O} d="M${hx + 23} ${hy - 4} Q${hx + 26} ${hy + 20} ${hx + 18} ${hy + 30} L${hx + 12} ${hy + 6}Z" fill="#e7c06b"/>`;
  s += `<circle ${O} cx="${hx}" cy="${hy}" r="24" fill="${skin}"/>`;
  s += bucketHat(hx, hy);
  s += eyes(hx, hy + 1, look, { shades: 'round' });
  const mx = hx + look * 4;
  s += `<path d="M${mx - 7} ${hy + 15} Q${mx} ${hy + 19} ${mx + 7} ${hy + 14}" ${LN}/><path d="M${mx + 7} ${hy + 14} l2 -2" ${LN}/>`;
  s += `<circle cx="${hx - 15 + look * 3}" cy="${hy + 10}" r="3.2" fill="#f08a9c" opacity=".5"/>`;
  return s;
}
function bucketHat(x, y) {
  return `<path ${O} d="M${x - 22} ${y - 10} Q${x - 22} ${y - 34} ${x} ${y - 34} Q${x + 22} ${y - 34} ${x + 22} ${y - 10} Q${x + 34} ${y - 8} ${x + 32} ${y - 3} H${x - 32} Q${x - 34} ${y - 8} ${x - 22} ${y - 10}Z" fill="#efe6cf"/><path d="M${x - 21} ${y - 13} H${x + 21}" stroke="#d9c7a3" stroke-width="3"/>`;
}

/* ============ Mirrey (gentrifier: charcoal blazer, sweater on the shoulders, aviators) ============ */
// bare (slice 31): the aviators have been knocked off, and he's shocked about it.
function mirrey(view, pose, bare) {
  const skin = SKIN.f, b = pose.bob || 0, look = view === 'front' ? 0 : 1;
  let s = '';
  s += leg(43, pose.step * 14, '#e9dcc3', '#8b5a2b', { shoeW: 9.5, toe: 2.5 }) + leg(57, -pose.step * 14, '#e9dcc3', '#8b5a2b', { shoeW: 9.5, toe: 2.5 });
  if (view === 'back') {
    s += `<path ${O} d="M24 112 Q22 76 50 72 Q78 76 76 112 Z" fill="${SUIT}"/><path d="M50 80V112" stroke="${SUIT_LIGHT}" stroke-width="2"/>`;
    s += `<path ${O} d="M22 80 Q50 92 78 80 Q76 72 70 74 Q50 84 30 74 Q24 72 22 80Z" fill="#8fd3f4"/><path ${O} d="M44 86 Q50 92 56 86 L54 100 L46 100Z" fill="#8fd3f4"/>`;
    const L = limb(27, 84, -10 - pose.swing * 8, 24, SUIT, 7), R = limb(73, 84, 10 + pose.swing * 8, 24, SUIT, 7);
    s += L.svg + hand(...L.hand, skin) + R.svg + hand(...R.hand, skin);
    s += backHead(50, 46 + b, 24, skin, '#c7902f') + `<path d="M36 ${34 + b} q14 -8 28 0" stroke="#e8b85a" stroke-width="3" fill="none"/>`;
    s += `<path ${O} d="M30 ${30 + b} Q34 ${8 + b} 58 ${10 + b} Q74 ${14 + b} 70 ${28 + b} Q60 ${18 + b} 44 ${22 + b} Z" fill="#c7902f"/>`;
    return s;
  }
  const far = limb(27, 84, -10 - pose.swing * 8, 24, SUIT, 7);
  s += far.svg + hand(...far.hand, skin);
  s += `<path ${O} d="M24 112 Q22 76 50 72 Q78 76 76 112 Z" fill="${SUIT}"/>`;
  s += `<path ${O} d="M40 74 L50 104 L60 74Z" fill="#f7a8c4"/><path ${O2} d="M40 74 L46 82 L50 76 L54 82 L60 74 L56 70 H44Z" fill="#fff"/>`;
  s += `<path d="M42 86 Q50 96 58 86" fill="none" stroke="${GOLD}" stroke-width="2.4"/><circle cx="50" cy="95" r="2.4" fill="${GOLD}"/>`;
  s += `<path ${O} d="M22 80 Q50 98 78 80 Q76 72 70 74 Q50 88 30 74 Q24 72 22 80Z" fill="#8fd3f4"/><path ${O} d="M40 90 l-4 14 l7 -3Z M60 90 l4 14 l-7 -3Z" fill="#8fd3f4"/>`;
  // near hand flashes the car key fob
  const near = limb(73, 84, 140 + pose.swing * 6, 22, SUIT, 7);
  const [kx, ky] = near.hand;
  s += near.svg + `<rect ${O2} x="${kx + 2}" y="${ky - 16}" width="9" height="14" rx="3" fill="${INK}"/><circle cx="${kx + 6.5}" cy="${ky - 11}" r="2" fill="#e2445c"/><circle ${O2} cx="${kx + 6.5}" cy="${ky - 19}" r="3.2" fill="none"/>` + hand(kx, ky, skin);
  const hy = 46 + b, hx = 50 + look * 2;
  s += `<circle ${O} cx="${hx}" cy="${hy}" r="24" fill="${skin}"/>`;
  s += `<path ${O} d="M${hx - 26} ${hy - 6} Q${hx - 28} ${hy - 32} ${hx + 2} ${hy - 34} Q${hx + 30} ${hy - 34} ${hx + 28} ${hy - 14} Q${hx + 20} ${hy - 24} ${hx + 10} ${hy - 20} Q${hx + 24} ${hy - 18} ${hx + 24} ${hy - 8} Q${hx + 10} ${hy - 22} ${hx - 10} ${hy - 18} Q${hx - 22} ${hy - 16} ${hx - 26} ${hy - 6}Z" fill="#c7902f"/>`;
  s += `<path d="M${hx - 8} ${hy - 30} q12 -4 22 2" stroke="#e8b85a" stroke-width="3" fill="none" stroke-linecap="round"/>`;
  const mx = hx + look * 4;
  if (bare) {
    const dx = look * 5;
    s += `<circle ${O2} cx="${hx - 9 + dx}" cy="${hy}" r="6.5" fill="#fff"/><circle ${O2} cx="${hx + 9 + dx}" cy="${hy}" r="6.5" fill="#fff"/><circle cx="${hx - 8 + dx}" cy="${hy + 1}" r="2.6" fill="${INK}"/><circle cx="${hx + 10 + dx}" cy="${hy + 1}" r="2.6" fill="${INK}"/>`;
    s += `<path d="M${hx - 15 + dx} ${hy - 11} q6 -5 11 -1 M${hx + 4 + dx} ${hy - 12} q6 -4 11 1" ${LN}/>`;
    s += `<ellipse ${O2} cx="${mx + 1}" cy="${hy + 15}" rx="4.5" ry="5.5" fill="#7a2f2a"/>`;
    return s;
  }
  s += eyes(hx, hy, look, { shades: 'aviator' });
  s += `<path d="M${mx - 9} ${hy + 15} Q${mx + 2} ${hy + 19} ${mx + 10} ${hy + 11}" ${LN}/>`;
  return s;
}

/* ============ Shared parts for the rest of the cast (slice 29) ============ */
const TORSO = 'M24 112 Q22 76 50 72 Q78 76 76 112 Z', TORSO_WIDE = 'M17 114 Q15 73 50 69 Q85 73 83 114 Z';
const legs = (pose, k, fill, shoe, opt) => leg(43, pose.step * k, fill, shoe, opt) + leg(57, -pose.step * k, fill, shoe, opt);
const torso = (fill, wide) => `<path ${O} d="${wide ? TORSO_WIDE : TORSO}" fill="${fill}"/>`;
const blush = (hx, hy, look, color) => `<circle cx="${hx - 16 + look * 3}" cy="${hy + 9}" r="3.4" fill="${color || '#e07a5f'}" opacity=".45"/><circle cx="${hx + 16 + look * 3}" cy="${hy + 9}" r="3.4" fill="${color || '#e07a5f'}" opacity=".45"/>`;
// A scalloped cloud (an afro, steam, a bun): n bumps round a circle.
function cloud(cx, cy, r, n, bump, fill, rot) {
  let d = '';
  for (let i = 0; i <= n; i++) {
    const a = rad((rot || 0) + i * 360 / n), m = rad((rot || 0) + (i - 0.5) * 360 / n);
    const x = cx + Math.cos(a) * r, y = cy + Math.sin(a) * r;
    if (i === 0) d += `M${x.toFixed(1)} ${y.toFixed(1)}`;
    else d += `Q${(cx + Math.cos(m) * (r + bump)).toFixed(1)} ${(cy + Math.sin(m) * (r + bump)).toFixed(1)} ${x.toFixed(1)} ${y.toFixed(1)}`;
  }
  return `<path ${O} d="${d}Z" fill="${fill}"/>`;
}
const smile = (mx, my, open) => open ? `<path ${O2} d="M${mx - 7} ${my - 2} Q${mx} ${my - 4} ${mx + 7} ${my - 2} Q${mx + 6} ${my + 8} ${mx} ${my + 8} Q${mx - 6} ${my + 8} ${mx - 7} ${my - 2}Z" fill="#7a2f2a"/>`
  : `<path d="M${mx - 7} ${my} Q${mx} ${my + 6} ${mx + 7} ${my}" ${LN}/>`;
const wheel = (x, y, r, spin, rx) => {
  let spokes = '';
  for (let i = 0; i < 3; i++) { const a = rad(spin + i * 60); spokes += `M${(x - Math.cos(a) * (rx || r) * 0.8).toFixed(1)} ${(y - Math.sin(a) * r * 0.8).toFixed(1)}L${(x + Math.cos(a) * (rx || r) * 0.8).toFixed(1)} ${(y + Math.sin(a) * r * 0.8).toFixed(1)}`; }
  return `<ellipse cx="${x}" cy="${y}" rx="${rx || r}" ry="${r}" fill="none" stroke="${INK}" stroke-width="6"/><ellipse cx="${x}" cy="${y}" rx="${(rx || r) - 3}" ry="${r - 3}" fill="none" stroke="#9aa3ad" stroke-width="1.6"/><path d="${spokes}" stroke="#9aa3ad" stroke-width="1.4"/><circle cx="${x}" cy="${y}" r="2.4" fill="${INK}"/>`;
};

/* ============ Asambleísta de CU (crew, Oaxaqueños purple): megaphone and placard, a march ============ */
const PURPLE = CLUB.oaxaquenos, PURPLE_DARK = '#7433d1';
function megaphone(x, y, deg, tier, shout) {
  const body = tier >= 3 ? GOLD : '#f6f2ea';
  let s = `<g transform="rotate(${deg} ${x} ${y})"><rect ${O2} x="${x - 3}" y="${y}" width="6" height="9" rx="2" fill="${INK}"/>`;
  s += `<path ${O} d="M${x - 9} ${y - 7} L${x + 3} ${y - 7} L${x + 17} ${y - 15} L${x + 17} ${y + 9} L${x + 3} ${y + 1} L${x - 9} ${y + 1} Z" fill="${body}"/><path d="M${x + 3} ${y - 7}V${y + 1}" stroke="${PURPLE}" stroke-width="3"/>`;
  s += `<ellipse ${O2} cx="${x + 17}" cy="${y - 3}" rx="3.5" ry="12" fill="${tier >= 3 ? '#e0a92a' : '#d9d0bf'}"/>`;
  if (shout) s += `<path d="M${x + 22} ${y - 10} q5 7 0 14 M${x + 27} ${y - 15} q8 12 0 24" fill="none" stroke="${PURPLE}" stroke-width="3.4" stroke-linecap="round"/>`;
  return s + '</g>';
}
function placard(x, y, tilt, tier) {
  return `<g transform="rotate(${tilt} ${x} ${y + 40})"><path d="M${x} ${y + 6} V${y + 76}" stroke="${INK}" stroke-width="6" stroke-linecap="round"/><path d="M${x} ${y + 6} V${y + 76}" stroke="#c89b6d" stroke-width="3" stroke-linecap="round"/>` +
    `<rect ${O} x="${x - 18}" y="${y - 22}" width="36" height="30" rx="2" fill="#fffaf0"${tier >= 3 ? ` style="stroke:${GOLD}"` : ''}/>` +
    `<path ${O2} d="M${x - 9} ${y - 5} V${y - 12} L${x} ${y - 19} L${x + 9} ${y - 12} V${y - 5} Z" fill="${PURPLE}"/><path d="M${x} ${y - 6} c-4-3-4-7 0-5 c4-2 4 2 0 5Z" fill="#fff"/>` +
    `<path d="M${x - 13} ${y + 2} H${x + 13}" stroke="${PURPLE}" stroke-width="3" stroke-linecap="round"/></g>`;
}
function asambleista(view, pose, tier) {
  const skin = SKIN.d, hair = '#2b1b17', b = pose.bob || 0, look = view === 'front' ? 0 : 1, band = tier >= 2 ? GOLD : '#fffaf0';
  const march = pose.throw ? 1 : 0;
  let s = legs(pose, 16, '#3a5a8c', '#fffaf0', { shoeW: 9 });
  // far arm: the placard held high (it bounces on attack: the march)
  const far = limb(27, 84, -160, 22, PURPLE, 7);
  s += placard(far.hand[0], 4 + b - march * 5, march ? -9 : -3, tier) + far.svg + hand(...far.hand, skin);
  s += torso(PURPLE);
  if (view === 'back') {
    s += `<path ${O} d="M32 74 Q50 92 68 74 Q60 70 50 70 Q40 70 32 74Z" fill="${PURPLE_DARK}"/>`;
    s += `<path d="M62 76 L38 112" stroke="#e9dcc3" stroke-width="4"/>`;
    const R = limb(73, 84, 18, 24, PURPLE, 7);
    s += R.svg + megaphone(R.hand[0], R.hand[1] - 2, 90, tier, false) + hand(...R.hand, skin);
    s += cloud(50, 38 + b, 30, 11, 6, hair) + `<path ${O} d="M22 ${40 + b} Q50 ${30 + b} 78 ${40 + b} L77 ${47 + b} Q50 ${37 + b} 23 ${47 + b} Z" fill="${band}"/><path ${O2} d="M46 ${40 + b} l-6 14 l8 -3 l4 5 Z" fill="${band}"/>`;
    return s;
  }
  // hoodie: hood behind the neck, pocket, strings, and a tote strap with pins
  s += `<path ${O} d="M30 76 Q38 66 50 70 Q62 66 70 76 Q50 84 30 76Z" fill="${PURPLE_DARK}"/>`;
  s += `<path ${O2} d="M36 100 H64 L60 112 H40 Z" fill="${PURPLE_DARK}"/><path d="M45 78 v10 M55 78 v10" stroke="#fffaf0" stroke-width="2.2" stroke-linecap="round"/>`;
  s += `<path d="M66 76 L36 110" stroke="#e9dcc3" stroke-width="4.5" stroke-linecap="round"/><circle ${O2} cx="58" cy="86" r="3.6" fill="${GOLD}"/><circle ${O2} cx="50" cy="95" r="3.2" fill="#ff7eb6"/>`;
  // near arm: the megaphone, at the mouth on attack
  const near = limb(73, 84, march ? 125 : 150, march ? 18 : 22, PURPLE, 7);
  const hy = 48 + b, hx = 50 + look * 2;
  // the afro behind, the face, the fringe, the bandana
  s += cloud(hx - 2, hy - 8, 31, 12, 6, hair);
  s += `<circle ${O} cx="${hx}" cy="${hy}" r="22" fill="${skin}"/>`;
  s += `<path ${O} d="M${hx - 23} ${hy - 2} Q${hx - 22} ${hy - 24} ${hx} ${hy - 24} Q${hx + 22} ${hy - 24} ${hx + 23} ${hy - 2} Q${hx + 14} ${hy - 13} ${hx + 6} ${hy - 11} Q${hx} ${hy - 17} ${hx - 6} ${hy - 11} Q${hx - 14} ${hy - 13} ${hx - 23} ${hy - 2}Z" fill="${hair}"/>`;
  s += `<path ${O} d="M${hx - 28} ${hy - 12} Q${hx} ${hy - 26} ${hx + 28} ${hy - 12} L${hx + 27} ${hy - 5} Q${hx} ${hy - 19} ${hx - 27} ${hy - 5} Z" fill="${band}"/>`;
  s += `<circle cx="${hx - 21}" cy="${hy + 10}" r="4.2" fill="none" stroke="${GOLD}" stroke-width="2.4"/>`;
  s += eyes(hx, hy + 1, look, { angry: march });
  s += blush(hx, hy + 1, look);
  s += smile(hx + look * 4, hy + 13, march);
  s += near.svg + megaphone(near.hand[0], near.hand[1] - 4, march ? -20 : -40, tier, march) + hand(...near.hand, skin);
  return s;
}

/* ============ Bicitaxista (crew, Veracruzanos teal): rider and cab, rings the bell ============ */
const TEAL = CLUB.veracruzanos, TEAL_DARK = '#0b8a7e';
function canopy(x0, x1, y, tier) {
  let fringe = '';
  for (let x = x0 + 2; x < x1 - 2; x += 8) fringe += `<path ${O2} d="M${x} ${y + 9} q4 8 8 0Z" fill="${tier >= 3 ? GOLD : '#fffaf0'}"/>`;
  return fringe + `<path ${O} d="M${x0} ${y + 10} Q${x0 + 2} ${y - 4} ${(x0 + x1) / 2} ${y - 6} Q${x1 - 2} ${y - 4} ${x1} ${y + 10} Z" fill="${TEAL}"/><path d="M${x0 + 10} ${y + 2} Q${(x0 + x1) / 2} ${y - 6} ${x1 - 10} ${y + 2}" fill="none" stroke="#fffaf0" stroke-width="3"/>`;
}
function bicitaxista(view, pose, tier) {
  const skin = SKIN.b, b = pose.bob || 0, ring = pose.throw ? 1 : 0, cap = tier >= 2 ? GOLD : TEAL, spin = ring ? 35 : 0;
  let s = '';
  if (view === 'side') {
    // side on, the rig is wider than anyone else: drawn at 0.82 so it keeps to its corner
    s += `<g transform="translate(${ring * 3} 0) translate(50 134) scale(0.82) translate(-50 -134)">`;
    // the cab: a rear wheel, the seat box, a canopy on two posts
    s += `<path d="M2 92 V28 M40 92 V28" stroke="${INK}" stroke-width="5"/><path d="M2 92 V28 M40 92 V28" stroke="#c9d1d9" stroke-width="2"/>`;
    s += canopy(-12, 52, 22, tier);
    s += `<path ${O} d="M-6 84 Q-4 72 8 72 H20 Q26 72 26 84 Z" fill="${TEAL_DARK}"/>`;
    s += `<path ${O} d="M-8 84 H46 L42 112 H-4 Z" fill="${TEAL}"/><path d="M-6 96 H44" stroke="#fffaf0" stroke-width="3"/>`;
    s += wheel(16, 120, 14, spin);
    // the bike frame up to the saddle and the bars, the front wheel
    s += `<path d="M44 104 L62 96 L74 116 L94 70 M60 90 H68" fill="none" stroke="${INK}" stroke-width="6" stroke-linecap="round"/><path d="M44 104 L62 96 L74 116 L94 70" fill="none" stroke="${TEAL_DARK}" stroke-width="2.5" stroke-linecap="round"/>`;
    s += wheel(100, 121, 13, spin) + `<path d="M94 70 L100 121" stroke="${INK}" stroke-width="4"/>`;
    // rider: legs on the pedals round the crank
    const crank = [74, 116], a = rad(ring ? 70 : 20);
    const pedal = (k) => [crank[0] + Math.cos(a + k * Math.PI) * 8, crank[1] + Math.sin(a + k * Math.PI) * 8];
    const riderLeg = (foot, near) => { const hip = [64, 92], knee = [(hip[0] + foot[0]) / 2 + 9, (hip[1] + foot[1]) / 2 - 8];
      const d = `M${hip[0]} ${hip[1]} L${knee[0].toFixed(1)} ${knee[1].toFixed(1)} L${foot[0].toFixed(1)} ${foot[1].toFixed(1)}`;
      return `<path d="${d}" fill="none" stroke="${INK}" stroke-width="15" stroke-linejoin="round" stroke-linecap="round"/><path d="${d}" fill="none" stroke="${near ? '#3a5a8c' : '#2f4a75'}" stroke-width="10" stroke-linejoin="round" stroke-linecap="round"/><ellipse ${O2} cx="${(foot[0] + 3).toFixed(1)}" cy="${(foot[1] + 2).toFixed(1)}" rx="7" ry="4" fill="#fffaf0"/>`; };
    s += riderLeg(pedal(1), false) + `<circle cx="${crank[0]}" cy="${crank[1]}" r="3.5" fill="${INK}"/>`;
    s += `<path ${O} d="M54 98 Q50 70 66 62 Q84 60 84 72 L80 98 Z" fill="${TEAL}"/><path d="M60 98 H80" stroke="${TEAL_DARK}" stroke-width="3"/>`;
    s += riderLeg(pedal(0), true);
    s += `<path ${O} d="M60 64 Q70 72 84 66 L86 74 Q72 80 58 72Z" fill="#fffaf0"/><path d="M64 68 l3 6 M72 70 l2 6" stroke="${TEAL}" stroke-width="2"/>`;
    const arm = limb(76, 70, ring ? 96 : 108, 21, skin, 7);
    s += arm.svg + `<path d="M90 70 L98 66" stroke="${INK}" stroke-width="5" stroke-linecap="round"/>` + hand(...arm.hand, skin);
    s += `<circle ${O2} cx="98" cy="62" r="3.6" fill="${GOLD}"/>`;
    if (ring) s += `<path d="M104 54 q5 4 2 10 M108 48 q9 8 3 19" fill="none" stroke="${GOLD}" stroke-width="3" stroke-linecap="round"/><path d="M-14 104 h-6 M-12 92 h-8" stroke="${INK}" stroke-width="2.6" stroke-linecap="round" opacity=".6"/>`;
    // head: a cap on backwards, a grin with a gold tooth
    const hx = 72, hy = 40 + b;
    s += `<circle ${O} cx="${hx}" cy="${hy}" r="21" fill="${skin}"/>`;
    s += `<path ${O} d="M${hx - 22} ${hy - 2} Q${hx - 24} ${hy - 25} ${hx} ${hy - 25} Q${hx + 22} ${hy - 25} ${hx + 21} ${hy - 6} L${hx - 22} ${hy - 4} Z" fill="${cap}"/><path ${O} d="M${hx - 20} ${hy - 6} Q${hx - 34} ${hy - 6} ${hx - 36} ${hy + 1} Q${hx - 26} ${hy + 1} ${hx - 19} ${hy - 1}Z" fill="${cap}"/><circle cx="${hx + 2}" cy="${hy - 24}" r="2.5" fill="${INK}"/>`;
    s += eyes(hx, hy + 2, 1, { angry: ring });
    s += blush(hx, hy + 2, 1);
    s += ring ? smile(hx + 5, hy + 13, true) : `<path ${O2} d="M${hx - 3} ${hy + 12} Q${hx + 5} ${hy + 20} ${hx + 13} ${hy + 11} Z" fill="#fffaf0"/><rect x="${hx + 5}" y="${hy + 12}" width="3.4" height="4" fill="${GOLD}"/>`;
    return s + '</g>';
  }
  if (view === 'front') {
    // riding down the screen: the canopy and cab behind, the front wheel ahead
    s += `<path d="M10 112 V24 M90 112 V24" stroke="${INK}" stroke-width="5"/><path d="M10 112 V24 M90 112 V24" stroke="#c9d1d9" stroke-width="2"/>`;
    s += canopy(-2, 102, 16, tier);
    s += `<path ${O} d="M8 86 H92 L88 112 H12 Z" fill="${TEAL}"/><path d="M10 96 H90" stroke="#fffaf0" stroke-width="3"/>`;
    s += wheel(6, 121, 13, spin, 5) + wheel(94, 121, 13, spin, 5);
    s += `<path d="M42 92 L40 118 M58 92 L60 116" fill="none" stroke="${INK}" stroke-width="15" stroke-linecap="round"/><path d="M42 92 L40 118 M58 92 L60 116" fill="none" stroke="#3a5a8c" stroke-width="10" stroke-linecap="round"/>`;
    s += `<ellipse ${O2} cx="40" cy="120" rx="6" ry="4" fill="#fffaf0"/><ellipse ${O2} cx="60" cy="118" rx="6" ry="4" fill="#fffaf0"/>`;
    s += `<path ${O} d="M30 96 Q28 68 50 64 Q72 68 70 96 Z" fill="${TEAL}"/><path ${O} d="M34 68 Q50 78 66 68 L68 76 Q50 86 32 76Z" fill="#fffaf0"/>`;
    s += wheel(50, 122, 12, spin, 4) + `<path d="M24 76 H76" stroke="${INK}" stroke-width="5" stroke-linecap="round"/><circle ${O2} cx="70" cy="71" r="3.6" fill="${GOLD}"/>`;
    const L = limb(32, 72, -20, 12, skin, 7), R = limb(68, 72, 20, 12, skin, 7);
    s += L.svg + R.svg + hand(26, 76, skin) + hand(74, 76, skin);
    const hx = 50, hy = 40 + b;
    s += `<circle ${O} cx="${hx}" cy="${hy}" r="21" fill="${skin}"/><path ${O} d="M${hx - 21} ${hy - 4} Q${hx - 22} ${hy - 25} ${hx} ${hy - 25} Q${hx + 22} ${hy - 25} ${hx + 21} ${hy - 4} Z" fill="${cap}"/><path d="M${hx - 8} ${hy - 9} H${hx + 8}" stroke="${INK}" stroke-width="3" stroke-linecap="round"/>`;
    s += eyes(hx, hy + 2, 0, { angry: ring }) + blush(hx, hy + 2, 0);
    s += ring ? smile(hx, hy + 13, true) : `<path ${O2} d="M${hx - 8} ${hy + 12} Q${hx} ${hy + 20} ${hx + 8} ${hy + 12} Z" fill="#fffaf0"/><rect x="${hx + 1}" y="${hy + 13}" width="3.4" height="4" fill="${GOLD}"/>`;
    if (ring) s += `<path d="M78 60 q5 4 2 10 M82 54 q9 8 3 19" fill="none" stroke="${GOLD}" stroke-width="3" stroke-linecap="round"/>`;
    return s;
  }
  // back: the cab's back panel, the canopy, the rider's cap (visor first) over the seat
  s += `<path d="M10 112 V24 M90 112 V24" stroke="${INK}" stroke-width="5"/><path d="M10 112 V24 M90 112 V24" stroke="#c9d1d9" stroke-width="2"/>`;
  const hx = 50, hy = 44 + b;
  s += backHead(hx, hy, 20, skin, '#2b1b17') + `<path ${O} d="M${hx - 21} ${hy - 4} Q${hx - 22} ${hy - 24} ${hx} ${hy - 24} Q${hx + 22} ${hy - 24} ${hx + 21} ${hy - 4} Z" fill="${cap}"/><ellipse ${O} cx="${hx}" cy="${hy - 4}" rx="16" ry="4" fill="${cap}"/>`;
  s += canopy(-2, 102, 16, tier);
  s += `<path ${O} d="M6 64 H94 L92 114 H8 Z" fill="${TEAL}"/><path d="M8 78 H92 M8 100 H92" stroke="#fffaf0" stroke-width="3"/><rect ${O2} x="40" y="84" width="20" height="11" rx="2" fill="${GOLD}"/>`;
  s += wheel(6, 121, 13, spin, 5) + wheel(94, 121, 13, spin, 5);
  if (ring) s += `<path d="M98 50 q5 4 2 10 M102 44 q9 8 3 19" fill="none" stroke="${GOLD}" stroke-width="3" stroke-linecap="round"/>`;
  return s;
}

/* ============ Godín de Excel (crew, Poblanos red): laptop under the arm, memos as paper planes ============ */
function paperPlane(x, y, deg) {
  return `<g transform="rotate(${deg} ${x} ${y})"><path ${O2} d="M${x - 14} ${y - 6} L${x + 14} ${y} L${x - 14} ${y + 6} L${x - 8} ${y} Z" fill="#fffaf0"/><path d="M${x - 8} ${y} L${x + 14} ${y}" stroke="${INK}" stroke-width="1.6"/></g>`;
}
function godin(view, pose, tier) {
  const skin = SKIN.a, b = pose.bob || 0, look = view === 'front' ? 0 : 1, tie = tier >= 2 ? GOLD : CLUB.poblanos, shirt = '#cfe3f5', toss = pose.throw ? 1 : 0;
  let s = legs(pose, 16, '#5b6170', INK);
  const laptop = (x, y) => `<g transform="rotate(-8 ${x} ${y})"><rect ${O} x="${x - 15}" y="${y - 10}" width="30" height="20" rx="2" fill="#9aa1b1"/><rect x="${x - 12}" y="${y - 7}" width="24" height="4" fill="#1f8f4e"/><path d="M${x - 12} ${y} h24 M${x - 12} ${y + 4} h24 M${x - 4} ${y - 3} v10 M${x + 4} ${y - 3} v10" stroke="#e8eef4" stroke-width="1.2"/></g>`;
  if (view === 'back') {
    s += torso(shirt) + `<path d="M36 76 Q50 86 64 76" fill="none" stroke="${CLUB.poblanos}" stroke-width="3"/>`;
    const L = limb(27, 84, -8 - pose.swing * 6, 24, shirt, 7), R = limb(73, 84, 12, 24, shirt, 7);
    s += L.svg + hand(...L.hand, skin) + laptop(78, 96) + R.svg + hand(...R.hand, skin);
    s += backHead(50, 46 + b, 23, skin, '#1d1a24') + `<path d="M28 ${48 + b} h-4 M72 ${48 + b} h4" stroke="${INK}" stroke-width="2.4"/>`;
    return s;
  }
  // far arm: the laptop tucked under it
  const far = limb(27, 84, -6, 24, shirt, 7);
  s += laptop(22, 98) + far.svg + hand(...far.hand, skin);
  s += torso(shirt);
  s += `<path ${O2} d="M40 74 L50 82 L60 74 L56 70 H44 Z" fill="#fffaf0"/><path ${O2} d="M47 80 H53 L55 102 L50 108 L45 102 Z" fill="${tie}"/>`;
  s += `<rect ${O2} x="58" y="88" width="11" height="10" fill="${shirt}"/><path d="M61 88 v-5 M65 88 v-4" stroke="#3d7bff" stroke-width="2.4" stroke-linecap="round"/><path d="M63 88 v-6" stroke="${CLUB.poblanos}" stroke-width="2.4" stroke-linecap="round"/>`;
  // the lanyard and the badge (★★★: employee of the month)
  s += `<path d="M42 76 Q38 92 38 100 M58 76 Q50 92 40 100" fill="none" stroke="${tier >= 3 ? GOLD : CLUB.poblanos}" stroke-width="2.4"/><rect ${O2} x="31" y="99" width="14" height="11" rx="1.5" fill="#fffaf0"/><rect x="34" y="102" width="4" height="5" fill="${skin}"/>`;
  if (tier >= 3) s += `<circle ${O2} cx="64" cy="106" r="5" fill="${GOLD}"/><path ${O2} d="M61 110 l-2 8 l4 -2 l2 3 l1 -9Z" fill="${GOLD}"/>`;
  // near arm: a memo folded into a paper plane, thrown on attack
  const near = limb(73, 84, toss ? 110 : 168, toss ? 22 : 24, shirt, 7);
  s += near.svg;
  if (toss) s += paperPlane(near.hand[0] + 8, near.hand[1] - 12, -14) + `<path d="M${near.hand[0] + 2} ${near.hand[1] - 2} h8 M${near.hand[0] + 2} ${near.hand[1] - 9} h6" stroke="${INK}" stroke-width="2" stroke-linecap="round" opacity=".55"/>`;
  else s += paperPlane(near.hand[0] + 4, near.hand[1] - 8, -30);
  s += hand(...near.hand, skin);
  // head: a neat side parting, square glasses, a tired smile
  const hy = 46 + b, hx = 50 + look * 2;
  s += `<circle ${O} cx="${hx}" cy="${hy}" r="23" fill="${skin}"/>`;
  s += `<path ${O} d="M${hx - 24} ${hy - 2} Q${hx - 26} ${hy - 26} ${hx - 2} ${hy - 26} Q${hx + 24} ${hy - 26} ${hx + 24} ${hy - 6} Q${hx + 12} ${hy - 20} ${hx - 8} ${hy - 16} L${hx - 12} ${hy - 22} Q${hx - 18} ${hy - 12} ${hx - 24} ${hy - 2}Z" fill="#1d1a24"/><path d="M${hx + 2} ${hy - 22} q8 -2 14 4" stroke="#fff" stroke-opacity=".35" stroke-width="2.6" fill="none" stroke-linecap="round"/>`;
  s += eyes(hx, hy + 1, look, { brows: false, angry: toss });
  const gl = look * 5, frame = tier >= 3 ? GOLD : INK;
  s += `<rect x="${hx - 17 + gl}" y="${hy - 6}" width="16" height="12" rx="3" fill="#fff" fill-opacity=".18" stroke="${frame}" stroke-width="2.6"/><rect x="${hx + 1 + gl}" y="${hy - 6}" width="16" height="12" rx="3" fill="#fff" fill-opacity=".18" stroke="${frame}" stroke-width="2.6"/><path d="M${hx - 1 + gl} ${hy - 1} h2" stroke="${frame}" stroke-width="2.6"/>`;
  s += blush(hx, hy + 2, look) + smile(hx + look * 4, hy + 13, toss);
  return s;
}

/* ============ Barista (crew, Veracruzanos teal): man bun, beard, a latte that speeds up the neighbours ============ */
function latte(x, y, steam) {
  let s = `<path ${O} d="M${x - 9} ${y - 12} H${x + 9} L${x + 7} ${y + 2} Q${x} ${y + 6} ${x - 7} ${y + 2} Z" fill="#fffaf0"/><ellipse ${O2} cx="${x}" cy="${y - 12}" rx="9" ry="3" fill="#b07a4f"/><path d="M${x} ${y - 11} c-3-2-3-4 0-3 c3-1 3 1 0 3Z" fill="#fffaf0"/><path ${O2} d="M${x + 8} ${y - 8} q6 0 4 6 q-1 3 -5 3" fill="none"/>`;
  if (steam) s += `<path d="M${x - 4} ${y - 18} q-4 -6 0 -11 q4 -5 0 -10 M${x + 4} ${y - 18} q4 -6 0 -11" fill="none" stroke="#fff" stroke-width="3" stroke-linecap="round" opacity=".9"/><path ${O2} d="M${x} ${y - 38} c-6-5-6-11 0-8 c6-3 6 3 0 8Z" fill="#ff7eb6"/>`;
  return s;
}
function barista(view, pose, tier) {
  const skin = SKIN.b, hair = '#4a2f22', b = pose.bob || 0, look = view === 'front' ? 0 : 1, serve = pose.throw ? 1 : 0;
  const strap = tier >= 2 ? GOLD : '#c89b6d', apron = '#8b5a2b';
  let s = legs(pose, 16, '#2f3140', '#c89b6d', { shoeW: 9.5 });
  if (view === 'back') {
    s += torso(TEAL) + `<path d="M40 72 L44 100 M60 72 L56 100" stroke="${strap}" stroke-width="4"/><path ${O2} d="M50 100 q-10 -6 -12 2 q4 6 12 -2 q10 -6 12 2 q-4 6 -12 -2Z" fill="${strap}"/>`;
    const L = limb(27, 84, -10 - pose.swing * 6, 24, skin, 7), R = limb(73, 84, 10 + pose.swing * 6, 24, skin, 7);
    s += L.svg + hand(...L.hand, skin) + R.svg + hand(...R.hand, skin) + `<path ${O2} d="M20 82 q7 -6 14 0 M66 82 q7 -6 14 0" fill="${TEAL}"/>`;
    s += backHead(50, 46 + b, 23, skin, hair) + `<circle ${O} cx="50" cy="${18 + b}" r="9" fill="${hair}"/><path d="M44 ${25 + b} h12" stroke="${strap}" stroke-width="3"/>`;
    return s;
  }
  // far hand: a steel milk jug
  const far = limb(27, 84, -14, 24, skin, 7);
  s += far.svg + `<path ${O} d="M${far.hand[0] - 9} ${far.hand[1] - 2} H${far.hand[0] + 5} L${far.hand[0] + 7} ${far.hand[1] + 16} H${far.hand[0] - 11} Z" fill="#c9d1d9"/><path d="M${far.hand[0] - 9} ${far.hand[1] - 2} l-5 -3" stroke="${INK}" stroke-width="2.6" stroke-linecap="round"/>` + hand(...far.hand, skin);
  s += torso(TEAL) + `<path ${O2} d="M22 82 q6 -8 12 -4 l-2 8 Z" fill="${TEAL_DARK}"/>`;
  // the apron (★★ gold straps, ★★★ gold trim)
  s += `<path d="M40 72 L38 86 M60 72 L62 86" stroke="${strap}" stroke-width="4"/>`;
  s += `<path ${O} d="M36 86 H64 L66 116 Q50 120 34 116 Z" fill="${apron}"/>`;
  if (tier >= 3) s += `<path d="M37 87 H63 L65 115 Q50 119 35 115 Z" fill="none" stroke="${GOLD}" stroke-width="2.4"/>`;
  s += `<rect ${O2} x="42" y="96" width="14" height="9" rx="1.5" fill="#a06b3c"/><path d="M52 96 v-6" stroke="${INK}" stroke-width="2.2" stroke-linecap="round"/>`;
  // near hand: the latte, raised with a heart on attack
  // (raised, it's drawn over the head so the cup stays clear of the bun)
  const near = limb(73, 84, serve ? 150 : 140, serve ? 28 : 24, skin, 7);
  const arm = near.svg + `<path ${O2} d="M70 80 q6 -8 12 -2 l-3 8 Z" fill="${TEAL_DARK}"/>` + latte(near.hand[0] + 2, near.hand[1] - 6, serve) + hand(...near.hand, skin);
  if (!serve) s += arm;
  // head: man bun, full beard, a calm smile
  const hy = 46 + b, hx = 50 + look * 2;
  s += `<circle ${O} cx="${hx - 2}" cy="${hy - 27}" r="9" fill="${hair}"/><path d="M${hx - 8} ${hy - 20} h12" stroke="${strap}" stroke-width="3"/>`;
  s += `<circle ${O} cx="${hx}" cy="${hy}" r="23" fill="${skin}"/>`;
  s += `<path ${O} d="M${hx - 24} ${hy - 2} Q${hx - 24} ${hy - 24} ${hx} ${hy - 24} Q${hx + 24} ${hy - 24} ${hx + 24} ${hy - 2} Q${hx + 18} ${hy - 14} ${hx} ${hy - 14} Q${hx - 18} ${hy - 14} ${hx - 24} ${hy - 2}Z" fill="${hair}"/>`;
  s += `<path ${O} d="M${hx - 23} ${hy + 1} Q${hx - 22} ${hy + 28} ${hx + look * 3} ${hy + 30} Q${hx + 22} ${hy + 28} ${hx + 23} ${hy + 1} Q${hx + 18} ${hy + 12} ${hx + 8} ${hy + 10} Q${hx} ${hy + 6} ${hx - 8} ${hy + 10} Q${hx - 18} ${hy + 12} ${hx - 23} ${hy + 1}Z" fill="${hair}"/>`;
  s += eyes(hx, hy - 1, look, {});
  s += `<path d="M${hx - 5 + look * 4} ${hy + 15} Q${hx + look * 4} ${hy + 19} ${hx + 5 + look * 4} ${hy + 15}" stroke="#fffaf0" stroke-width="2.6" fill="none" stroke-linecap="round"/>`;
  return serve ? s + arm : s;
}

/* ============ Valet parking (gentrifier): charcoal vest, gold bow tie, a cone and everyone's keys ============ */
function cone(x, y) {
  return `<path ${O} d="M${x - 3} ${y} H${x + 3} L${x + 11} ${y + 26} H${x - 11} Z" fill="#ff8a2a"/><path d="M${x - 6} ${y + 12} H${x + 6}" stroke="#fffaf0" stroke-width="4"/><rect ${O2} x="${x - 14}" y="${y + 25}" width="28" height="5" rx="1.5" fill="#ff8a2a"/>`;
}
function keys(x, y, spin) {
  let s = `<circle cx="${x}" cy="${y}" r="5" fill="none" stroke="${INK}" stroke-width="4.5"/><circle cx="${x}" cy="${y}" r="5" fill="none" stroke="${GOLD}" stroke-width="2.2"/>`;
  for (let i = 0; i < 3; i++) s += `<g transform="rotate(${spin + i * 50 - 50} ${x} ${y})"><path ${O2} d="M${x - 2} ${y + 5} h4 v10 h3 v3 h-3 v2 h-4 Z" fill="${i === 1 ? '#c9d1d9' : GOLD}"/></g>`;
  return s;
}
function valetCap(x, y, back) {
  return `<path ${O} d="M${x - 21} ${y - 12} Q${x - 24} ${y - 30} ${x + 2} ${y - 30} Q${x + 26} ${y - 30} ${x + 22} ${y - 12} Z" fill="${SUIT}"/><path ${O2} d="M${x - 21} ${y - 16} H${x + 22} V${y - 10} H${x - 21} Z" fill="${GOLD}"/>` +
    (back ? '' : `<path ${O} d="M${x + 4} ${y - 11} Q${x + 24} ${y - 13} ${x + 30} ${y - 6} Q${x + 18} ${y - 4} ${x + 4} ${y - 7} Z" fill="${INK}"/>`);
}
function valet(view, pose) {
  const skin = SKIN.a, b = pose.bob || 0, look = view === 'front' ? 0 : 1, lean = view === 'side' ? 6 : 0;
  let s = `<g transform="rotate(${lean} 50 130)">` + legs(pose, 22, SUIT, INK);
  if (view === 'back') {
    const L = limb(27, 84, -10 - pose.swing * 10, 22, '#fffaf0', 7), R = limb(73, 84, 10 + pose.swing * 10, 22, '#fffaf0', 7);
    s += torso(SUIT) + `<path d="M30 100 H70" stroke="${GOLD}" stroke-width="3"/>` + L.svg + hand(...L.hand, skin) + cone(L.hand[0], L.hand[1] - 2) + hand(...L.hand, skin) + R.svg + hand(...R.hand, skin);
    s += backHead(50, 48 + b, 22, skin, '#1d1a24') + valetCap(50, 48 + b, true);
    return s + '</g>';
  }
  // far hand: the cone he'll put in your entrance
  const far = limb(27, 84, -16 - pose.swing * 10, 22, '#fffaf0', 7);
  s += far.svg + cone(far.hand[0] - 2, far.hand[1] - 3) + hand(...far.hand, skin);
  s += torso('#fffaf0') + `<path ${O} d="M26 108 Q24 80 38 74 L46 104 Z M74 108 Q76 80 62 74 L54 104 Z" fill="${SUIT}"/><circle cx="44" cy="92" r="1.8" fill="${GOLD}"/><circle cx="44" cy="100" r="1.8" fill="${GOLD}"/>`;
  s += `<path ${O2} d="M42 74 L50 78 L42 82 Z M58 74 L50 78 L58 82 Z" fill="${GOLD}"/><circle ${O2} cx="50" cy="78" r="2.4" fill="${GOLD}"/>`;
  // near hand: twirling the key ring
  const near = limb(73, 84, 150 + pose.swing * 8, 22, '#fffaf0', 7);
  s += near.svg + keys(near.hand[0] + 2, near.hand[1] - 10, pose.swing * 25) + hand(...near.hand, skin);
  const hy = 48 + b, hx = 50 + look * 2;
  s += `<circle ${O} cx="${hx}" cy="${hy}" r="22" fill="${skin}"/>` + valetCap(hx, hy, view === 'front');
  if (view === 'front') s += `<path ${O} d="M${hx - 16} ${hy - 11} Q${hx} ${hy - 4} ${hx + 16} ${hy - 11} Q${hx} ${hy - 14} ${hx - 16} ${hy - 11}Z" fill="${INK}"/>`;
  s += eyes(hx, hy + 2, look, { brows: false });
  s += `<path d="M${hx - 14 + look * 5} ${hy - 6} q5 -3 9 0 M${hx + 4 + look * 5} ${hy - 9} q5 -2 9 2" ${LN}/>`;
  const mx = hx + look * 4;
  s += `<path ${O2} d="M${mx - 9} ${hy + 10} Q${mx} ${hy + 6} ${mx + 9} ${hy + 10} Q${mx} ${hy + 9} ${mx - 9} ${hy + 10}Z" fill="${INK}"/><path d="M${mx - 5} ${hy + 15} Q${mx + 2} ${hy + 18} ${mx + 8} ${hy + 13}" ${LN}/>`;
  return s + '</g>';
}

/* ============ Broker (gentrifier, big): charcoal suit, gold tie, a glass tower model for your block ============ */
function tower(x, y, tilt) {
  let win = '';
  for (let r = 0; r < 5; r++) win += `M${x - 7} ${y - 30 + r * 7} h14 `;
  return `<g transform="rotate(${tilt} ${x} ${y})"><rect ${O2} x="${x - 14}" y="${y - 2}" width="28" height="6" rx="1.5" fill="${GOLD}"/><path ${O} d="M${x - 10} ${y - 2} V${y - 36} L${x + 4} ${y - 44} L${x + 10} ${y - 40} V${y - 2} Z" fill="#8fd3f4"/>` +
    `<path d="${win}" stroke="#fff" stroke-width="1.6" opacity=".85"/><path d="M${x + 1} ${y - 40} V${y - 2}" stroke="#5aa9cf" stroke-width="2"/><path d="M${x + 6} ${y - 44} v-8 h8 M${x + 14} ${y - 52} v5" stroke="${INK}" stroke-width="2" fill="none"/></g>`;
}
function broker(view, pose) {
  const skin = SKIN.f, hair = '#b9bcc8', b = pose.bob || 0, look = view === 'front' ? 0 : 1;
  let s = legs(pose, 12, SUIT, '#5a3a22', { w: 14, shoeW: 10, toe: 2.5 });
  const briefcase = (x, y) => `<rect ${O} x="${x - 13}" y="${y}" width="26" height="19" rx="3" fill="#5a3a22"/><path ${O2} d="M${x - 5} ${y} v-4 h10 v4" fill="none"/><rect x="${x - 3}" y="${y + 6}" width="6" height="4" fill="${GOLD}"/>`;
  if (view === 'back') {
    const L = limb(22, 84, -10 - pose.swing * 6, 25, SUIT, 9), R = limb(78, 84, 10 + pose.swing * 6, 25, SUIT, 9);
    s += torso(SUIT, true) + `<path d="M50 78 V114" stroke="${SUIT_LIGHT}" stroke-width="2"/>` + L.svg + briefcase(L.hand[0], L.hand[1] + 2) + hand(...L.hand, skin) + R.svg + hand(...R.hand, skin);
    s += backHead(50, 44 + b, 25, skin, hair) + `<path ${O} d="M28 ${36 + b} Q30 ${12 + b} 54 ${14 + b} Q76 ${18 + b} 72 ${34 + b} Q60 ${22 + b} 40 ${26 + b} Z" fill="${hair}"/>`;
    return s;
  }
  const far = limb(22, 84, -6 - pose.swing * 6, 25, SUIT, 9);
  s += far.svg + briefcase(far.hand[0], far.hand[1] + 2) + hand(...far.hand, skin);
  s += torso(SUIT, true);
  s += `<path ${O2} d="M40 70 L50 104 L60 70 Z" fill="#fffaf0"/><path ${O2} d="M47 76 H53 L55 100 L50 106 L45 100 Z" fill="${GOLD}"/>`;
  s += `<path ${O2} d="M38 70 L46 98 L34 84 Z M62 70 L54 98 L66 84 Z" fill="${SUIT_LIGHT}"/><path ${O2} d="M64 90 h9 l-2 5 h-7 Z" fill="${GOLD}"/>`;
  // near hand: the tower model, held up to your face
  const near = limb(78, 84, 160 + pose.swing * 4, 24, SUIT, 9);
  s += near.svg + tower(near.hand[0] + 4, near.hand[1] - 4, 6) + hand(...near.hand, skin);
  // head: square jaw, silver swoop, a big salesman grin
  const hy = 44 + b, hx = 50 + look * 2;
  s += `<path ${O} d="M${hx - 24} ${hy - 6} Q${hx - 25} ${hy - 26} ${hx} ${hy - 26} Q${hx + 25} ${hy - 26} ${hx + 24} ${hy - 6} L${hx + 22} ${hy + 16} Q${hx + 14} ${hy + 28} ${hx} ${hy + 28} Q${hx - 14} ${hy + 28} ${hx - 22} ${hy + 16} Z" fill="${skin}"/>`;
  s += `<path ${O} d="M${hx - 26} ${hy - 2} Q${hx - 30} ${hy - 32} ${hx - 2} ${hy - 38} Q${hx + 28} ${hy - 40} ${hx + 30} ${hy - 16} Q${hx + 18} ${hy - 26} ${hx} ${hy - 22} Q${hx - 18} ${hy - 20} ${hx - 26} ${hy - 2}Z" fill="${hair}"/><path d="M${hx - 12} ${hy - 30} q14 -6 28 2" stroke="#fff" stroke-opacity=".5" stroke-width="2.6" fill="none" stroke-linecap="round"/>`;
  s += eyes(hx, hy - 1, look, {});
  s += `<path d="M${hx - 16 + look * 5} ${hy - 10} h10 M${hx + 4 + look * 5} ${hy - 10} h10" stroke="${INK}" stroke-width="4" stroke-linecap="round"/>`;
  const mx = hx + look * 4;
  s += `<path ${O2} d="M${mx - 11} ${hy + 11} Q${mx} ${hy + 25} ${mx + 11} ${hy + 11} Z" fill="#fffaf0"/><path d="M${mx - 9} ${hy + 15} H${mx + 9}" stroke="${INK}" stroke-width="1.4"/>`;
  s += blush(hx, hy + 2, look);
  return s;
}

/* ============ El Coach de Coworking (mid-boss, on the Godín's sprite id): puffer vest, headset, a chart that only goes up ============ */
function coach(view, pose) {
  const skin = SKIN.c, b = pose.bob || 0, look = view === 'front' ? 0 : 1, sleeve = '#f4f1ea';
  let s = legs(pose, 16, '#d9c6a0', '#fffaf0', { shoeW: 9.5 });
  const vest = `<path ${O} d="M25 110 Q22 78 40 73 H60 Q78 78 75 110 Z" fill="${SUIT}"/><path d="M27 86 H73 M26 98 H74" stroke="${SUIT_LIGHT}" stroke-width="2.4"/>`;
  if (view === 'back') {
    const L = limb(27, 84, -10 - pose.swing * 8, 24, sleeve, 7), R = limb(73, 84, 10 + pose.swing * 8, 24, sleeve, 7);
    s += torso(sleeve) + vest + `<circle cx="50" cy="80" r="3" fill="${GOLD}"/>` + L.svg + hand(...L.hand, skin) + R.svg + hand(...R.hand, skin);
    s += backHead(50, 46 + b, 23, skin, skin) + `<path d="M30 ${44 + b} Q50 ${54 + b} 70 ${44 + b}" fill="none" stroke="${INK}" stroke-width="3"/>`;
    return s;
  }
  const far = limb(27, 84, -10 - pose.swing * 8, 24, sleeve, 7);
  s += far.svg + hand(...far.hand, skin);
  s += torso(sleeve) + vest + `<path d="M50 74 V110" stroke="${GOLD}" stroke-width="2.6"/><path d="M50 76 v8" stroke="${GOLD}" stroke-width="4" stroke-linecap="round"/>`;
  // near hand: a tablet with the chart that only goes up
  const near = limb(73, 84, 150 + pose.swing * 4, 22, sleeve, 7);
  const [tx, ty] = near.hand;
  s += near.svg + `<g transform="rotate(-10 ${tx} ${ty})"><rect ${O} x="${tx - 4}" y="${ty - 30}" width="24" height="30" rx="3" fill="${INK}"/><rect x="${tx - 1}" y="${ty - 27}" width="18" height="23" fill="#fffaf0"/><path d="M${tx + 1} ${ty - 8} L${tx + 6} ${ty - 13} L${tx + 10} ${ty - 10} L${tx + 15} ${ty - 22}" fill="none" stroke="#1f8f4e" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/><path d="M${tx + 11} ${ty - 22} h4 v4" fill="none" stroke="#1f8f4e" stroke-width="2.6" stroke-linecap="round"/></g>` + hand(tx, ty, skin);
  // head: shaved and shiny, a trimmed beard, the headset mic
  const hy = 46 + b, hx = 50 + look * 2;
  s += `<circle ${O} cx="${hx}" cy="${hy}" r="23" fill="${skin}"/><path d="M${hx - 12} ${hy - 16} q8 -6 16 -4" stroke="#fff" stroke-opacity=".45" stroke-width="3.4" fill="none" stroke-linecap="round"/>`;
  s += `<path ${O} d="M${hx - 23} ${hy + 2} Q${hx - 20} ${hy + 26} ${hx + look * 3} ${hy + 27} Q${hx + 20} ${hy + 26} ${hx + 23} ${hy + 2} Q${hx + 14} ${hy + 16} ${hx} ${hy + 14} Q${hx - 14} ${hy + 16} ${hx - 23} ${hy + 2}Z" fill="#3a2a22"/>`;
  s += eyes(hx, hy - 1, look, {});
  s += `<path d="M${hx - 6 + look * 4} ${hy + 16} Q${hx + look * 4} ${hy + 20} ${hx + 6 + look * 4} ${hy + 16}" stroke="#fffaf0" stroke-width="2.6" fill="none" stroke-linecap="round"/>`;
  s += `<path d="M${hx - 22} ${hy - 4} Q${hx - 24} ${hy - 26} ${hx} ${hy - 27} Q${hx + 24} ${hy - 26} ${hx + 22} ${hy - 4}" fill="none" stroke="${INK}" stroke-width="3"/><circle ${O2} cx="${hx + 22}" cy="${hy}" r="4" fill="${INK}"/><path d="M${hx + 22} ${hy + 2} Q${hx + 20} ${hy + 14} ${hx + 10 + look * 2} ${hy + 14}" fill="none" stroke="${INK}" stroke-width="2.2"/><circle cx="${hx + 10 + look * 2}" cy="${hy + 14}" r="2.6" fill="${GOLD}"/>`;
  return s;
}

/* ============ La del Brunch (mid-boss, on the Barista's sprite id): a mimosa and a dog in her tote ============ */
function brunch(view, pose) {
  const skin = SKIN.e, hair = '#9c4a2b', b = pose.bob || 0, look = view === 'front' ? 0 : 1;
  let s = legs(pose, 14, skin, GOLD, { w: 10, shoeW: 7.5 });
  const tote = (x, y, dog) => `<path ${O2} d="M${x - 8} ${y} q8 -12 16 0" fill="none"/><path ${O} d="M${x - 14} ${y} H${x + 14} L${x + 12} ${y + 22} H${x - 12} Z" fill="${GOLD}"/>` +
    (dog ? `<path ${O2} d="M${x - 9} ${y - 2} l-6 -12 l9 6 Z M${x + 7} ${y - 2} l6 -12 l-9 6 Z" fill="#d9a066"/><circle ${O2} cx="${x - 1}" cy="${y - 3}" r="8" fill="#d9a066"/><circle cx="${x - 4}" cy="${y - 4}" r="1.6" fill="${INK}"/><circle cx="${x + 2}" cy="${y - 4}" r="1.6" fill="${INK}"/><circle cx="${x - 1}" cy="${y}" r="1.4" fill="${INK}"/>` : '');
  const dress = `<path ${O} d="M26 110 Q22 76 50 72 Q78 76 74 110 L78 116 H22 Z" fill="${SUIT}"/><path d="M28 98 H72" stroke="${GOLD}" stroke-width="3.4"/>`;
  if (view === 'back') {
    const L = limb(27, 84, -10 - pose.swing * 8, 24, SUIT, 7), R = limb(73, 84, 10 + pose.swing * 8, 24, SUIT, 7);
    s += dress + L.svg + hand(...L.hand, skin) + R.svg + tote(R.hand[0], R.hand[1] + 2, true) + hand(...R.hand, skin);
    s += `<path ${O} d="M24 ${46 + b} Q20 ${82 + b} 34 ${92 + b} H66 Q80 ${82 + b} 76 ${46 + b} Z" fill="${hair}"/>` + cloud(50, 44 + b, 24, 9, 5, hair);
    s += `<path ${O2} d="M34 ${26 + b} Q50 ${20 + b} 66 ${26 + b}" fill="none"/>`;
    return s;
  }
  const far = limb(27, 84, -14 - pose.swing * 8, 24, SUIT, 7);
  s += far.svg + tote(far.hand[0], far.hand[1] + 2, true) + hand(...far.hand, skin);
  s += dress + `<path ${O2} d="M42 74 L50 86 L58 74" fill="${skin}"/>`;
  // near hand: the mimosa, raised
  const near = limb(73, 84, 150 + pose.swing * 4, 22, SUIT, 7);
  const [gx, gy] = near.hand;
  s += near.svg + `<path ${O2} d="M${gx - 1} ${gy - 30} H${gx + 9} L${gx + 7} ${gy - 12} H${gx + 1} Z" fill="#ffb347"/><path d="M${gx + 4} ${gy - 12} V${gy - 2} M${gx} ${gy - 2} h8" stroke="${INK}" stroke-width="2.4" stroke-linecap="round"/><circle cx="${gx + 3}" cy="${gy - 24}" r="1.2" fill="#fff"/><circle cx="${gx + 6}" cy="${gy - 19}" r="1" fill="#fff"/>` + hand(gx, gy, skin);
  // head: big waves, sunglasses up on the head, gold hoops
  const hy = 46 + b, hx = 50 + look * 2;
  s += `<path ${O} d="M${hx - 26} ${hy - 4} Q${hx - 32} ${hy + 30} ${hx - 18} ${hy + 40} L${hx - 8} ${hy + 8} Z M${hx + 26} ${hy - 4} Q${hx + 32} ${hy + 30} ${hx + 18} ${hy + 40} L${hx + 8} ${hy + 8} Z" fill="${hair}"/>`;
  s += `<circle ${O} cx="${hx}" cy="${hy}" r="22" fill="${skin}"/>`;
  s += `<path ${O} d="M${hx - 26} ${hy + 4} Q${hx - 30} ${hy - 28} ${hx} ${hy - 28} Q${hx + 30} ${hy - 28} ${hx + 26} ${hy + 4} Q${hx + 18} ${hy - 12} ${hx + 4} ${hy - 14} Q${hx - 10} ${hy - 8} ${hx - 26} ${hy + 4}Z" fill="${hair}"/>`;
  s += `<path ${O2} d="M${hx - 18} ${hy - 20} h14 q2 8 -6 8 q-8 0 -8 -8Z M${hx + 2} ${hy - 20} h14 q2 8 -6 8 q-8 0 -8 -8Z" fill="${INK}"/>`;
  s += eyes(hx, hy + 2, look, { brows: false }) + `<path d="M${hx - 14 + look * 5} ${hy - 3} l-3 -2 M${hx + 4 + look * 5} ${hy - 3} l-3 -2" ${LN}/>`;
  s += `<circle cx="${hx - 21}" cy="${hy + 12}" r="4" fill="none" stroke="${GOLD}" stroke-width="2.4"/>`;
  s += blush(hx, hy + 2, look, '#f08a9c');
  const mx = hx + look * 4;
  s += `<path ${O2} d="M${mx - 6} ${hy + 13} Q${mx} ${hy + 11} ${mx + 6} ${hy + 13} Q${mx} ${hy + 19} ${mx - 6} ${hy + 13}Z" fill="#d2413a"/>`;
  return s;
}

// The cast: who exists in Ilustrado, under which Hora Pico ids, and in which views.
// Crew stand (idle, attack) in three tiers; gentrifiers walk (idle, walk_a, walk_b, attack). "" is the
// 3/4 view facing right (left mirrors it), _front walks down the screen, _back walks up.
const POSES = {
  idle: { step: 0, swing: 0, bob: 0 },
  walk_a: { step: 1, swing: 1, bob: -2 },
  walk_b: { step: -1, swing: -1, bob: 0 },
  attack: { step: 0, swing: 0, bob: -1, throw: 1 },
};
const VIEWS = [['', 'side'], ['_front', 'front'], ['_back', 'back']];
const CREW = [['taquero', taquero, CLUB.poblanos, '#ffd9d4'], ['asambleista', asambleista, PURPLE, '#e7dafc'], ['bicitaxista', bicitaxista, TEAL, '#d3f1ec'],
  ['godin', godin, CLUB.poblanos, '#ffd9d4'], ['barista', barista, TEAL, '#d3f1ec']];
// Gentrifiers by the sprite id Hora Pico gives them: `_suit` for the walkers, `_red` where a mid-boss
// borrows a crew archetype's id (the Coach on the Godín's, La del Brunch on the Barista's).
const WALKERS = [['influencer_suit', influencer], ['mirrey_suit', mirrey], ['repartidor_suit', valet], ['broker_suit', broker], ['godin_red', coach], ['barista_red', brunch]];
const CARDS = [['influencer', influencer], ['mirrey', mirrey], ['repartidor', valet], ['broker', broker]];
function castSpec() {
  const out = [];
  for (const [arch, fn] of CREW) for (let tier = 1; tier <= 3; tier++) for (const [suffix, view] of VIEWS)
    out.push({ id: `il_unit_canon_${arch}_club` + (tier > 1 ? `_t${tier}` : '') + suffix, frames: ['idle', 'attack'], draw: (f) => fn(view, POSES[f], tier) });
  for (const [id, fn] of WALKERS) for (const [suffix, view] of VIEWS)
    out.push({ id: `il_unit_canon_${id}${suffix}`, frames: ['idle', 'walk_a', 'walk_b', 'attack'], draw: (f) => fn(view, POSES[f === 'attack' ? 'idle' : f]) });
  // Portraits for the hire bar, the ticker and the cards: the club colour behind the crew, charcoal behind gentrifiers.
  // The Mirrey after his aviators fly off at half health (there's nothing to see from behind).
  for (const [suffix, view] of VIEWS.slice(0, 2))
    out.push({ id: `il_unit_canon_mirrey_suit_bare${suffix}`, frames: ['idle', 'walk_a', 'walk_b', 'attack'], draw: (f) => mirrey(view, POSES[f === 'attack' ? 'idle' : f], true) });
  for (const [arch, fn, club, light] of CREW) out.push({ id: `il_card_${arch}`, card: [light, club], draw: () => fn('side', POSES.idle, 1) });
  for (const [arch, fn] of CARDS) out.push({ id: `il_card_${arch}`, card: ['#d9d6e4', SUIT], draw: () => fn('side', POSES.idle) });
  return out;
}
if (typeof module !== 'undefined') module.exports = { castSpec };
