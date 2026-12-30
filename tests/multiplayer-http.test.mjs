import test from 'node:test';
import assert from 'node:assert/strict';
import { once } from 'node:events';
import { serveMatch } from '../src/multiplayer/http.mjs';

test('private match invite quotas are independent behind a shared proxy', async t => {
  t.mock.method(Date, 'now', () => 1_800_000_000_000); // quotas count per clock minute: stay inside one
  const calls = [];
  const session = { status: 'waiting', async join(body) {
    calls.push(body.invite_code);
    return { ok: false, reason: 'invite_invalid', statusCode: 401 };
  } };
  const server = serveMatch(session, { port: 0, trustProxyClientIp: true });
  await once(server, 'listening');
  try {
    const origin = `http://127.0.0.1:${server.address().port}`;
    const join = (code, ip = '203.0.113.10') => fetch(origin + '/v1/match/join', { method: 'POST',
      headers: { 'content-type': 'application/json', 'x-aomx-client-ip': ip },
      body: JSON.stringify({ invite_code: code }) });
    for (let i = 0; i < 30; i++) assert.equal((await join('a'.repeat(32))).status, 401);
    assert.equal((await join('a'.repeat(32))).status, 429);
    assert.equal((await join('b'.repeat(32))).status, 429);
    assert.equal((await join('b'.repeat(32), '203.0.113.11')).status, 401);
    assert.equal(calls.length, 31);
  } finally { await new Promise(resolve => server.close(resolve)); }
});

test('Web match origins are exact and preflight limits methods and headers', async () => {
  const allowed = ['https://pilot.example.test', 'https://second.example.test'];
  const session = { status: 'waiting', async join() { return { ok: false, reason: 'invite_invalid', statusCode: 401 }; } };
  const server = serveMatch(session, { port: 0, allowedWebOrigins: allowed });
  await once(server, 'listening');
  try {
    const base = `http://127.0.0.1:${server.address().port}`;
    const preflight = (origin, method = 'POST', headers = 'content-type') => fetch(base + '/v1/match/join', {
      method: 'OPTIONS', headers: { origin, 'access-control-request-method': method,
        'access-control-request-headers': headers },
    });
    const good = await preflight(allowed[0]);
    assert.equal(good.status, 204);
    assert.equal(good.headers.get('access-control-allow-origin'), allowed[0]);
    assert.equal(good.headers.get('access-control-allow-methods'), 'POST');
    const second = await preflight(allowed[1]);
    assert.equal(second.status, 204);
    assert.equal(second.headers.get('access-control-allow-origin'), allowed[1]);
    assert.equal((await preflight('https://other.example.test')).status, 403);
    assert.equal((await preflight(allowed[0], 'DELETE')).status, 403);
    assert.equal((await preflight(allowed[0], 'POST', 'authorization')).status, 403);
    const native = await fetch(base + '/healthz');
    assert.equal(native.status, 200);
    assert.equal(native.headers.get('access-control-allow-origin'), null);
    const browser = await fetch(base + '/healthz', { headers: { origin: allowed[0] } });
    assert.equal(browser.status, 200);
    assert.equal(browser.headers.get('access-control-allow-origin'), allowed[0]);
    assert.equal((await fetch(base + '/healthz', { headers: { origin: 'null' } })).status, 403);
  } finally { await new Promise(resolve => server.close(resolve)); }
  assert.throws(() => serveMatch(session, { allowedWebOrigins: ['https://pilot.example.test/path'] }));
  assert.throws(() => serveMatch(session, { allowedWebOrigins: ['*'] }));
  assert.throws(() => serveMatch(session, { allowedWebOrigins: [allowed[0], allowed[0]] }));
});

test('the board travels packed when the player can open it, and health counts live matches', async () => {
  const board = { ok: true, state: { explored: Array.from({ length: 2000 }, (_, at) => [at % 60, at % 40]) } };
  const session = { status: 'ready', matches: 1, async state() { return board; } };
  const server = serveMatch(session, { port: 0, allowedWebOrigins: ['https://pilot.example.test'] });
  await once(server, 'listening');
  try {
    const base = `http://127.0.0.1:${server.address().port}`;
    const ask = encoding => fetch(base + '/v1/match/state', { headers: { 'accept-encoding': encoding, origin: 'https://pilot.example.test' } });
    const packed = await ask('gzip, deflate');
    assert.equal(packed.headers.get('content-encoding'), 'gzip');
    assert.equal(packed.headers.get('access-control-allow-origin'), 'https://pilot.example.test');
    assert(Number(packed.headers.get('content-length')) < JSON.stringify(board).length / 3);
    assert.deepEqual(await packed.json(), board);
    const plain = await ask('identity');
    assert.equal(plain.headers.get('content-encoding'), null);
    assert.deepEqual(await plain.json(), board);
    assert.equal((await (await fetch(base + '/healthz')).json()).matches, 1);
  } finally { await new Promise(resolve => server.close(resolve)); }
});
