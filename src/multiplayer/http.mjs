import http from 'node:http';
import { createHash } from 'node:crypto';
import { isIP } from 'node:net';
import { gzip } from 'node:zlib';

const MAX_BODY = 16384;

function send(res, status, body) {
  const bytes = Buffer.from(JSON.stringify(body));
  const write = (data, headers = {}) => {
    if (res.destroyed) return;
    res.writeHead(status, { 'content-type': 'application/json; charset=utf-8',
      'content-length': data.length, 'cache-control': 'no-store',
      'x-content-type-options': 'nosniff', ...headers });
    res.end(data);
  };
  // The board goes out five times a second to every player, and packed it is about a fifth of the size.
  if (bytes.length < 2048 || !/\bgzip\b/.test(res.req?.headers['accept-encoding'] ?? '')) return write(bytes);
  gzip(bytes, { level: 1 }, (error, packed) => error ? write(bytes)
    : write(packed, { 'content-encoding': 'gzip', vary: 'Origin, Accept-Encoding' }));
}

async function readJson(req, limit = MAX_BODY) {
  if (!req.headers['content-type']?.startsWith('application/json')) throw Object.assign(new Error('json_required'), { statusCode: 415 });
  let text = '';
  for await (const chunk of req) {
    text += chunk;
    if (Buffer.byteLength(text) > limit) throw Object.assign(new Error('body_too_large'), { statusCode: 413 });
  }
  try {
    const data = JSON.parse(text);
    if (!data || Array.isArray(data) || typeof data !== 'object') throw new Error();
    return data;
  } catch { throw Object.assign(new Error('invalid_json'), { statusCode: 400 }); }
}

export function serveMatch(session, { host = '127.0.0.1', port = 8790,
  trustProxyClientIp = false, allowedWebOrigins = [], pocket = null, duels = null } = {}) {
  if (!Array.isArray(allowedWebOrigins)) throw new Error('allowedWebOrigins must be an array of exact HTTP(S) origins');
  const allowedOrigins = new Set();
  for (const origin of allowedWebOrigins) {
    let parsed;
    try { parsed = new URL(origin); } catch { throw new Error('allowedWebOrigins must contain exact HTTP(S) origins'); }
    if (parsed.origin !== origin || !['http:', 'https:'].includes(parsed.protocol) || allowedOrigins.has(origin)) {
      throw new Error('allowedWebOrigins must contain unique exact HTTP(S) origins without paths');
    }
    allowedOrigins.add(origin);
  }
  const hits = new Map();
  const server = http.createServer(async (req, res) => {
    const path = new URL(req.url ?? '/', 'http://local').pathname;
    const origin = req.headers.origin;
    res.setHeader('vary', 'Origin');
    if (origin !== undefined) {
      if (!allowedOrigins.has(origin)) {
        return send(res, 403, { ok: false, reason: 'origin_denied' });
      }
      res.setHeader('access-control-allow-origin', origin);
      if (req.method === 'OPTIONS') {
        const requestedMethod = req.headers['access-control-request-method'];
        const allowedMethods = {
          '/v1/match/create': 'POST', '/v1/match/join': 'POST', '/v1/match/state': 'GET',
          '/v1/match/order': 'POST', '/v1/match/replay': 'POST',
          '/v1/match/seat': 'POST', '/v1/match/begin': 'POST',
          '/v1/match/replay/frame': 'POST',
          '/v1/match/pocket/start': 'POST', '/v1/match/pocket/submit': 'POST', '/v1/match/pocket/board': 'POST', '/v1/match/pocket/week': 'POST', '/v1/match/pocket/tabla': 'POST',
          '/v1/match/pocket/room/create': 'POST', '/v1/match/pocket/room/join': 'POST', '/v1/match/pocket/room/state': 'POST',
          '/v1/match/pocket/room/turn': 'POST', '/v1/match/pocket/room/mine': 'POST',
          '/v1/match/pocket/bronca': 'POST', '/v1/match/pocket/bronca/replay': 'POST',
          '/v1/match/pocket/challenge': 'POST', '/v1/match/pocket/name/give': 'POST', '/v1/match/pocket/name/take': 'POST',
        };
        const requestedHeaders = (req.headers['access-control-request-headers'] ?? '').toLowerCase()
          .split(',').map(header => header.trim()).filter(Boolean);
        if (requestedMethod !== allowedMethods[path] || requestedHeaders.some(header =>
          !['content-type', 'x-aomx-match-token', 'x-aomx-replay-token'].includes(header))) {
          return send(res, 403, { ok: false, reason: 'preflight_denied' });
        }
        res.writeHead(204, {
          'access-control-allow-methods': requestedMethod,
          'access-control-allow-headers': requestedHeaders.join(', '),
          'access-control-max-age': '600', 'cache-control': 'no-store',
        });
        return res.end();
      }
    }
    const now = Date.now();
    const minute = Math.floor(now / 60000);
    const bump = key => {
      const previous = hits.get(key);
      const count = previous?.minute === minute ? previous.count + 1 : 1;
      hits.set(key, { minute, count });
      return count;
    };
    const limited = (credential, limit) => {
      const identity = typeof credential === 'string' && /^[A-Za-z0-9_-]{24,100}$/.test(credential)
        ? `credential:${createHash('sha256').update(credential).digest('hex')}`
        : `invalid:${req.socket.remoteAddress ?? 'unknown'}`;
      return bump(`${path}|${identity}`) > limit;
    };
    const proxyIp = req.headers['x-aomx-client-ip'];
    const source = trustProxyClientIp && typeof proxyIp === 'string' && isIP(proxyIp)
      ? proxyIp : req.socket.remoteAddress ?? 'unknown';
    const limitedSource = limit => bump(`${path}|source:${source}`) > limit;
    if (bump('global') > 3000) return send(res, 429, { ok: false, reason: 'rate_limited' });
    if (hits.size > 10000) for (const [key, value] of hits) if (value.minute < minute) hits.delete(key);
    try {
      if (req.method === 'GET' && path === '/healthz') {
        return send(res, 200, { ok: true, service: 'aomx-match', status: session.status, matches: session.matches ?? (session.status === 'playing' ? 1 : 0), ...(duels ? { duels: duels.size } : {}) });
      }
      if (req.method === 'POST' && path === '/v1/match/create' && typeof session.create === 'function') {
        if (limitedSource(5)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        const answer = await session.create(await readJson(req));
        return send(res, answer.statusCode ?? (answer.ok ? 200 : 400), answer);
      }
      if (req.method === 'POST' && path === '/v1/match/join') {
        if (limitedSource(30)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        const body = await readJson(req);
        if (limited(body.invite_code, 30)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        const answer = await session.join(body);
        return send(res, answer.statusCode ?? (answer.ok ? 200 : 400), answer);
      }
      if (req.method === 'GET' && path === '/v1/match/state') {
        if (limitedSource(2400)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        if (limited(req.headers['x-aomx-match-token'], 2400)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        const answer = await session.state(req.headers['x-aomx-match-token']);
        return send(res, answer.statusCode ?? (answer.ok ? 200 : 400), answer);
      }
      if (req.method === 'POST' && path === '/v1/match/order') {
        if (limitedSource(600)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        if (limited(req.headers['x-aomx-match-token'], 600)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        const answer = await session.order(req.headers['x-aomx-match-token'], await readJson(req));
        return send(res, answer.statusCode ?? (answer.ok ? 200 : 400), answer);
      }
      // Two against two: pick a chair, and start with whoever came.
      if (req.method === 'POST' && ['/v1/match/seat', '/v1/match/begin'].includes(path) && typeof session.sit === 'function') {
        if (limitedSource(240)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        const token = req.headers['x-aomx-match-token'];
        if (limited(token, 60)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        const body = await readJson(req);
        const answer = await (path.endsWith('seat') ? session.sit(token, body.side) : session.begin(token));
        return send(res, answer.statusCode ?? (answer.ok ? 200 : 400), answer);
      }
      if (req.method === 'POST' && path === '/v1/match/replay') {
        if (limitedSource(30)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        const body = await readJson(req);
        if (limited(body.invite_code, 30)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        const answer = await session.replay(body.invite_code, body.player_id, body.match_id);
        return send(res, answer.statusCode ?? (answer.ok ? 200 : 400), answer);
      }
      if (req.method === 'POST' && path === '/v1/match/replay/frame') {
        if (limitedSource(600)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        const token = req.headers['x-aomx-replay-token'];
        if (limited(token, 600)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        const body = await readJson(req);
        const answer = await session.replayFrame(token, body.frame_index);
        return send(res, answer.statusCode ?? (answer.ok ? 200 : 400), answer);
      }
      // La Roma Pocket: ghost boards, the daily run and verified leaderboards (#27 S2).
      if (pocket && req.method === 'GET' && path.startsWith('/v1/match/pocket/run/')) {
        if (limitedSource(120)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        const page = await pocket.page(path.slice('/v1/match/pocket/run/'.length), req.headers['accept-language']);
        if (!page.html) return send(res, page.statusCode, { ok: false, reason: page.statusCode === 503 ? 'verify_unavailable' : 'not_found' });
        const bytes = Buffer.from(page.html);
        res.writeHead(200, { 'content-type': 'text/html; charset=utf-8', 'content-length': bytes.length,
          'cache-control': 'public, max-age=300', 'x-content-type-options': 'nosniff', 'referrer-policy': 'no-referrer', vary: 'Origin, Accept-Language',
          'content-security-policy': "default-src 'none'; style-src 'unsafe-inline'; base-uri 'none'; form-action 'none'; frame-ancestors 'none'" });
        return res.end(bytes);
      }
      const pocketRoutes = { '/v1/match/pocket/start': ['start', 60, MAX_BODY], '/v1/match/pocket/submit': ['submit', 20, 81920],
        '/v1/match/pocket/board': ['board', 60, MAX_BODY], '/v1/match/pocket/week': ['week', 60, MAX_BODY], '/v1/match/pocket/tabla': ['tabla', 60, MAX_BODY],
        // 30 Turnos rooms between friends (#34 S2).
        '/v1/match/pocket/room/create': ['roomCreate', 10, MAX_BODY], '/v1/match/pocket/room/join': ['roomJoin', 30, MAX_BODY],
        '/v1/match/pocket/room/state': ['roomState', 120, MAX_BODY], '/v1/match/pocket/room/turn': ['roomTurn', 30, 65536],
        '/v1/match/pocket/room/mine': ['roomMine', 60, MAX_BODY],
        '/v1/match/pocket/bronca': ['bronca', 60, MAX_BODY], '/v1/match/pocket/bronca/replay': ['broncaReplay', 60, MAX_BODY],
        '/v1/match/pocket/challenge': ['challenge', 60, MAX_BODY], '/v1/match/pocket/name/give': ['nameGive', 10, MAX_BODY],
        // Guessing a name's code: ten tries a minute for a device, fifty for a whole address.
        '/v1/match/pocket/name/take': ['nameTake', 10, MAX_BODY] };
      if (pocket && req.method === 'POST' && pocketRoutes[path]) {
        const [method, limit, bodyLimit] = pocketRoutes[path];
        if (limitedSource(limit * 5)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        const body = await readJson(req, bodyLimit);
        if (limited(body.install_id, limit)) return send(res, 429, { ok: false, reason: 'rate_limited' });
        const answer = await pocket[method](body);
        const { statusCode, ...rest } = answer;
        return send(res, statusCode ?? (answer.ok ? 200 : 400), rest);
      }
      return send(res, 404, { ok: false, reason: 'not_found' });
    } catch (error) {
      if (error.statusCode) return send(res, error.statusCode, { ok: false, reason: error.message });
      if (process.env.AOMX_DEBUG_MATCH === '1') process.stderr.write(`${error.stack}\n`);
      process.stderr.write(`match request failed: ${error.code ?? error.name ?? 'error'}\n`);
      return send(res, 503, { ok: false, reason: 'service_unavailable' });
    }
  });
  // Bronca en la Glorieta: live duels over a WebSocket on the same port and origins.
  duels?.attach(server, { allowedOrigins, trustProxyClientIp });
  server.listen(port, host);
  return server;
}
