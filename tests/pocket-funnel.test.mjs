import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import test from 'node:test';
import { Ingest, validate } from '../src/funnel/ingest.mjs';
import { makeReport } from '../src/funnel/report.mjs';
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

test('D5: pocket play counts like any other play, so a real player is no longer refused', () => {
  assert.equal(validate(event('pleito', { test_account: false })), null);
});

test('board_viewed: Pocket only, no match, one of four surfaces', () => {
  const look = over => event('pleito', { type: 'board_viewed', match_id: undefined, surface: 'today', ...over });
  for (const surface of ['result', 'today', 'yesterday', 'week']) assert.equal(validate(look({ surface })), null, surface);
  assert.equal(validate(look({ surface: 'leaderboard' })), 'invalid_surface');
  assert.equal(validate(look({ surface: undefined })), 'invalid_surface');
  assert.equal(validate(look({ match_id: 'pleito_0123456789ab' })), 'unexpected_match_id');
  assert.equal(validate(look({ result: 'win' })), 'unexpected_result');
  assert.equal(validate(event('pleito', { surface: 'today' })), 'invalid_surface', 'only a look has a surface');
  assert.equal(validate(look({ mode: 'solo', game_version: gameVersion, content_version: currentContentVersion })), 'invalid_context');
});

test('the report counts both games and splits returning commanders and the board read per game', () => {
  let n = 0;
  const row = (player, type, at, over = {}, pocket = true) => ({ receipt: { status: 'accepted' }, event: {
    schema_version: 1, type, event_id: `event_${String(++n).padStart(6, '0')}`, player_id: player, claimed_at: at, local_sequence: n,
    game_version: pocket ? pocketVersions[0].game : gameVersion, content_version: pocket ? pocketVersions[0].content : currentContentVersion,
    mode: pocket && type !== 'game_opened' ? 'pleito' : 'solo', faction: 'neutral', test_account: false, bot: false, ...over } });
  const match = (player, id, day, pocket = true) => [row(player, 'match_started', `${day}T10:00:00.000Z`, { match_id: id }, pocket),
    row(player, 'match_completed', `${day}T10:05:00.000Z`, { match_id: id, result: 'win' }, pocket)];
  const rows = [
    row('player_pocket_a', 'game_opened', '2026-12-01T09:00:00.000Z'), ...match('player_pocket_a', 'pleito_m1aaaaaaa', '2026-12-01'),
    row('player_pocket_a', 'board_viewed', '2026-12-01T10:06:00.000Z', { surface: 'today' }),
    ...match('player_pocket_a', 'pleito_m2aaaaaaa', '2026-12-03'),
    row('player_pocket_b', 'game_opened', '2026-12-01T09:00:00.000Z'), ...match('player_pocket_b', 'pleito_m1bbbbbbb', '2026-12-01'),
    row('player_pocket_b', 'board_viewed', '2026-12-01T10:06:00.000Z', { surface: 'result' }),
    row('player_rts_0001', 'game_opened', '2026-12-01T09:00:00.000Z', {}, false), ...match('player_rts_0001', 'solo_m1ccccccc', '2026-12-01', false)];
  const report = makeReport(rows, '2026-12-20T00:00:00.000Z');
  assert.equal(report.returning_commanders, 1, 'the Pocket player who came back counts toward the North Star');
  assert.deepEqual([report.by_game.pocket.returning_commanders, report.by_game.rts.returning_commanders], [1, 0]);
  assert.deepEqual(report.by_game.pocket.board.looked, { players: 1, returned: 1, rate: 100 });
  assert.deepEqual(report.by_game.pocket.board.did_not_look, { players: 1, returned: 0, rate: 0 }, 'the result card alone is not a look');
  assert.equal(report.by_game.pocket.board.directional, true);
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

test('minutes reached: solo only, and the report says where matches are left', () => {
  const mark = (minute, over = {}) => event('solo', { type: `match_minute_${minute}`, game_version: gameVersion, content_version: currentContentVersion, ...over });
  for (const minute of [1, 2, 3, 5, 8, 12]) assert.equal(validate(mark(minute)), null);
  assert.equal(validate(mark(4)), 'unknown_event_type');
  assert.equal(validate(mark(1, { mode: 'multiplayer' })), 'invalid_context');
  assert.equal(validate(mark(1, { result: 'win' })), 'unexpected_result');
  let n = 0;
  const row = (type, match_id, over) => ({ receipt: { status: 'accepted' }, event: event('solo', { type, match_id, event_id: `event_minute_${++n}`, local_sequence: n,
    game_version: gameVersion, content_version: currentContentVersion, test_account: false, ...over }) });
  const open = row('game_opened', undefined);
  const before = makeReport([open, row('match_started', 'solo_00000000')]);
  assert.equal(before.by_game.rts.unfinished, null);
  const report = makeReport([open, row('match_started', 'solo_old00000', { claimed_at: '2026-12-01T10:00:00.000Z' }),
    row('match_started', 'solo_aaaaaaaa'), row('match_minute_1', 'solo_aaaaaaaa'), row('match_minute_3', 'solo_aaaaaaaa'),
    row('match_started', 'solo_bbbbbbbb'), row('match_started', 'solo_cccccccc'), row('match_minute_1', 'solo_cccccccc'),
    row('match_completed', 'solo_cccccccc', { result: 'loss' })]);
  assert.deepEqual(report.by_game.rts.unfinished, { since: '2026-12-04', started: 3, without_result: 2, by_minute: { 0: 1, 3: 1 } });
});

test('a minute mark needs its match, and counts with it', () => {
  const rows = [];
  const ingest = new Ingest({ rows, append: row => rows.push(row) }, { now: () => new Date('2026-12-04T11:00:00.000Z'), resolveFlag: () => ({ value: true }) });
  const send = (type, sequence, over = {}) => ingest.accept(event('solo', { type, event_id: `event_mark_${sequence}`, local_sequence: sequence, match_id: 'solo_aaaaaaaa',
    game_version: gameVersion, content_version: currentContentVersion, test_account: false, ...over }));
  assert.equal(send('game_opened', 1, { match_id: undefined }).status, 'accepted');
  assert.equal(send('match_minute_1', 2).reason, 'missing_match_start');
  assert.equal(send('match_started', 3).status, 'accepted');
  assert.equal(send('match_minute_1', 4).status, 'accepted');
  assert.equal(send('match_minute_2', 5).status, 'accepted');
  assert.equal(send('match_minute_2', 6).reason, 'duplicate_match_event');
  assert.equal(send('match_completed', 7, { result: 'win' }).status, 'accepted');
});
