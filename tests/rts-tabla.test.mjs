import test from 'node:test';
import assert from 'node:assert/strict';
import { gzipSync } from 'node:zlib';
import { readFileSync } from 'node:fs';
import { PocketService, rtsSetup, dailySeed } from '../src/pocket/service.mjs';
import { MemoryPocketStore } from '../src/pocket/store.mjs';
import { pointsFor, RTS_TABLE } from '../src/pocket/points.mjs';

const install = n => n.toString(16).padStart(32, '0');
const match = (n, extra = {}, level) => ({ mode: 'rts', rules: RTS_TABLE.rules, seed: 5, map: 'romita', club: 'regios', rival: 'poblanos',
  level: 'standard', objective: 'la_roma', team: false, events: true, match: gzipSync(JSON.stringify({ n }), { level }).toString('base64'), ...extra });
function service(now = '2026-12-31T18:00:00Z') {
  const clock = { at: new Date(now) }, held = [];
  const pocket = new PocketService({ store: new MemoryPocketStore(), verifier: { verify: () => assert.fail('the RTS has its own checker') },
    rtsVerifier: { hold: false, async verify(r) { if (this.hold) await new Promise(done => held.push(done)); return { ok: true, score: 1200, won: true, quick: r.map === 'romita' }; } },
    isEnabled: () => true, now: () => clock.at });
  return { pocket, clock, held };
}

test('the points table is for the rules in the game', () => {
  assert.match(readFileSync(new URL('../game/skirmish.gd', import.meta.url), 'utf8'), new RegExp(`GAME_VERSION := "${RTS_TABLE.rules}"`));
});

test('a normal win is worth about 200, and harder or longer ones more, never past double', () => {
  const points = (level, quick, score = 1000) => pointsFor('rts', match(1, { level }), { ok: true, score, quick }).points;
  assert.equal(points('standard', true), 200);
  assert.ok(points('learner', true) < 200 && points('challenger', true) > 200 && points('standard', false) > 200);
  assert.ok(points('challenger', false, 1500) <= 600);
  assert.equal(pointsFor('rts', match(1, { rules: 'old' }), { ok: true, score: 1000 }), null);
});

test('the fight of the day is one for everyone, between two different clubs, and all clubs get their turn', () => {
  const clubs = new Set();
  for (let day = 1; day < 29; day += 1) {
    const setup = rtsSetup(dailySeed('rts', `2027-01-${String(day).padStart(2, '0')}`));
    assert.notEqual(setup.club, setup.rival);
    clubs.add(setup.club);
  }
  assert.equal(clubs.size, 4);
});

test('the same match packed another way is a duplicate, and nonsense never reaches the checker', async () => {
  const { pocket } = service();
  const send = recording => pocket.submit({ mode: 'rts', install_id: install(1), colonia: 'doctores', recording });
  const first = await send(match(1, {}, 9));
  assert.equal(first.status, 'verified');
  assert.equal(first.points.earned, 240);
  assert.equal((await send(match(1, {}, 1))).reason, 'duplicate');
  assert.equal((await send(match(1, { match: 'AAAA' }))).reason, 'recording_invalid');
  assert.equal((await send(match(2, { match: gzipSync(Buffer.alloc(20 << 20)).toString('base64') }))).reason, 'recording_invalid', 'a match that unpacks to twenty megabytes');
});

test('a full queue says so before it keeps anything', async () => {
  const { pocket, held } = service();
  pocket.rtsVerifier.hold = true;
  const send = n => pocket.submit({ mode: 'rts', install_id: install(n), colonia: 'doctores', recording: match(n) });
  const waiting = Array.from({ length: 8 }, (_, n) => send(n + 1));
  await new Promise(done => setTimeout(done, 20));
  assert.equal((await send(20)).reason, 'verify_unavailable');
  held.forEach(done => done());
  pocket.rtsVerifier.hold = false;
  assert.ok((await Promise.all(waiting)).every(answer => answer.status === 'verified'));
  assert.equal((await send(20)).status, 'verified', 'and it can be sent again later');
});

test('a challenge shows a daily fight only, and a name code works once and for ten minutes', async () => {
  const { pocket, clock } = service();
  const who = { install_id: install(1), colonia: 'doctores' };
  const today = await pocket.start({ mode: 'rts', ...who, daily: true });
  const daily = await pocket.submit({ mode: 'rts', ...who, daily: true, day: today.day, recording: match(1, { ...today.setup, seed: today.seed }) });
  const plain = await pocket.submit({ mode: 'rts', ...who, recording: match(2) });
  assert.equal((await pocket.challenge({ id: daily.run_id, install_id: install(2) })).score, 1200);
  assert.equal((await pocket.challenge({ id: plain.run_id })).reason, 'challenge_unknown');
  const { code, alias } = pocket.nameGive(who);
  assert.match(code, /^[A-HJ-NP-Z2-9]{8}$/);
  assert.deepEqual(pocket.nameTake({ code: ` ${code.slice(0, 4)}-${code.slice(4)} ` }), { ok: true, install_id: install(1), colonia: 'doctores', alias });
  assert.equal(pocket.nameTake({ code }).reason, 'code_unknown');
  const late = pocket.nameGive(who).code;
  clock.at = new Date(clock.at.getTime() + 11 * 60000);
  assert.equal(pocket.nameTake({ code: late }).reason, 'code_unknown');
  assert.equal(pocket.nameGive({ install_id: 'me', colonia: 'doctores' }).reason, 'install_invalid');
});
