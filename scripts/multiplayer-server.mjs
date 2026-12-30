import { createFlagProvider } from '@golden-frijoles/sdk';
import { resolve } from 'node:path';
import { GodotMatchWorker } from '../src/multiplayer/worker.mjs';
import { PostgresMatchStore } from '../src/multiplayer/store.mjs';
import { MatchSession } from '../src/multiplayer/session.mjs';
import { PublicRoomHub } from '../src/multiplayer/rooms.mjs';
import { serveMatch } from '../src/multiplayer/http.mjs';
import { PocketService } from '../src/pocket/service.mjs';
import { PostgresPocketStore } from '../src/pocket/store.mjs';
import { DuelHub } from '../src/pocket/duels.mjs';
import { GodotPocketVerifier } from '../src/pocket/verifier.mjs';

const databaseUrl = process.env.AOMX_MATCH_DATABASE_URL;
const godotBin = process.env.AOMX_GODOT_BIN;
const gamePath = resolve(process.env.AOMX_GAME_PATH ?? 'game');
const environment = process.env.GOLDEN_FRIJOLES_ENVIRONMENT;
if (!databaseUrl || !godotBin || !['preview', 'production'].includes(environment)) {
  throw new Error('AOMX_MATCH_DATABASE_URL, AOMX_GODOT_BIN and preview/production environment are required');
}
const store = new PostgresMatchStore(databaseUrl);
await store.health();
const provider = process.env.GOLDEN_FRIJOLES_FLAG_READ_KEY ? createFlagProvider({
  baseUrl: process.env.GOLDEN_FRIJOLES_URL,
  flagReadKey: process.env.GOLDEN_FRIJOLES_FLAG_READ_KEY,
  environment
}) : null;
if (provider) {
  const status = await provider.initialize();
  if (!status.ok) process.stderr.write(`match flag provider unavailable: ${status.errorCode}; admission closed\n`);
}
const evaluateAdmission = playerId => Boolean(provider?.resolveBooleanEvaluation(
  'multiplayer.private_match_enabled', false, { targetingKey: playerId }).value);
const workerFactory = () => new GodotMatchWorker({ godotBin, gamePath }).start();
const privateSession = new MatchSession({ store, evaluateAdmission, workerFactory });
const session = process.env.AOMX_PUBLIC_ROOMS_ENABLED === '1'
  ? new PublicRoomHub({ legacySession: privateSession, records: store, workerFactory })
  : privateSession;
// Each pocket mode answers only while its `pocket.<mode>_enabled` flag serves true (default off).
// Without migration 007 the pocket routes stay closed instead of failing the match host.
let pocket = null;
let duels = null;
const pocketStore = new PostgresPocketStore(databaseUrl);
try {
  await pocketStore.health();
  const isEnabled = (mode, installHash) => Boolean(provider?.resolveBooleanEvaluation(
    `pocket.${mode}_enabled`, false, { targetingKey: installHash }).value);
  pocket = new PocketService({ store: pocketStore, verifier: new GodotPocketVerifier({ godotBin, gamePath }),
    // A whole RTS match takes longer to play again, and Pocket's players shouldn't wait behind it.
    rtsVerifier: new GodotPocketVerifier({ godotBin, gamePath, timeoutMs: 240000, yielding: true }), isEnabled });
  // Results of live duels get their own checker, so a leaderboard queue never holds up an ending.
  duels = new DuelHub({ store: pocketStore, verifier: new GodotPocketVerifier({ godotBin, gamePath }), isEnabled });
  pocket.duels = duels;
} catch (error) {
  process.stderr.write(`pocket store unavailable (${error.code ?? error.name}); pocket routes closed\n`);
  await pocketStore.close();
}
const server = serveMatch(session, { pocket, duels, host: '0.0.0.0', port: Number(process.env.AOMX_MATCH_PORT ?? 8790),
  trustProxyClientIp: process.env.AOMX_TRUST_PROXY_CLIENT_IP === '1',
  allowedWebOrigins: (process.env.AOMX_MATCH_WEB_ORIGINS ?? process.env.AOMX_MATCH_WEB_ORIGIN ?? '')
    .split(',').map(origin => origin.trim()).filter(Boolean) });
server.on('listening', () => process.stdout.write(`aomx match listening on ${server.address().port}\n`));
async function stop() { duels?.close(); server.close(); session.close(); provider?.shutdown(); await store.close(); if (pocket) await pocketStore.close(); }
process.once('SIGINT', stop);
process.once('SIGTERM', stop);
