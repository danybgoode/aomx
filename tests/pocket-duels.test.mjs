import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import WebSocket from 'ws';
import { DuelHub, DUEL_PATH, trophyChange, SAME_RIVAL_PER_DAY } from '../src/pocket/duels.mjs';
import { MemoryPocketStore } from '../src/pocket/store.mjs';
import { PocketService, installHash, pocketDay } from '../src/pocket/service.mjs';
import { serveMatch } from '../src/multiplayer/http.mjs';

const read = name => JSON.parse(readFileSync(new URL(`../game/content/${name}`, import.meta.url), 'utf8'));
const content = read('bronca.v1.json');
const canon = read('canon.v1.json').canon_id;
const install = n => n.toString(16).padStart(32, '0');

/** Says a match is over from tick 100 on, won by the bottom side; a forfeit goes to whoever stayed. */
const verifier = { calls: [], async verify(record) {
  this.calls.push(structuredClone(record));
  const left = record.forfeit ?? -1;
  return { ok: true, over: left >= 0 || record.ticks >= 100, winner: left >= 0 ? 1 - left : 0, ticks: record.ticks, scores: [700, 300], crowns: [2, 1], hash: 'h', left };
} };

async function setup(t, options = {}) {
  const store = new MemoryPocketStore();
  const flags = { open: true };
  const hub = new DuelHub({ store, verifier, isEnabled: () => flags.open, tickMs: 2, beatMs: 10, countdownMs: 20, botAfterMs: 400, graceMs: 250, ...options });
  const pocket = new PocketService({ store, verifier, isEnabled: () => flags.open });
  pocket.duels = hub;
  const server = serveMatch({ status: 'idle' }, { port: 0, pocket, duels: hub, allowedWebOrigins: ['https://play.example'] });
  await new Promise(done => server.once('listening', done));
  const base = `ws://127.0.0.1:${server.address().port}`;
  t.after(() => { hub.close(); server.close(); server.closeAllConnections(); });
  const join = (n, extra = {}, origin) => new Promise((done, fail) => {
    const ws = new WebSocket(base + DUEL_PATH, origin ? { origin } : {});
    const heard = [];
    const waits = [];
    const client = { ws, heard, closed: false, send: data => ws.send(JSON.stringify(data)),
      /** The first message of a kind, now or later. */
      next: (kind, match = () => true) => new Promise((ok, no) => {
        const found = heard.find(one => one.t === kind && match(one));
        if (found) return ok(found);
        const timer = setTimeout(() => no(new Error(`player ${n} never heard ${kind}; heard ${heard.map(one => one.t + (one.reason ? `:${one.reason}` : ''))}`)), 3000);
        waits.push({ kind, match, ok: one => { clearTimeout(timer); ok(one); } });
      }) };
    ws.on('message', data => {
      const one = JSON.parse(data);
      heard.push(one);
      for (const wait of [...waits]) if (wait.kind === one.t && wait.match(one)) { waits.splice(waits.indexOf(wait), 1); wait.ok(one); }
    });
    ws.on('close', () => { client.closed = true; });
    ws.on('error', fail);
    ws.on('open', () => {
      client.send({ t: 'hello', want: 'ranked', install_id: install(n), colonia: 'narvarte', deck: content.starter, rules: content.rules, canon, ...extra });
      done(client);
    });
  });
  return { store, hub, pocket, flags, join, base };
}

test('two people in the queue meet, share one list of plays, and the checked result moves trophies', async t => {
  const { store, join, pocket } = await setup(t);
  const a = await join(1);
  const b = await join(2);
  const [startA, startB] = [await a.next('start'), await b.next('start')];
  assert.deepEqual([startA.seat, startB.seat], [0, 1]);
  assert.equal(startA.seed, startB.seed);
  assert.equal(startA.ranked, true);
  await a.next('turn', one => one.tick > 5);
  a.send({ t: 'play', card: 'foraneo', x: 1700, y: 9000 });
  const [playA, playB] = [await a.next('turn', one => one.plays.length), await b.next('turn', one => one.plays.length)];
  assert.deepEqual(playA, playB, 'both phones get the same play in the same turn');
  const before = a.heard.filter(one => one.t === 'turn' && one.tick < playA.tick).at(-1);
  assert.ok(playA.plays[0][0] >= before.tick, 'a play is never stamped before a tick somebody may have reached');
  a.send({ t: 'over', tick: 20 });
  await a.next('turn', one => one.tick >= 120);
  assert.ok(!a.heard.some(one => one.t === 'result'), 'saying it is over does not make it over');
  b.send({ t: 'over', tick: 110 });
  const [endA, endB] = [await a.next('result'), await b.next('result')];
  assert.deepEqual([endA.winner, endA.change, endA.trophies, endB.change, endB.trophies], [0, 30, 30, 0, 0], 'nobody goes below zero');
  assert.ok(endA.points > endB.points && endB.points > 0, 'ranked matches count for La Tabla on both sides');
  const mine = await pocket.bronca({ install_id: install(1) });
  assert.deepEqual([mine.trophies, mine.won, mine.live, mine.duels[0].outcome, mine.duels[0].change], [30, 1, false, 'win', 30]);
  const again = await pocket.broncaReplay({ id: endA.id, install_id: install(2) });
  assert.equal(again.me, 1);
  assert.deepEqual(again.recording.actions, playA.plays);
  assert.ok(!JSON.stringify(again).includes(installHash(install(1))), 'a replay never carries a device id');
  assert.equal((await pocket.broncaReplay({ id: 'x'.repeat(16) })).reason, 'replay_unknown');
  assert.equal(store.duelRows.size, 1);
});

test('nobody around: after the wait you are told it will be a computer', async t => {
  const { store, join, hub } = await setup(t, { botAfterMs: 60 });
  const a = await join(1);
  assert.equal((await a.next('queued')).t, 'queued');
  assert.ok(Number.isInteger((await a.next('bot')).seed));
  assert.equal(hub.size, 0);
  assert.equal(store.duelRows, undefined, 'a computer match is never a ranked duel');
});

test('one device never plays itself, and close trophies meet first', async t => {
  const { store, join } = await setup(t);
  await store.moveTrophies(installHash(install(3)), 900, 'win');
  const a = await join(1);
  await a.next('queued');
  const twin = await join(1);
  await twin.next('queued');
  const far = await join(3);
  await far.next('queued');
  await new Promise(done => setTimeout(done, 60));
  assert.ok(![a, twin, far].some(one => one.heard.some(m => m.t === 'start')));
  const near = await join(2);
  await near.next('start');
  await twin.next('start');
  assert.ok(!far.heard.some(m => m.t === 'start'), 'a rival 900 trophies away waits');
});

test('a dropped phone comes back to its seat with everything that happened', async t => {
  const { join } = await setup(t);
  const a = await join(1);
  const b = await join(2);
  await a.next('start');
  await a.next('turn', one => one.tick > 3);
  a.send({ t: 'play', card: 'godin', x: 1700, y: 9000 });
  await b.next('turn', one => one.plays.length);
  b.ws.terminate();
  assert.equal((await a.next('away')).seconds, 0);
  a.send({ t: 'play', card: 'barista', x: 1700, y: 9500 });
  await a.next('turn', one => one.plays.some(play => play[2] === 'barista'));
  const back = await join(2, { want: 'resume' });
  const start = await back.next('start');
  assert.equal(start.seat, 1);
  assert.deepEqual(start.actions.map(play => play[2]), ['godin', 'barista']);
  await a.next('back');
  const plays = [...start.actions, ...back.heard.filter(one => one.t === 'turn').flatMap(one => one.plays)];
  assert.equal(new Set(plays.map(String)).size, plays.length, 'no play arrives twice');
});

test('staying away hands the match to the other side; leaving in the first seconds moves nothing', async t => {
  const { join, store } = await setup(t);
  const a = await join(1);
  const b = await join(2);
  await a.next('start');
  await a.next('turn', one => one.tick > 100);
  b.ws.terminate();
  const end = await a.next('result');
  assert.deepEqual([end.winner, end.reason, end.change, end.counts], [0, 'left', 30, true]);
  const c = await join(3);
  const d = await join(4);
  await c.next('start');
  d.send({ t: 'leave' });
  const short = await c.next('result');
  assert.deepEqual([short.reason, short.counts, short.change], ['left', false, 0]);
  assert.equal(store.duelRows.size, 2);
});

test('the same two devices only count a few ranked matches a day', async t => {
  const { store, join } = await setup(t);
  const players = [installHash(install(1)), installHash(install(2))];
  for (let i = 0; i < SAME_RIVAL_PER_DAY; i += 1) {
    await store.insertDuel({ id: `d${i}`, ranked: true, players, colonias: ['', ''], winner: 0, ending: 'played', trophies: [30, 0], recording: {}, day: pocketDay(new Date()) });
  }
  const a = await join(1);
  const b = await join(2);
  await a.next('turn', one => one.tick >= 105);
  b.send({ t: 'over', tick: 102 });
  const end = await a.next('result');
  assert.deepEqual([end.counts, end.change, end.points], [false, 0, null]);
});

test('a code calls a friend, later arrivals watch, and trophies stay put', async t => {
  const { join } = await setup(t);
  const a = await join(1, { want: 'friend' });
  const { code } = await a.next('waiting');
  assert.match(code, /^[A-HJ-NP-Z2-9]{6}$/);
  const b = await join(2, { want: 'friend', code: code.toLowerCase() });
  assert.equal((await b.next('start')).ranked, false);
  const c = await join(3, { want: 'friend', code });
  assert.equal((await c.next('start')).seat, -1);
  c.send({ t: 'play', card: 'foraneo', x: 1700, y: 9000 });
  c.send({ t: 'over', tick: 100 });
  c.send({ t: 'leave' });
  await a.next('turn', one => one.tick >= 105);
  assert.ok(!a.heard.some(one => one.t === 'result' || one.plays?.length), 'someone watching cannot play or end it');
  a.send({ t: 'over', tick: 101 });
  assert.deepEqual([(await a.next('result')).change, (await b.next('result')).points], [0, null]);
});

test('bad hellos are turned away before anything is stored', async t => {
  const { join, flags, base } = await setup(t);
  const reason = async (n, extra) => (await (await join(n, extra)).next('error')).reason;
  assert.equal(await reason(1, { install_id: 'me' }), 'install_invalid');
  assert.equal(await reason(1, { rules: 'bronca-0' }), 'update');
  assert.equal(await reason(1, { canon: 'other' }), 'update');
  assert.equal(await reason(1, { deck: Array(8).fill('foraneo') }), 'deck_invalid');
  assert.equal(await reason(1, { colonia: 'my house' }), 'deck_invalid');
  assert.equal(await reason(1, { want: 'friend', code: 'ZZZZZZ' }), 'code_unknown');
  assert.equal(await reason(1, { want: 'resume' }), 'no_match');
  flags.open = false;
  assert.equal(await reason(1), 'closed');
  await assert.rejects(join(1, {}, 'https://evil.example'), /403/);
  await new Promise(done => { const ws = new WebSocket(`${base}/v1/elsewhere`); ws.on('error', error => { assert.match(error.message, /404/); done(); }); });
  flags.open = true;
  assert.equal((await (await join(5, {}, 'https://play.example')).next('queued')).t, 'queued');
});

test('if the match cannot be checked nobody wins or loses', async t => {
  const { join, store } = await setup(t, { verifier: { async verify() { throw new Error('verifier_busy'); } } });
  const a = await join(1);
  await join(2);
  await a.next('turn', one => one.tick > 10);
  a.send({ t: 'over', tick: 10 });
  assert.deepEqual(await a.next('result'), { t: 'result', winner: -1, reason: 'unchecked' });
  assert.equal(store.duelRows, undefined);
});

test('trophies: an upset pays more, and the ladder never goes below zero', () => {
  assert.equal(trophyChange(200, 200, 'win'), 30);
  assert.equal(trophyChange(200, 200, 'loss'), -20);
  assert.ok(trophyChange(100, 500, 'win') > 30 && trophyChange(500, 100, 'win') < 30);
  assert.equal(trophyChange(7, 7, 'loss'), -7);
  assert.equal(trophyChange(0, 0, 'draw'), 0);
});
