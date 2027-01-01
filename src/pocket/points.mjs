import { readFileSync } from 'node:fs';

// La Tabla: turns one checked Pocket match into Puntos de barrio (PB), the one unit every mode shares.
//
//   PB = base × min(cap, score ÷ par) × difficulty × handicap        (difficulty capped at 2)
//
// Par is a good run by the practice bot on the mode's normal setting (game/tests/pocket_par.gd →
// game/content/pocket_points.v1.json), so a par match is worth about `base` in every mode. Harder
// settings, streets, rivals and levels multiply it; playing with fewer tools (locked people) adds a
// little, and boosters take some away. `parts` is what the result screen shows under the number.

const table = JSON.parse(readFileSync(new URL('../../game/content/pocket_points.v1.json', import.meta.url), 'utf8'));
const rts = JSON.parse(readFileSync(new URL('../../game/content/rts_points.v1.json', import.meta.url), 'utf8'));
const hpContent = JSON.parse(readFileSync(new URL('../../game/content/hora_pico.v1.json', import.meta.url), 'utf8'));

export const POINTS_TABLE = table;
export const RTS_TABLE = rts;
const round2 = value => Math.round(value * 100) / 100;
const clamp = (value, low, high) => Math.min(high, Math.max(low, value));

function finish(score, par, difficulty, handicap, labels) {
  const performance = clamp(Number(score) / Math.max(1, par), 0, table.cap);
  const weight = clamp(difficulty, 0.5, table.difficulty_cap);
  const points = Math.max(0, Math.round(table.base * performance * weight * handicap));
  return { points, parts: { base: table.base, par, performance: round2(performance), difficulty: round2(weight),
    handicap: round2(handicap), ...labels } };
}

/** Points for a verified run, or null when the mode or its rules version has no table yet. */
export function pointsFor(mode, recording, verdict) {
  if (!verdict?.ok) return null;
  const score = Number(verdict.score ?? 0);
  if (mode === 'pleito') {
    if (recording.rules !== table.pleito.rules) return null;
    const locked = Array.isArray(recording.locked) ? recording.locked.length : 0;
    return finish(score, table.pleito.setups.standard.par, 1, 1 + Math.min(0.2, 0.03 * locked), { setup: 'Pleito' });
  }
  if (mode === 'hora_pico') {
    const hp = table.hora_pico;
    const street = hp.streets[recording.map];
    const level = Number(recording.level ?? 1);
    if (recording.rules !== hp.rules || !street || !(level >= 0 && level < hp.level_weight.length)) return null;
    // A street the bot loses more often is worth more: ×1 for the easiest, up to +50% per lost share.
    const easiest = Math.max(...Object.values(hp.streets).map(entry => entry.win));
    const streetWeight = 1 + hp.street_weight_per_loss * (easiest - street.win);
    // The score already carries the level's own ×1–×2, so par is scaled the same way.
    const par = Math.round(street.par * hp.level_weight[level]);
    return finish(score, par, hp.level_weight[level] * streetWeight, 1,
      { setup: `${hpContent.levels[level]?.name ?? level} · ${hpContent.maps.find(m => m.id === recording.map)?.district ?? recording.map}` });
  }
  if (mode === 'turnos') {
    const tt = table.turnos;
    const seats = Array.isArray(recording.seats) ? recording.seats : [];
    const rivals = seats.length - 1;
    const levels = seats.slice(1).map(seat => Number(seat.ai)).filter(n => n >= 0);
    if (recording.rules !== tt.rules || !tt.rivals[rivals] || levels.length !== rivals) return null;
    const hardest = Math.max(...levels);
    return finish(score, tt.rivals[rivals].par, tt.level_weight[hardest] * tt.rivals_weight[rivals - 1], 1,
      { setup: `${rivals} rival${rivals > 1 ? 's' : ''} · level ${hardest + 1}` });
  }
  if (mode === 'bronca') {
    const br = table.bronca;
    // Live duels are weigh a little more.
    const level = Number(recording.bot);
    if (recording.rules !== br.rules || (recording.ranked !== true && !br.level_weight[level])) return null;
    return finish(score, br.par, recording.ranked === true ? br.ranked_weight : br.level_weight[level], 1,
      { setup: recording.ranked === true ? 'Ranked' : `Level ${level + 1}` });
  }
  if (mode === 'mudanza') {
    const md = table.mudanza;
    const level = Number(recording.level);
    if (recording.rules !== md.rules || !Number.isInteger(level) || level < 1 || level > md.par.length) return null;
    // Boosters come from the server's own re-simulation, not the client's claim.
    const boosted = Math.max(0, Number(verdict.boosted ?? 0));
    // Later trucks are worth more: ×1 at the first, ×2 at the last.
    const difficulty = 1 + (level - 1) / Math.max(1, md.par.length - 1);
    return finish(score, md.par[level - 1], difficulty, Math.max(0.5, 1 - md.booster_cost * boosted), { setup: `Truck ${level}` });
  }
  if (mode === 'rts') {
    const level = rts.level_weight[recording.level];
    if (recording.rules !== rts.rules || !level) return null;
    // The header was checked against the match itself; `quick` comes from the replay.
    const earned = finish(score, rts.par, level * (verdict.quick ? 1 : rts.long_weight), 1, { setup: recording.level });
    if (!verdict.unfinished) return earned;
    // Leaving never pays like losing. Too short, or hardly any orders: nothing at all.
    if (!(score > 0)) return null;
    const [least, most] = rts.unfinished.points;
    return { points: clamp(earned.points, least, most), parts: { ...earned.parts, unfinished: true } };
  }
  return null;
}
