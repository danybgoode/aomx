import { createHash } from 'node:crypto';
import { installHash } from '../pocket/identity.mjs';

const DAYS = 30;
const PLAYER = /^[A-Za-z0-9_-]{8,100}$/;

export async function retention(client, { now = new Date(), playerId = null, apply = false } = {}) {
  if (!(now instanceof Date) || Number.isNaN(now.valueOf())) throw new Error('invalid_retention_clock');
  if (playerId !== null && !PLAYER.test(playerId)) throw new Error('invalid_player_id');
  const cutoff = new Date(now.getTime() - DAYS * 86400_000);
  const matchFilter = playerId === null ? 'created_at < $1' : 'players @> $1::jsonb';
  const auditFilter = playerId === null ? 'received_at < $1' : 'player_id = $1';
  const parameter = playerId === null ? cutoff : playerId;
  const matchParameter = playerId === null ? cutoff : JSON.stringify([{ player_id: playerId }]);
  // Pocket runs and their ghosts (deleted with them) follow the same 30 days; a
  // deletion request names the device's install id.
  const pocketFilter = playerId === null ? 'created_at < $1' : 'install_hash = $1';
  const pocketParameter = playerId === null ? cutoff : installHash(playerId);
  // Board views (slice 38) follow the runs: 30 days, or with the device's deletion request.
  const viewFilter = playerId === null ? 'first_at < $1' : 'install_hash = $1';
  // 30 Turnos rooms go 30 days after their last move, or with any member's deletion request.
  const roomFilter = playerId === null ? 'updated_at < $1' : 'members @> jsonb_build_array($1::text)';
  const roomParameter = playerId === null ? cutoff : installHash(playerId);
  // Bronca duels go after 30 days or with either player's deletion request; trophies after 30 days without playing.
  const duelFilter = playerId === null ? 'created_at < $1' : 'players @> jsonb_build_array($1::text)';
  const duelistFilter = playerId === null ? 'updated_at < $1' : 'install_hash = $1';
  const count = async (table, where, value) => Number((await client.query(
    `select count(*)::int as count from alpha_private.${table} where ${where}`, [value])).rows[0].count);
  const planned = {
    match_records: await count('match_records', matchFilter, matchParameter),
    audit_events: await count('audit_events', auditFilter, parameter),
    invite_tokens: await count('invite_tokens', playerId === null ? 'created_at < $1' : 'player_id = $1', parameter),
    player_deletions: playerId === null ? await count('player_deletions', 'deleted_at < $1', cutoff) : 0,
    pocket_runs: await count('pocket_runs', pocketFilter, pocketParameter),
    pocket_rooms: await count('pocket_rooms', roomFilter, roomParameter),
    pocket_board_views: await count('pocket_board_views', viewFilter, pocketParameter),
    pocket_duels: await count('pocket_duels', duelFilter, pocketParameter),
    pocket_duelists: await count('pocket_duelists', duelistFilter, pocketParameter)
  };
  if (!apply) return { ok: true, applied: false, cutoff: cutoff.toISOString(), planned };
  await client.query('begin');
  try {
    await client.query('select pg_advisory_xact_lock(601103, 1)');
    if (playerId !== null) {
      // Match save and funnel acceptance use this lock too. The marker is kept
      // for 30 days, longer than the maximum live match and replay lifetime.
      const playerHash = createHash('sha256').update(playerId).digest('hex');
      await client.query(`insert into alpha_private.player_deletions(player_hash, deleted_at)
        values ($1,$2) on conflict (player_hash) do update set deleted_at=excluded.deleted_at`,
      [playerHash, now]);
    }
    const deleted = {
      match_records: (await client.query(`delete from alpha_private.match_records where ${matchFilter}`, [matchParameter])).rowCount,
      audit_events: (await client.query(`delete from alpha_private.audit_events where ${auditFilter}`, [parameter])).rowCount,
      invite_tokens: (await client.query(`delete from alpha_private.invite_tokens where ${playerId === null ? 'created_at < $1' : 'player_id = $1'}`, [parameter])).rowCount,
      player_deletions: playerId === null ? (await client.query(
        'delete from alpha_private.player_deletions where deleted_at < $1', [cutoff])).rowCount : 0,
      pocket_runs: (await client.query(`delete from alpha_private.pocket_runs where ${pocketFilter}`, [pocketParameter])).rowCount,
      pocket_rooms: (await client.query(`delete from alpha_private.pocket_rooms where ${roomFilter}`, [roomParameter])).rowCount,
      pocket_board_views: (await client.query(`delete from alpha_private.pocket_board_views where ${viewFilter}`, [pocketParameter])).rowCount,
      pocket_duels: (await client.query(`delete from alpha_private.pocket_duels where ${duelFilter}`, [pocketParameter])).rowCount,
      pocket_duelists: (await client.query(`delete from alpha_private.pocket_duelists where ${duelistFilter}`, [pocketParameter])).rowCount
    };
    await client.query('commit');
    return { ok: true, applied: true, cutoff: cutoff.toISOString(), deleted };
  } catch (error) {
    await client.query('rollback');
    throw error;
  }
}
