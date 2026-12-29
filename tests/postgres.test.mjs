import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import pg from 'pg';
import { createHash } from 'node:crypto';
import { PostgresFunnel } from '../src/funnel/postgres.mjs';
import { serve } from '../src/funnel/http.mjs';
import { retention } from '../src/alpha/retention.mjs';
import { PostgresMatchStore } from '../src/multiplayer/store.mjs';
import { PostgresPocketStore } from '../src/pocket/store.mjs';
import { installHash } from '../src/pocket/identity.mjs';

const url = process.env.AOMX_TEST_DATABASE_URL;
test('Postgres preview policy excludes a client that claims public eligibility', async () => {
  const persisted = [];
  const client = {
    async query(sql, params) {
      if (sql.startsWith('select row from alpha_private.audit_events')) {
        return { rows: persisted.map(row => ({ row })) };
      }
      if (sql.startsWith('insert into alpha_private.audit_events')) persisted.push(params[7]);
      return { rows: [] };
    },
    release() {}
  };
  const pool = { async connect() { return client; }, async end() {} };
  const funnel = new PostgresFunnel(null, { pool, forceExcludeReason: 'preview_environment',
    resolveFlag: () => ({ value: true, environment: 'preview' }),
    now: () => new Date('2026-10-20T12:00:00.000Z') });
  const base = { schema_version: 1, player_id: 'player_preview_01',
    claimed_at: '2026-10-14T12:00:00.000Z', game_version: 'game-1',
    content_version: 'map-1', mode: 'solo', faction: 'regios', test_account: false, bot: false };
  const rows = [
    { ...base, type: 'game_opened', event_id: 'event_preview_open_01', local_sequence: 1 },
    { ...base, type: 'match_started', event_id: 'event_preview_start_01', match_id: 'match_preview_01', local_sequence: 2 },
    { ...base, type: 'match_completed', event_id: 'event_preview_finish_01', match_id: 'match_preview_01', local_sequence: 3, result: 'win' }
  ];
  for (const row of rows) {
    const receipt = await funnel.accept(row);
    assert.equal(receipt.status, 'excluded');
    assert.equal(receipt.reason, 'preview_environment');
  }
  assert.equal(persisted.length, 3);
  assert.ok(persisted.every(row => row.receipt.status === 'excluded'));
});

test('Postgres keeps a stable receipt across service restart and hides operator routes', { skip: !url }, async () => {
  const admin = new pg.Client({ connectionString: url, ssl: false });
  await admin.connect();
  await admin.query('drop schema if exists alpha_private cascade');
  await admin.query(`do $$ begin
    if not exists (select 1 from pg_roles where rolname='anon') then create role anon; end if;
    if not exists (select 1 from pg_roles where rolname='authenticated') then create role authenticated; end if;
    if not exists (select 1 from pg_roles where rolname='aomx_ingest') then create role aomx_ingest; end if;
    if not exists (select 1 from pg_roles where rolname='aomx_match') then create role aomx_match; end if;
    if not exists (select 1 from pg_roles where rolname='aomx_retention') then create role aomx_retention; end if;
  end $$`);
  await admin.query(fs.readFileSync(new URL('../db/001_alpha_audit.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/002_ingest_grants.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/003_publication_reading_hash.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/004_private_matches.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/005_retention.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/006_invite_rotation.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/007_pocket.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/007_pocket.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/008_pocket_rooms.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/008_pocket_rooms.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/009_pocket_board_views.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/009_pocket_board_views.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/010_pocket_points.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/010_pocket_points.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/011_pocket_duels.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/011_pocket_duels.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/012_team_matches.sql', import.meta.url), 'utf8'));
  await admin.query(fs.readFileSync(new URL('../db/012_team_matches.sql', import.meta.url), 'utf8'));
  for (const [count, fits] of [[1, false], [2, true], [4, true], [5, false]]) {
    const write = admin.query(`insert into alpha_private.match_records (match_id, players, terminal, replay, record_hash)
      values ($1, $2, '{}', '{}', 'x')`, [`team_size_${count}`, JSON.stringify(Array(count).fill({}))]);
    if (fits) await write; else await assert.rejects(write, /match_record_players/);
  }
  await admin.query("delete from alpha_private.match_records where match_id like 'team_size_%'");
  const duelGrants = await admin.query(`select
    has_table_privilege('aomx_match','alpha_private.pocket_duels','INSERT') as duel_insert,
    has_table_privilege('aomx_match','alpha_private.pocket_duels','UPDATE') as duel_update,
    has_table_privilege('aomx_match','alpha_private.pocket_duels','DELETE') as duel_delete,
    has_table_privilege('aomx_match','alpha_private.pocket_duelists','UPDATE') as duelist_update,
    has_table_privilege('aomx_retention','alpha_private.pocket_duels','DELETE') as retention_duels,
    has_table_privilege('aomx_retention','alpha_private.pocket_duelists','DELETE') as retention_duelists,
    has_table_privilege('aomx_ingest','alpha_private.pocket_duels','SELECT') as ingest_select`);
  assert.deepEqual(duelGrants.rows[0], { duel_insert: true, duel_update: false, duel_delete: false, duelist_update: true,
    retention_duels: true, retention_duelists: true, ingest_select: false }, 'migration 011 applies twice and a finished duel cannot be rewritten');
  const viewGrants = await admin.query(`select
    has_table_privilege('aomx_match','alpha_private.pocket_board_views','INSERT') as view_insert,
    has_column_privilege('aomx_match','alpha_private.pocket_board_views','views','UPDATE') as views_update,
    has_column_privilege('aomx_match','alpha_private.pocket_board_views','install_hash','UPDATE') as hash_update,
    has_table_privilege('aomx_match','alpha_private.pocket_board_views','DELETE') as view_delete,
    has_table_privilege('aomx_retention','alpha_private.pocket_board_views','SELECT') as retention_select,
    has_table_privilege('aomx_retention','alpha_private.pocket_board_views','DELETE') as retention_delete`);
  assert.deepEqual(viewGrants.rows[0], { view_insert: true, views_update: true, hash_update: false, view_delete: false,
    retention_select: true, retention_delete: true }, 'migration 009 applies twice; the host counts views and never rewrites whose they are');
  const roomGrants = await admin.query(`select
    has_table_privilege('aomx_match','alpha_private.pocket_rooms','INSERT') as room_insert,
    has_column_privilege('aomx_match','alpha_private.pocket_rooms','actions','UPDATE') as actions_update,
    has_column_privilege('aomx_match','alpha_private.pocket_rooms','seed','UPDATE') as seed_update,
    has_table_privilege('aomx_match','alpha_private.pocket_rooms','DELETE') as room_delete,
    has_table_privilege('aomx_retention','alpha_private.pocket_rooms','DELETE') as retention_delete`);
  assert.deepEqual(roomGrants.rows[0], { room_insert: true, actions_update: true, seed_update: false, room_delete: false,
    retention_delete: true }, 'migration 008 applies twice and lets the host play rooms without rewriting their seed');
  const pocketGrants = await admin.query(`select
    has_table_privilege('aomx_match','alpha_private.pocket_runs','INSERT') as run_insert,
    has_column_privilege('aomx_match','alpha_private.pocket_runs','status','UPDATE') as status_update,
    has_column_privilege('aomx_match','alpha_private.pocket_runs','recording','UPDATE') as recording_update,
    has_table_privilege('aomx_match','alpha_private.pocket_runs','DELETE') as run_delete,
    has_table_privilege('aomx_retention','alpha_private.pocket_runs','DELETE') as retention_delete,
    has_table_privilege('aomx_ingest','alpha_private.pocket_runs','SELECT') as ingest_select`);
  assert.deepEqual(pocketGrants.rows[0], { run_insert: true, status_update: true, recording_update: false,
    run_delete: false, retention_delete: true, ingest_select: false }, 'migration 007 applies twice and grants only what each role needs');
  const grants = await admin.query(`select
    has_table_privilege('aomx_ingest','alpha_private.audit_events','INSERT') as audit_insert,
    has_table_privilege('aomx_ingest','alpha_private.report_history','SELECT') as report_select,
    has_table_privilege('aomx_ingest','alpha_private.publication_days','INSERT') as publish_insert`);
  assert.deepEqual(grants.rows[0], { audit_insert: true, report_select: false, publish_insert: false });
  const matchGrants = await admin.query(`select
    has_table_privilege('aomx_match','alpha_private.invite_tokens','SELECT') as invite_select,
    has_column_privilege('aomx_match','alpha_private.invite_tokens','player_id','UPDATE') as invite_bind,
    has_table_privilege('aomx_match','alpha_private.match_records','INSERT') as record_insert,
    has_table_privilege('aomx_match','alpha_private.audit_events','SELECT') as audit_select,
    has_table_privilege('aomx_match','alpha_private.audit_events','INSERT') as audit_insert`);
  assert.deepEqual(matchGrants.rows[0], { invite_select: true, invite_bind: true,
    record_insert: true, audit_select: false, audit_insert: false });
  const retentionGrants = await admin.query(`select
    has_table_privilege('aomx_retention','alpha_private.audit_events','DELETE') as audit_delete,
    has_table_privilege('aomx_retention','alpha_private.match_records','DELETE') as match_delete,
    has_table_privilege('aomx_retention','alpha_private.invite_tokens','DELETE') as invite_delete,
    has_table_privilege('aomx_retention','alpha_private.report_history','DELETE') as report_delete,
    has_table_privilege('aomx_retention','alpha_private.publication_days','INSERT') as publication_insert`);
  assert.deepEqual(retentionGrants.rows[0], { audit_delete: true, match_delete: true,
    invite_delete: true, report_delete: false, publication_insert: false });
  await admin.end();
  const options = { resolveFlag: () => ({ value: true, environment: 'preview' }),
    now: () => new Date('2026-10-20T12:00:00.000Z'),
    supportedVersions: [{ game: 'game-1', content: 'map-1' }] };
  const funnel = new PostgresFunnel(url, options);
  try {
  const base = { schema_version: 1, player_id: 'player_alpha_01', claimed_at: '2026-10-14T12:00:00.000Z',
    game_version: 'game-1', content_version: 'map-1', mode: 'solo', faction: 'neutral', test_account: false, bot: false };
  const open = { ...base, type: 'game_opened', event_id: 'event_open_01', local_sequence: 1 };
  const start = { ...base, type: 'match_started', event_id: 'event_start_01', match_id: 'match_one_01', local_sequence: 2 };
  const finish = { ...base, type: 'match_completed', event_id: 'event_finish_01', match_id: 'match_one_01', local_sequence: 3, result: 'win' };
  assert.equal((await funnel.accept(open)).status, 'accepted');
  assert.equal((await funnel.accept(start)).status, 'accepted');
  const receipt = await funnel.accept(finish);
  assert.equal(receipt.status, 'accepted');
  await funnel.close();
  const restarted = new PostgresFunnel(url, options);
  assert.deepEqual(await restarted.accept(finish), receipt);
  assert.equal((await restarted.accept({ ...finish, event_id: 'event_finish_02', local_sequence: 4 })).reason, 'duplicate_match_event');
  assert.equal((await restarted.accept({ ...finish, event_id: 'event_bad_01', game_version: 'unknown', local_sequence: 5 })).reason, 'unsupported_game_version');
  assert.equal((await restarted.report('2026-10-24T12:00:00.000Z')).accepted_events, 3);
  const code = 'alpha_private_test_code_123456';
  const hash = createHash('sha256').update(code).digest('hex');
  await restarted.pool.query(`insert into alpha_private.invite_tokens(token_hash,label)
    values ($1,'integration test')`, [hash]);
  const invited = new PostgresFunnel(url, { ...options, requireInvite: true });
  const secondOpen = { ...open, player_id: 'player_beta_0001', event_id: 'event_beta_open_01' };
  await assert.rejects(invited.accept(secondOpen), { message: 'invite_required' });
  const badOpen = { ...secondOpen, event_id: 'event_beta_bad_01', schema_version: 99 };
  assert.equal((await invited.accept(badOpen, { inviteToken: code })).status, 'rejected');
  assert.equal((await restarted.pool.query(`select player_id from alpha_private.invite_tokens where token_hash=$1`, [hash])).rows[0].player_id, null);
  const unsupportedOpen = { ...secondOpen, event_id: 'event_beta_bad_02', game_version: 'unknown' };
  assert.equal((await invited.accept(unsupportedOpen, { inviteToken: code })).reason, 'unsupported_game_version');
  assert.equal((await restarted.pool.query(`select player_id from alpha_private.invite_tokens where token_hash=$1`, [hash])).rows[0].player_id, null);
  const futureOpen = { ...secondOpen, event_id: 'event_beta_bad_03', claimed_at: '2026-10-21T12:00:00.000Z' };
  assert.equal((await invited.accept(futureOpen, { inviteToken: code })).reason, 'clock_ahead');
  assert.equal((await restarted.pool.query(`select player_id from alpha_private.invite_tokens where token_hash=$1`, [hash])).rows[0].player_id, null);
  assert.equal((await invited.accept(secondOpen, { inviteToken: code })).status, 'accepted');
  assert.equal((await restarted.pool.query(`select player_id from alpha_private.invite_tokens where token_hash=$1`, [hash])).rows[0].player_id, secondOpen.player_id);
  await assert.rejects(invited.accept({ ...secondOpen, player_id: 'player_gamma_01' }, { inviteToken: code }), { message: 'invite_invalid' });
  await invited.close();
  // Public launch: an event without an invite is public play; one with an invite keeps every invite rule.
  const optional = new PostgresFunnel(url, { ...options, requireInvite: 'optional' });
  const publicOpen = { ...open, player_id: 'player_public_01', event_id: 'event_public_open_01' };
  assert.equal((await optional.accept(publicOpen)).status, 'accepted', 'no invite: public play');
  await assert.rejects(optional.accept({ ...secondOpen, event_id: 'event_beta_open_02', player_id: 'player_gamma_02' }, { inviteToken: code }),
    { message: 'invite_invalid' }, 'a given invite is still checked');
  await optional.close();
  const server = serve(restarted, { port: 0, publicMode: true });
  await new Promise(resolve => server.on('listening', resolve));
  const origin = `http://127.0.0.1:${server.address().port}`;
  assert.equal((await fetch(`${origin}/healthz`)).status, 200);
  assert.equal((await fetch(`${origin}/v1/audit`)).status, 404);
  assert.equal((await fetch(`${origin}/v1/report`)).status, 404);
  await new Promise(resolve => server.close(resolve));
  await restarted.close();
  } finally {
    if (!funnel.pool.ending) await funnel.close();
  }
});

test('Postgres rotates only a revoked invite for the same player', { skip: !url }, async () => {
  const store = new PostgresMatchStore(url);
  const first = 'rotation_code_A_abcdefghijklmnopqrstuvwxyz';
  const second = 'rotation_code_B_abcdefghijklmnopqrstuvwxyz';
  const third = 'rotation_code_C_abcdefghijklmnopqrstuvwxyz';
  const hashes = [first, second, third].map(code => createHash('sha256').update(code).digest('hex'));
  const player = 'rotation_player_20261021';
  try {
    for (let i = 0; i < hashes.length; i++) await store.pool.query(
      'insert into alpha_private.invite_tokens(token_hash,label) values ($1,$2)',
      [hashes[i], `rotation_test_${i}`]);
    assert.equal((await store.claimInvite(first, player)).ok, true);
    assert.equal((await store.claimInvite(second, player)).reason, 'player_already_bound');
    await store.pool.query('update alpha_private.invite_tokens set revoked=true where token_hash=$1', [hashes[0]]);
    assert.equal((await store.verifyInvite(first, player)).reason, 'invite_invalid');
    assert.equal((await store.claimInvite(second, player)).ok, true);
    assert.equal((await store.claimInvite(third, player)).reason, 'player_already_bound');
    assert.equal((await store.claimInvite(second, 'rotation_other_20261021')).reason, 'invite_invalid');
    const { rows } = await store.pool.query('select token_hash, player_id from alpha_private.invite_tokens where token_hash=any($1)', [hashes]);
    assert.deepEqual(rows.filter(row => row.player_id === player).map(row => row.token_hash).sort(), hashes.slice(0, 2).sort());
  } finally {
    await store.pool.query('delete from alpha_private.invite_tokens where token_hash=any($1)', [hashes]);
    await store.close();
  }
});

test('30-day retention and verified player deletion remove only matching live records', { skip: !url }, async () => {
  const client = new pg.Client({ connectionString: url, ssl: false });
  await client.connect();
  try {
    const players = id => JSON.stringify([{ side: 0, player_id: id },
      { side: 1, player_id: 'other_player_001' }]);
    await client.query(`insert into alpha_private.match_records
      (match_id, created_at, players, terminal, replay, record_hash)
      values ($1,$2,$3,'{}','{}','test'),($4,$5,$6,'{}','{}','test'),($7,$5,$8,'{}','{}','test')`,
    ['old_match', '2026-09-01T00:00:00Z', players('old_player_001'),
      'recent_match', '2026-10-19T00:00:00Z', players('recent_player_001'),
      'deletion_match', players('player_beta_0001')]);
    await client.query(`update alpha_private.audit_events set received_at=$1 where event_id=$2`,
      ['2026-09-01T00:00:00Z', 'event_open_01']);
    await client.query(`insert into alpha_private.invite_tokens(token_hash,label,created_at)
      values ('old_invite_hash','old invitation','2026-09-01T00:00:00Z')`);
    const now = new Date('2026-10-20T12:00:00Z');
    const preview = await retention(client, { now });
    const pocketRun = (id, hash, at) => client.query(`insert into alpha_private.pocket_runs
      (run_id, created_at, install_hash, mode, rules, seed, colonia, alias, record_hash, recording)
      values ($1,$2,$3,'pleito','pleito-1',1,'doctores','Taquero 12',$1,'{}')`, [id, at, hash]);
    await pocketRun('old_pocket', installHash('0'.repeat(32)), '2026-09-01T00:00:00Z');
    await pocketRun('recent_pocket', installHash('0'.repeat(32)), '2026-10-19T00:00:00Z');
    await pocketRun('deleted_pocket', installHash('ab'.repeat(16)), '2026-10-19T00:00:00Z');
    const pocketRoom = (code, members, at) => client.query(`insert into alpha_private.pocket_rooms
      (code, updated_at, rules, seed, seats, members) values ($1,$2,'turnos-1',7,'[]',$3)`, [code, at, JSON.stringify(members)]);
    await pocketRoom('OLDRM2', [installHash('0'.repeat(32)), null], '2026-09-01T00:00:00Z');
    await pocketRoom('NEWRM2', [installHash('0'.repeat(32)), installHash('ab'.repeat(16))], '2026-10-19T00:00:00Z');
    const view = (hash, day, at) => client.query(`insert into alpha_private.pocket_board_views
      (install_hash, day, surface, first_at) values ($1,$2,'today',$3)`, [hash, day, at]);
    await view(installHash('0'.repeat(32)), '2026-09-01', '2026-09-01T00:00:00Z');
    await view(installHash('0'.repeat(32)), '2026-10-19', '2026-10-19T00:00:00Z');
    await view(installHash('ab'.repeat(16)), '2026-10-19', '2026-10-19T00:00:00Z');
    const duel = (id, hashes, at) => client.query(`insert into alpha_private.pocket_duels
      (duel_id, created_at, rules, ranked, players, colonias, winner, ending, trophies, recording)
      values ($1,$2,'bronca-1',true,$3,'[]',0,'played','[]','{}')`, [id, at, JSON.stringify(hashes)]);
    await duel('oldduel_oldduel1', [installHash('0'.repeat(32)), installHash('1'.repeat(32))], '2026-09-01T00:00:00Z');
    await duel('newduel_newduel1', [installHash('0'.repeat(32)), installHash('ab'.repeat(16))], '2026-10-19T00:00:00Z');
    const duelist = (hash, at) => client.query(`insert into alpha_private.pocket_duelists (install_hash, updated_at) values ($1,$2)`, [hash, at]);
    await duelist(installHash('1'.repeat(32)), '2026-09-01T00:00:00Z');
    await duelist(installHash('ab'.repeat(16)), '2026-10-19T00:00:00Z');
    const planned = (await retention(client, { now })).planned;
    assert.deepEqual(planned, { match_records: 1, audit_events: 1,
      invite_tokens: 1, player_deletions: 0, pocket_runs: 1, pocket_rooms: 1, pocket_board_views: 1, pocket_duels: 1, pocket_duelists: 1 });
    assert.equal((await client.query(`select count(*)::int as n from alpha_private.match_records`)).rows[0].n, 3);
    assert.deepEqual((await retention(client, { now, apply: true })).deleted,
      { match_records: 1, audit_events: 1, invite_tokens: 1, player_deletions: 0, pocket_runs: 1, pocket_rooms: 1, pocket_board_views: 1, pocket_duels: 1, pocket_duelists: 1 });
    const byDevice = (await retention(client, { now, playerId: 'ab'.repeat(16), apply: true })).deleted;
    assert.equal(byDevice.pocket_runs, 1, 'a deletion request with the install id removes that device\'s pocket runs');
    assert.equal(byDevice.pocket_rooms, 1, 'and the rooms it played in');
    assert.equal(byDevice.pocket_board_views, 1, 'and its board views');
    assert.deepEqual([byDevice.pocket_duels, byDevice.pocket_duelists], [1, 1], 'and its live duels and trophies');
    const removal = await retention(client, { now, playerId: 'player_beta_0001', apply: true });
    assert.deepEqual(removal.deleted, { match_records: 1, audit_events: 4,
      invite_tokens: 1, player_deletions: 0, pocket_runs: 0, pocket_rooms: 0, pocket_board_views: 0, pocket_duels: 0, pocket_duelists: 0 });
    assert.deepEqual((await client.query(`select match_id from alpha_private.match_records`)).rows,
      [{ match_id: 'recent_match' }]);
    const store = new PostgresMatchStore(url);
    const deletedCode = 'alpha_private_test_code_123456';
    assert.equal((await store.claimInvite(deletedCode, 'player_beta_0001')).reason, 'invite_invalid');
    assert.equal(await store.isDeleted('player_beta_0001'), true);
    await assert.rejects(store.saveRecord({ match_id: 'late_match',
      players: [{ player_id: 'player_beta_0001', code_hash: createHash('sha256').update(deletedCode).digest('hex') },
        { player_id: 'other_player_001', code_hash: 'none' }], terminal: {}, replay: {} }),
    { message: 'participant_withdrew' });
    assert.equal((await store.getRecord('late_match')), null);
    await store.close();
  } finally { await client.end(); }
});

test('Postgres pocket store keeps one run per recording, pools ghosts and ranks each device once', { skip: !url }, async () => {
  const store = new PostgresPocketStore(url);
  try {
    await store.health();
    const run = (id, hash, score, day = '2026-12-04') => ({ id, install_hash: hash, mode: 'pleito', rules: 'pleito-1', day,
      seed: 7, colonia: 'doctores', alias: 'Taquero 12', record_hash: `rh_${id}`, recording: { id } });
    const a = installHash('1'.repeat(32));
    const b = installHash('2'.repeat(32));
    assert.equal(await store.insertRun(run('p1', a, 300)), true);
    assert.equal(await store.insertRun({ ...run('p1b', a, 300), record_hash: 'rh_p1' }), false, 'the same recording twice is refused');
    await store.insertRun(run('p2', a, 500));
    await store.insertRun(run('p3', b, 400));
    await store.insertRun(run('p4', b, 900));
    await store.finishRun('p1', { status: 'verified', score: 300, won: false, round: 4 });
    await store.finishRun('p2', { status: 'verified', score: 500, won: true, round: 6 });
    await store.finishRun('p3', { status: 'verified', score: 400, won: false, round: 5 });
    await store.finishRun('p4', { status: 'quarantined', reason: 'result_mismatch' });
    const bests = await store.dailyBests({ mode: 'pleito', rules: 'pleito-1', day: '2026-12-04' });
    assert.deepEqual(bests.map(row => [row.install_hash === a ? 'a' : 'b', row.score]).sort(), [['a', 500], ['b', 400]]);
    const today = new Intl.DateTimeFormat('en-CA', { timeZone: 'America/Mexico_City' }).format(new Date());
    assert.deepEqual(await store.playedDays({ install_hash: a, from: '2026-01-01', to: '2099-12-31' }), [today],
      'played days are Mexico City days with a verified run, counted once');
    assert.deepEqual(await store.playedDays({ install_hash: installHash('3'.repeat(32)), from: '2026-01-01', to: '2099-12-31' }), []);
    await store.recordView({ install_hash: a, day: today, surface: 'today', mode: 'pleito', rank: 4 });
    await store.recordView({ install_hash: a, day: today, surface: 'today', mode: 'pleito', rank: 2 });
    await store.recordView({ install_hash: a, day: today, surface: 'week' });
    const seen = await store.pool.query(`select surface, mode, views, best_rank from alpha_private.pocket_board_views where install_hash=$1 order by surface`, [a]);
    assert.deepEqual(seen.rows, [{ surface: 'today', mode: 'pleito', views: 2, best_rank: 2 }, { surface: 'week', mode: '', views: 1, best_rank: null }],
      'one row per device, day, surface and mode; a second look counts up');
    await store.finishRun('p3', { status: 'verified', score: 400, won: false, round: 5, points: 180 });
    assert.deepEqual((await store.pointsRows({ from: today, to: today })).map(row => [row.install_hash === b ? 'b' : 'a', row.points]), [['b', 180]],
      'La Tabla reads checked matches with points by Mexico City day');
    const read = await store.boardRead({ from: today, to: today });
    assert.deepEqual([read.looked.players, read.did_not_look.players], [1, 1], 'today\'s first-run devices, split by whether they looked');
    await store.insertGhosts([{ run_id: 'p2', mode: 'pleito', rules: 'pleito-1', round: 1, day: '2026-12-04', install_hash: a,
      alias: 'Taquero 12', colonia: 'doctores', strength: 4, board: [{ id: 'taquero', star: 1, col: 2, row: 3 }] }]);
    const pool = await store.ghostPool({ mode: 'pleito', rules: 'pleito-1', round: 1, beforeDay: null, exclude: b, limit: 10 });
    assert.deepEqual(pool.map(row => [row.run_id, row.board[0].id]), [['p2', 'taquero']]);
    assert.equal((await store.ghostPool({ mode: 'pleito', rules: 'pleito-1', round: 1, beforeDay: '2026-12-04', exclude: null, limit: 10 })).length, 0,
      "a day's own boards are not its neighbours");
    assert.equal((await store.ghostPool({ mode: 'pleito', rules: 'pleito-1', round: 1, beforeDay: null, exclude: a, limit: 10 })).length, 0);
    const room = { code: 'ROOM22', rules: 'turnos-1', seed: 9, seats: [{ faction: 'regios', ai: -1 }, { faction: 'poblanos', ai: -1 }],
      members: [a, null], actions: [], version: 0, seat: 0, turn: 1, phase: 'play', winner: -1 };
    assert.equal(await store.insertRoom(room), true);
    assert.equal(await store.insertRoom(room), false, 'a room code is used once');
    assert.equal(await store.claimSeat('ROOM22', 1, a), false, 'a device takes one seat per room');
    assert.equal(await store.claimSeat('ROOM22', 1, b), true);
    assert.equal(await store.claimSeat('ROOM22', 1, installHash('3'.repeat(32))), false, 'a taken seat stays taken');
    assert.equal(await store.updateRoom('ROOM22', 0, { actions: [{ a: 'end' }], version: 1, seat: 1, turn: 1, phase: 'play', winner: -1 }), true);
    assert.equal(await store.updateRoom('ROOM22', 0, { actions: [], version: 1, seat: 0, turn: 1, phase: 'play', winner: -1 }), false,
      'a turn on an old version is refused');
    const saved = await store.getRoom('ROOM22');
    assert.deepEqual([saved.members, saved.actions, saved.version, saved.seat, saved.seed], [[a, b], [{ a: 'end' }], 1, 1, 9]);
    assert.deepEqual((await store.roomsFor(b)).map(row => row.code), ['ROOM22']);
  } finally { await store.close(); }
});

test('Postgres keeps Bronca duels and trophies, and forgets them on request', { skip: !url }, async () => {
  const store = new PostgresPocketStore(url);
  const ids = ['duel_player_a_20261227', 'duel_player_b_20261227'];
  const [a, b] = ids.map(installHash);
  const today = new Intl.DateTimeFormat('en-CA', { timeZone: 'America/Mexico_City' }).format(new Date());
  try {
    assert.deepEqual(await store.duelist(a), { trophies: 0, won: 0, lost: 0 });
    assert.deepEqual(await store.moveTrophies(a, 30, 'win'), { trophies: 30, won: 1, lost: 0 });
    assert.deepEqual(await store.moveTrophies(a, -50, 'loss'), { trophies: 0, won: 1, lost: 1 }, 'never below zero');
    assert.deepEqual(await store.moveTrophies(b, -5, 'loss'), { trophies: 0, won: 0, lost: 1 });
    const id = 'AAAAbbbbCCCC1234';
    await store.insertDuel({ id, rules: 'bronca-1', ranked: true, players: [a, b], colonias: ['roma_norte', 'narvarte'], winner: 0, ending: 'played', trophies: [30, 0], recording: { seed: 7 } });
    const kept = await store.getDuel(id);
    assert.deepEqual([kept.players, kept.recording, kept.winner], [[a, b], { seed: 7 }, 0]);
    assert.equal(await store.duelsBetween([b, a], today), 1);
    assert.equal(await store.duelsBetween([b, a], '2020-01-01'), 0);
    assert.deepEqual((await store.duelsFor(b)).map(row => row.id), [id]);
    assert.equal(await store.getDuel('missing_missing1'), null);
  } finally { await store.close(); }
});
