import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { validate } from '../src/funnel/ingest.mjs';
import { gameVersion, currentContentVersion, pocketModes, pocketVersions } from '../src/alpha/versions.mjs';

const event = (mode, over = {}) => ({ schema_version: 1, type: 'match_started', event_id: 'event_pocket_0001', player_id: 'player_pocket_01',
  match_id: 'pleito_0123456789ab', claimed_at: '2026-12-04T10:00:00.000Z', local_sequence: 2, game_version: pocketVersions[0].game,
  content_version: pocketVersions[0].content, mode, faction: 'neutral', test_account: true, bot: false, ...over });

test('every pocket mode reports starts and finishes with its own name', () => {
  for (const mode of pocketModes) {
    assert.equal(validate(event(mode)), null, mode);
    assert.equal(validate(event(mode, { type: 'match_completed', result: 'win' })), null, mode);
  }
});

test('pocket play stays test-tagged until it is decided how it counts', () => {
  assert.equal(validate(event('pleito', { test_account: false })), 'pocket_measurement_undecided');
});

test('pocket and skirmish versions never mix', () => {
  assert.equal(validate(event('pleito', { game_version: gameVersion, content_version: currentContentVersion })), 'invalid_context');
  assert.equal(validate(event('solo')), 'invalid_context');
});

test('the client and the server agree on modes and versions', () => {
  const read = path => readFileSync(new URL(`../game/${path}`, import.meta.url), 'utf8');
  for (const mode of pocketModes) assert(read('pocket/pocket_main.gd').includes(`"id": "${mode}"`), mode);
  assert(read('pocket/pocket_main.gd').includes(`GAME_VERSION := "${pocketVersions.at(-1).game}"`));
  assert.equal(JSON.parse(read('content/canon.v1.json')).canon_id, pocketVersions.at(-1).content);
});
