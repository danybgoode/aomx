import test from 'node:test';
import assert from 'node:assert/strict';
import { serve } from '../src/funnel/http.mjs';

test('private invite rate limits stay separate behind one reverse proxy address', async () => {
  const ingest = { async accept() { return { status: 'accepted', receipt_id: 'receipt-test' }; } };
  const server = serve(ingest, { port: 0, publicMode: true, requestsPerMinute: 1,
    globalRequestsPerMinute: 4 });
  await new Promise(resolve => server.on('listening', resolve));
  try {
    const origin = `http://127.0.0.1:${server.address().port}`;
    const post = code => fetch(`${origin}/v1/events`, { method: 'POST',
      headers: { 'x-aomx-invite-code': code, 'content-type': 'application/json' },
      body: '{}' });
    assert.equal((await post('invited_player_one_123456789')).status, 200);
    assert.equal((await post('invited_player_one_123456789')).status, 429);
    assert.equal((await post('invited_player_two_123456789')).status, 200);
    assert.equal((await post('invited_player_three_123456789')).status, 200);
    assert.equal((await post('invited_player_four_123456789')).status, 429);
  } finally { await new Promise(resolve => server.close(resolve)); }
});

test('public events: exact browser origins get CORS, other origins are refused, natives need none, and the edge IP header sets the bucket', async () => {
  const seen = [];
  const ingest = { async accept(event, { inviteToken } = {}) { seen.push(inviteToken); return { status: 'accepted', receipt_id: 'receipt-test' }; } };
  const server = serve(ingest, { port: 0, publicMode: true, requestsPerMinute: 1, globalRequestsPerMinute: 10,
    allowedOrigins: ['https://battleforlaroma.com', 'https://battle-for-la-roma.pages.dev', 'https://html-classic.itch.zone'], clientIpHeader: 'X-Aomx-Client-IP' });
  await new Promise(resolve => server.on('listening', resolve));
  try {
    const base = `http://127.0.0.1:${server.address().port}/v1/events`;
    const preflight = await fetch(base, { method: 'OPTIONS', headers: { origin: 'https://battle-for-la-roma.pages.dev' } });
    assert.equal(preflight.status, 204);
    assert.equal(preflight.headers.get('access-control-allow-origin'), 'https://battle-for-la-roma.pages.dev');
    assert.equal(preflight.headers.get('access-control-allow-headers'), 'content-type');
    assert.equal((await fetch(base, { method: 'OPTIONS', headers: { origin: 'https://evil.example' } })).status, 403);
    const post = (ip, origin) => fetch(base, { method: 'POST', body: '{}',
      headers: { 'content-type': 'application/json', 'x-aomx-client-ip': ip, ...(origin ? { origin } : {}) } });
    const web = await post('203.0.113.1', 'https://html-classic.itch.zone');
    assert.equal(web.status, 200);
    assert.equal(web.headers.get('access-control-allow-origin'), 'https://html-classic.itch.zone');
    assert.equal((await post('203.0.113.1')).status, 429, 'one bucket per player address');
    assert.equal((await post('203.0.113.2')).status, 200, 'another player behind the same proxy is not limited');
    assert.equal((await post('203.0.113.3', 'https://evil.example')).status, 403);
    assert.deepEqual(seen, [undefined, undefined], 'public builds send no invite');
  } finally { await new Promise(resolve => server.close(resolve)); }
});
