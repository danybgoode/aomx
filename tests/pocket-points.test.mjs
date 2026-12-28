import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { pointsFor, POINTS_TABLE as T } from '../src/pocket/points.mjs';
import { PocketService, installHash } from '../src/pocket/service.mjs';
import { MemoryPocketStore } from '../src/pocket/store.mjs';

const content = name => JSON.parse(readFileSync(new URL(`../game/content/${name}`, import.meta.url), 'utf8'));
const ok = (score, extra = {}) => ({ ok: true, score, won: true, ...extra });

test('the par table covers every Pocket mode at its current rules version', () => {
  assert.equal(T.pleito.rules, 'pleito-1');
  assert.equal(T.hora_pico.rules, content('hora_pico.v1.json').rules);
  assert.equal(T.turnos.rules, content('turnos.v1.json').rules);
  assert.equal(T.mudanza.rules, content('mudanza.v1.json').rules);
  assert.equal(T.bronca.rules, content('bronca.v1.json').rules);
  assert.equal(T.bronca.level_weight.length, content('bronca.v1.json').bots.length);
  assert.deepEqual(Object.keys(T.hora_pico.streets).sort(), content('hora_pico.v1.json').maps.map(m => m.id).sort());
  assert.equal(T.mudanza.par.length, content('mudanza.v1.json').levels.length, 'run game/tests/pocket_par.gd after a rules change');
});

test('a par match is worth about the base in every mode; harder settings and fewer tools are worth more', () => {
  const pleito = pointsFor('pleito', { rules: T.pleito.rules }, ok(T.pleito.setups.standard.par));
  assert.equal(pleito.points, T.base);
  assert.ok(pointsFor('pleito', { rules: T.pleito.rules, locked: ['a', 'b'] }, ok(T.pleito.setups.standard.par)).points > pleito.points, 'locked people add a little');
  const bronca = extra => pointsFor('bronca', { rules: T.bronca.rules, ...extra }, ok(T.bronca.par)).points;
  assert.equal(bronca({ bot: 1 }), T.base, 'the even computer at par');
  assert.ok(bronca({ bot: 0 }) < T.base && bronca({ bot: 2 }) > T.base && bronca({ bot: -1, ranked: true }) > T.base);
  assert.equal(pointsFor('bronca', { rules: T.bronca.rules, bot: -1 }, ok(500)), null, 'a duel nobody ranked earns nothing');
  const easiest = Object.entries(T.hora_pico.streets).sort((a, b) => b[1].win - a[1].win)[0][0];
  const normal = pointsFor('hora_pico', { rules: T.hora_pico.rules, map: easiest, level: 1 }, ok(T.hora_pico.streets[easiest].par));
  assert.equal(normal.points, T.base, 'Normal on the easiest street at par');
  const scaled = Math.round(T.hora_pico.streets[easiest].par * T.hora_pico.level_weight[3]);
  const pesadilla = pointsFor('hora_pico', { rules: T.hora_pico.rules, map: easiest, level: 3 }, ok(scaled));
  assert.equal(pesadilla.points, Math.round(T.base * T.hora_pico.level_weight[3]), 'Pesadilla at its par is worth its own ×');
  assert.ok(pointsFor('hora_pico', { rules: T.hora_pico.rules, map: 'tepito', level: 1 }, ok(T.hora_pico.streets.tepito.par)).points > normal.points, 'a harder street is worth more');
  const turnos = pointsFor('turnos', { rules: T.turnos.rules, seats: [{ ai: -1 }, { ai: 2 }, { ai: 0 }] }, ok(T.turnos.rivals['2'].par));
  assert.equal(turnos.points, Math.round(T.base * T.turnos.level_weight[2] * T.turnos.rivals_weight[1]), 'the hardest rival sets the level');
  const first = pointsFor('mudanza', { rules: T.mudanza.rules, level: 1 }, ok(T.mudanza.par[0], { boosted: 0 }));
  const last = pointsFor('mudanza', { rules: T.mudanza.rules, level: T.mudanza.par.length }, ok(T.mudanza.par.at(-1), { boosted: 0 }));
  assert.deepEqual([first.points, last.points], [T.base, T.base * 2], 'trucks go from ×1 to ×2');
  const boosted = pointsFor('mudanza', { rules: T.mudanza.rules, level: 1, result: { boosted: 0 } }, ok(T.mudanza.par[0], { boosted: 2 }));
  assert.equal(boosted.points, Math.round(T.base * 0.7), 'boosters counted by the server cost 15% each');
});

test('no free points: capped at 3× par, a zero is zero, and unknown rules or setups earn nothing', () => {
  assert.equal(pointsFor('pleito', { rules: T.pleito.rules }, ok(T.pleito.setups.standard.par * 50)).points, T.base * T.cap);
  assert.equal(pointsFor('pleito', { rules: T.pleito.rules }, ok(0)).points, 0);
  assert.equal(pointsFor('pleito', { rules: 'pleito-0' }, ok(100)), null);
  assert.equal(pointsFor('hora_pico', { rules: T.hora_pico.rules, map: 'atlantis', level: 1 }, ok(100)), null);
  assert.equal(pointsFor('pleito', { rules: T.pleito.rules }, { ok: false }), null);
});

const install = n => n.toString(16).padStart(32, '0');
const verifier = { async verify(record) { return { ok: true, won: true, score: record.result.score, boosted: 0 }; } };

test('La Tabla sums each player\'s 2 best matches per mode per day over the week, with the players around you', async () => {
  const store = new MemoryPocketStore();
  const clock = { at: new Date('2026-12-15T18:00:00Z') }; // Tuesday
  const pocket = new PocketService({ store, verifier, isEnabled: () => true, now: () => clock.at });
  let n = 0;
  const play = (who, score, colonia = 'doctores') => pocket.submit({ mode: 'mudanza', install_id: install(who), colonia,
    recording: { mode: 'mudanza', rules: T.mudanza.rules, level: 1, actions: [[++n, 0, 0]], result: { score, won: true } } });
  const par = T.mudanza.par[0];
  const first = await play(1, par);
  assert.equal(first.status, 'verified');
  assert.deepEqual([first.points.earned, first.points.rank, first.points.total], [T.base, 1, T.base]);
  await play(1, par * 2);
  await play(1, par * 2.5); // third of the day: only the best two count
  const today = await pocket.tabla({ install_id: install(1), window: 'today' });
  assert.equal(today.mine.points, Math.round(T.base * 2) + Math.round(T.base * 2.5));
  assert.deepEqual(today.counted.mudanza, [Math.round(T.base * 2.5), Math.round(T.base * 2)]);
  clock.at = new Date('2026-12-16T18:00:00Z');
  await play(1, par);
  for (let who = 2; who <= 8; who += 1) await play(who, par * who / 4, 'condesa');
  const week = await pocket.tabla({ install_id: install(1), window: 'week' });
  assert.equal(week.mine.points, Math.round(T.base * 4.5) + T.base, 'Tuesday\'s best two plus Wednesday');
  assert.equal(week.players, 8);
  assert.equal(week.top[0].me, true);
  const low = await pocket.tabla({ install_id: install(3), window: 'week' });
  assert.deepEqual(low.around.map(row => row.rank), [5, 6, 7, 8].filter(rank => rank >= low.mine.rank - 2), 'two above, you and two below');
  assert.equal(low.ahead.gap, low.around.find(row => row.rank === low.mine.rank - 1).points - low.mine.points);
  const pleitoOnly = await pocket.tabla({ install_id: install(1), window: 'week', mode: 'pleito' });
  assert.equal(pleitoOnly.players, 0, 'one game at a time');
  clock.at = new Date('2026-12-21T18:00:00Z'); // next Monday
  assert.equal((await pocket.tabla({ install_id: install(1) })).players, 0, 'the week resets on Monday in Mexico City');
  assert.equal((await pocket.submit({ mode: 'mudanza', install_id: install(1), colonia: 'doctores', daily: true,
    recording: { mode: 'mudanza', rules: T.mudanza.rules, level: 1, actions: [[99, 0, 0]], result: { score: 5, won: true } } })).reason, 'daily_mismatch');
  assert.equal(installHash(install(1)).length, 64);
});
