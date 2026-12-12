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
function mirrey(view, pose) {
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
  s += eyes(hx, hy, look, { shades: 'aviator' });
  const mx = hx + look * 4;
  s += `<path d="M${mx - 9} ${hy + 15} Q${mx + 2} ${hy + 19} ${mx + 10} ${hy + 11}" ${LN}/>`;
  return s;
}

// The style key: who exists in Ilustrado, under which Hora Pico ids, and in which views.
// Crew stand (idle, attack); gentrifiers walk (idle, walk_a, walk_b, attack). "" is the 3/4 view
// facing right (left mirrors it), _front walks down the screen, _back walks up.
const POSES = {
  idle: { step: 0, swing: 0, bob: 0 },
  walk_a: { step: 1, swing: 1, bob: -2 },
  walk_b: { step: -1, swing: -1, bob: 0 },
  attack: { step: 0, swing: 0, bob: -1, throw: 1 },
};
const VIEWS = [['', 'side'], ['_front', 'front'], ['_back', 'back']];
function castSpec() {
  const out = [];
  for (let tier = 1; tier <= 3; tier++) for (const [suffix, view] of VIEWS)
    out.push({ id: 'il_unit_canon_taquero_club' + (tier > 1 ? `_t${tier}` : '') + suffix, frames: ['idle', 'attack'], draw: (f) => taquero(view, POSES[f], tier) });
  for (const [arch, fn] of [['influencer', influencer], ['mirrey', mirrey]]) for (const [suffix, view] of VIEWS)
    out.push({ id: `il_unit_canon_${arch}_suit${suffix}`, frames: ['idle', 'walk_a', 'walk_b', 'attack'], draw: (f) => fn(view, POSES[f === 'attack' ? 'idle' : f]) });
  // Portraits for the hire bar, the ticker and the cards: the club colour behind the crew, charcoal behind gentrifiers.
  out.push({ id: 'il_card_taquero', card: ['#ffd9d4', '#ff4f45'], draw: () => taquero('side', POSES.idle, 1) });
  out.push({ id: 'il_card_influencer', card: ['#d9d6e4', SUIT], draw: () => influencer('side', POSES.idle) });
  out.push({ id: 'il_card_mirrey', card: ['#d9d6e4', SUIT], draw: () => mirrey('side', POSES.idle) });
  return out;
}
if (typeof module !== 'undefined') module.exports = { castSpec };
