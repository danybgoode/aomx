import http from 'node:http';
import { createHash } from 'node:crypto';
import { makeReport } from './report.mjs';
import { tallyAnswer, tallyAuthorized } from './tally.mjs';

export function serve(ingest, { host = '127.0.0.1', port = 8787, publicMode = false,
  requestsPerMinute = 30, globalRequestsPerMinute = 300, campaignDecision = null, wonderDecision = null, tallyKey = null,
  allowedOrigins = [], clientIpHeader = null } = {}) {
  const traffic = new Map();
  const origins = new Set(allowedOrigins);
  const server = http.createServer(async (req, res) => {
    res.setHeader('content-type', 'application/json');
    res.setHeader('cache-control', 'no-store');
    // Browser builds (the first-party site and the itch mirror) post events cross-origin. Only those exact
    // origins get CORS; a native build sends no Origin. Any other origin is refused before the body is read.
    const origin = req.headers.origin;
    if (req.url === '/v1/events' && origin !== undefined) {
      res.setHeader('vary', 'Origin');
      if (!origins.has(origin)) {
        res.statusCode = 403;
        res.end(JSON.stringify({ error: 'origin_not_allowed' }));
        return;
      }
      res.setHeader('access-control-allow-origin', origin);
      if (req.method === 'OPTIONS') {
        res.setHeader('access-control-allow-methods', 'POST');
        res.setHeader('access-control-allow-headers', 'content-type');
        res.setHeader('access-control-max-age', '600');
        res.statusCode = 204;
        res.end();
        return;
      }
    }
    if (req.method === 'GET' && req.url === '/healthz') {
      try {
        if (typeof ingest.health === 'function') await ingest.health();
        res.end(JSON.stringify({ ok: true }));
      } catch {
        res.statusCode = 503;
        res.end(JSON.stringify({ ok: false }));
      }
      return;
    }
    if (req.method === 'GET' && req.url.startsWith('/v1/tally/') && tallyKey && ingest.pool &&
      tallyAuthorized(req.headers.authorization, tallyKey)) {
      const url = new URL(req.url, 'http://local');
      try {
        const body = await tallyAnswer(ingest.pool, url.pathname.slice('/v1/tally/'.length), url.searchParams);
        res.statusCode = body ? 200 : 404;
        res.end(JSON.stringify(body ?? { error: 'not_found' }));
      } catch {
        res.statusCode = 503;
        res.end(JSON.stringify({ error: 'service_unavailable' }));
      }
      return;
    }
    if (req.method === 'POST' && (req.url === '/v1/events' || req.url === '/v1/campaign/flag' && campaignDecision || req.url === '/v1/modes/flag' && wonderDecision)) {
      try {
        if (publicMode) {
          // Behind the edge every request comes from Caddy; it passes the player's address in a header.
          const forwarded = clientIpHeader ? req.headers[clientIpHeader.toLowerCase()] : undefined;
          const ip = typeof forwarded === 'string' && forwarded.length <= 64 ? forwarded : req.socket.remoteAddress ?? 'unknown';
          const invite = req.headers['x-aomx-invite-code'];
          const key = typeof invite === 'string' && /^[A-Za-z0-9_-]{24,80}$/.test(invite) ?
            `invite:${createHash('sha256').update(invite).digest('hex')}` : `ip:${ip}`;
          const minute = Math.floor(Date.now() / 60_000);
          const bump = k => {
            const bucket = traffic.get(k);
            const count = bucket?.minute === minute ? bucket.count + 1 : 1;
            traffic.set(k, { minute, count });
            return count;
          };
          const count = bump(key);
          const globalCount = bump('global');
          if (traffic.size > 10000) for (const [key, value] of traffic) if (value.minute < minute) traffic.delete(key);
          if (count > requestsPerMinute || globalCount > globalRequestsPerMinute) {
            res.statusCode = 429;
            res.end(JSON.stringify({ error: 'rate_limited' }));
            return;
          }
        }
        const chunks = [];
        let size = 0;
        for await (const chunk of req) {
          size += chunk.length;
          if (size > (req.url === '/v1/events' ? 16_384 : 1024)) throw new Error('payload_too_large');
          chunks.push(chunk);
        }
        const payload = JSON.parse(Buffer.concat(chunks).toString('utf8'));
        if (req.url === '/v1/campaign/flag' || req.url === '/v1/modes/flag') {
          if (!payload || typeof payload !== 'object' || Array.isArray(payload) ||
            Object.keys(payload).length !== 1 || typeof payload.player_id !== 'string') {
            res.statusCode = 400;
            res.end(JSON.stringify({ error: 'invalid_request' }));
            return;
          }
          await ingest.authorizeCampaign(payload.player_id, req.headers['x-aomx-invite-code']);
          res.end(JSON.stringify(await (req.url === '/v1/modes/flag' ? wonderDecision : campaignDecision)(payload.player_id)));
        } else {
          const receipt = await ingest.accept(payload, { inviteToken: req.headers['x-aomx-invite-code'] });
          res.statusCode = receipt.status === 'rejected' ? 422 : 200;
          res.end(JSON.stringify(receipt));
        }
      } catch (error) {
        res.statusCode = error.statusCode ?? (error.message === 'payload_too_large' ? 413 : error instanceof SyntaxError ? 400 : 503);
        res.end(JSON.stringify({ error: error.statusCode === 401 ? error.message :
          error.message === 'payload_too_large' ? error.message : error instanceof SyntaxError ? 'invalid_json' : 'service_unavailable' }));
      }
    } else if (!publicMode && req.method === 'GET' && req.url === '/v1/audit') {
      res.end(JSON.stringify(ingest.store.rows));
    } else if (!publicMode && req.method === 'GET' && req.url === '/v1/report') {
      res.end(JSON.stringify(makeReport(ingest.store.rows)));
    } else {
      res.statusCode = 404;
      res.end(JSON.stringify({ error: 'not_found' }));
    }
  });
  server.listen(port, host);
  return server;
}
