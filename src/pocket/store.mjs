import pg from 'pg';

/** In-memory store for tests and the local integration run. Same contract as Postgres. */
export class MemoryPocketStore {
  constructor() { this.runs = new Map(); this.ghosts = []; this.hashes = new Set(); }
  async health() { return true; }
  async insertRun(run) {
    if (this.hashes.has(run.record_hash)) return false;
    this.hashes.add(run.record_hash);
    this.runs.set(run.id, { ...run, status: 'pending', at: Date.now() + this.runs.size });
    return true;
  }
  async finishRun(id, patch) { Object.assign(this.runs.get(id), patch); }
  async matchFinished(hash, matchId) {
    return [...this.runs.values()].some(run => run.install_hash === hash && run.status === 'verified' && run.recording.match_id === matchId && !run.recording.unfinished);
  }
  async replaceUnfinished(hash, matchId, keep) {
    for (const run of this.runs.values()) {
      if (run.install_hash === hash && run.id !== keep && run.recording.match_id === matchId && run.recording.unfinished) run.points = null;
    }
  }
  async pointsRows({ from, to }) {
    return [...this.runs.values()].filter(run => run.status === 'verified' && Number.isFinite(run.points) &&
      run.played_day >= from && run.played_day <= to)
      .map(run => ({ install_hash: run.install_hash, mode: run.mode, colonia: run.colonia, points: run.points, day: run.played_day, at: run.at, unfinished: Boolean(run.recording.unfinished) }));
  }
  async getRun(id) { return this.runs.get(id) ?? null; }
  async insertGhosts(rows) { this.ghosts.push(...rows.map(row => ({ ...row }))); }
  async ghostPool({ mode, rules, round, beforeDay, exclude, limit }) {
    return this.ghosts.filter(row => row.mode === mode && row.rules === rules && row.round === round &&
      (!beforeDay || row.day < beforeDay) && row.install_hash !== exclude).slice(-limit);
  }
  async dailyBests({ mode, rules, day }) {
    const best = new Map();
    for (const run of this.runs.values()) {
      if (run.mode !== mode || run.rules !== rules || run.day !== day || run.status !== 'verified') continue;
      const seen = best.get(run.install_hash);
      if (!seen || run.score > seen.score) best.set(run.install_hash, run);
    }
    return [...best.values()].map(({ install_hash, alias, colonia, score, won, at, recording }) => ({ install_hash, alias, colonia, score, won, at, unfinished: Boolean(recording.unfinished) }));
  }
  async recordView({ install_hash, day, surface, mode = '', rank = null }) {
    this.views ??= new Map();
    const key = [install_hash, day, surface, mode].join('|');
    const seen = this.views.get(key);
    if (seen) {
      seen.views += 1;
      if (rank !== null) seen.best_rank = seen.best_rank === null ? rank : Math.min(seen.best_rank, rank);
    } else this.views.set(key, { install_hash, day, surface, mode, views: 1, best_rank: rank });
  }
  async boardRead({ from, to, today = null }) { return boardRead([...this.runs.values()].filter(run => !run.recording.unfinished), this.views?.values() ?? [], { from, to, today }); }
  async playedDays({ install_hash, from, to }) {
    const days = new Set();
    for (const run of this.runs.values()) {
      if (run.install_hash === install_hash && run.status === 'verified' && !run.recording.unfinished && run.played_day >= from && run.played_day <= to) days.add(run.played_day);
    }
    return [...days].sort();
  }
  async insertRoom(room) {
    this.rooms ??= new Map();
    if (this.rooms.has(room.code)) return false;
    this.rooms.set(room.code, structuredClone({ ...room, updated_at: Date.now() + this.rooms.size }));
    return true;
  }
  async getRoom(code) { const room = this.rooms?.get(code); return room ? structuredClone(room) : null; }
  async claimSeat(code, seat, hash) {
    const room = this.rooms?.get(code);
    if (!room || room.members[seat] !== null || room.members.includes(hash)) return false;
    room.members[seat] = hash;
    return true;
  }
  async updateRoom(code, version, patch) {
    const room = this.rooms?.get(code);
    if (!room || room.version !== version) return false;
    Object.assign(room, structuredClone(patch), { updated_at: Date.now() + this.rooms.size });
    return true;
  }
  async roomsFor(hash) {
    return [...(this.rooms?.values() ?? [])].filter(room => room.members.includes(hash))
      .sort((a, b) => b.updated_at - a.updated_at).map(room => structuredClone(room));
  }
  async duelist(hash) { return { trophies: 0, won: 0, lost: 0, ...(this.duelists?.get(hash) ?? {}) }; }
  async moveTrophies(hash, change, outcome) {
    this.duelists ??= new Map();
    const row = await this.duelist(hash);
    row.trophies = Math.max(0, row.trophies + change);
    if (outcome === 'win') row.won += 1;
    if (outcome === 'loss') row.lost += 1;
    this.duelists.set(hash, row);
    return row;
  }
  async insertDuel(duel) { (this.duelRows ??= new Map()).set(duel.id, structuredClone({ ...duel, at: Date.now() + this.duelRows.size })); }
  async getDuel(id) { const row = this.duelRows?.get(id); return row ? structuredClone(row) : null; }
  async duelsBetween(hashes, day) {
    return [...(this.duelRows?.values() ?? [])].filter(row => row.ranked && row.day === day && hashes.every(hash => row.players.includes(hash))).length;
  }
  async duelsFor(hash) {
    return [...(this.duelRows?.values() ?? [])].filter(row => row.players.includes(hash)).sort((a, b) => b.at - a.at).slice(0, 10).map(row => structuredClone(row));
  }
  async close() {}
}

export class PostgresPocketStore {
  constructor(connectionString, { pool } = {}) {
    if (!connectionString && !pool) throw new Error('pocket database is required');
    const host = connectionString ? new URL(connectionString).hostname : '';
    this.pool = pool ?? new pg.Pool({ connectionString, max: 2, connectionTimeoutMillis: 5000,
      ssl: ['localhost', '127.0.0.1', 'postgres'].includes(host) ? false : { rejectUnauthorized: true } });
  }

  async health() { await this.pool.query('select 1 from alpha_private.pocket_runs limit 1'); return true; }

  async insertRun(run) {
    const result = await this.pool.query(`insert into alpha_private.pocket_runs
      (run_id, install_hash, mode, rules, day, seed, colonia, alias, record_hash, recording)
      values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) on conflict (record_hash) do nothing`,
    [run.id, run.install_hash, run.mode, run.rules, run.day, run.seed, run.colonia, run.alias, run.record_hash, run.recording]);
    return result.rowCount === 1;
  }

  async finishRun(id, { status, reason = null, score = null, won = null, round = null, points = null }) {
    await this.pool.query(`update alpha_private.pocket_runs set status=$2, reason=$3, score=$4, won=$5,
      reached_round=$6, points=$7, checked_at=now() where run_id=$1`, [id, status, reason, score, won, round, points]);
  }

  async matchFinished(hash, matchId) {
    const { rowCount } = await this.pool.query(`select 1 from alpha_private.pocket_runs where install_hash=$1 and mode='rts' and status='verified'
      and recording->>'match_id'=$2 and recording->'unfinished' is null limit 1`, [hash, matchId]);
    return rowCount > 0;
  }

  /** What a match left halfway had earned stops counting once `keep` brings more of the same match. */
  async replaceUnfinished(hash, matchId, keep) {
    await this.pool.query(`update alpha_private.pocket_runs set points=null where install_hash=$1 and mode='rts' and run_id<>$3
      and recording->>'match_id'=$2 and recording->'unfinished' is not null`, [hash, matchId, keep]);
  }

  /** La Tabla: every checked match with points on Mexico City days [from, to]. */
  async pointsRows({ from, to }) {
    const { rows } = await this.pool.query(`select install_hash, mode, colonia, points, recording->'unfinished' is not null as unfinished,
        to_char(created_at at time zone 'America/Mexico_City', 'YYYY-MM-DD') as day, extract(epoch from created_at) as at
      from alpha_private.pocket_runs
      where status='verified' and points is not null
        and created_at >= ($1::date - interval '1 day') and created_at < ($2::date + interval '2 day')`, [from, to]);
    return rows.map(row => ({ ...row, at: Number(row.at) })).filter(row => row.day >= from && row.day <= to);
  }

  async getRun(id) {
    const { rows } = await this.pool.query(`select run_id, install_hash, mode, colonia, alias, status, recording, score, won, to_char(day, 'YYYY-MM-DD') as day
      from alpha_private.pocket_runs where run_id=$1`, [id]);
    return rows[0] ?? null;
  }

  async insertGhosts(rows) {
    for (const row of rows) {
      await this.pool.query(`insert into alpha_private.pocket_ghosts
        (run_id, mode, rules, round, day, install_hash, alias, colonia, strength, board)
        values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) on conflict do nothing`,
      [row.run_id, row.mode, row.rules, row.round, row.day, row.install_hash, row.alias, row.colonia, row.strength, JSON.stringify(row.board)]);
    }
  }

  async ghostPool({ mode, rules, round, beforeDay, exclude, limit }) {
    const { rows } = await this.pool.query(`select run_id, alias, colonia, strength, board from alpha_private.pocket_ghosts
      where mode=$1 and rules=$2 and round=$3 and ($4::date is null or day < $4::date)
        and ($5::text is null or install_hash <> $5)
      order by created_at desc, run_id limit $6`, [mode, rules, round, beforeDay, exclude, limit]);
    return rows;
  }

  async dailyBests({ mode, rules, day }) {
    const { rows } = await this.pool.query(`select distinct on (install_hash) install_hash, alias, colonia, score, won,
        recording->'unfinished' is not null as unfinished, extract(epoch from created_at) as at
      from alpha_private.pocket_runs
      where mode=$1 and rules=$2 and day=$3::date and status='verified'
      order by install_hash, score desc, created_at limit 5000`, [mode, rules, day]);
    return rows.map(row => ({ ...row, at: Number(row.at) }));
  }

  /** One row per device, day, surface and mode; a repeat look only counts up. */
  async recordView({ install_hash, day, surface, mode = '', rank = null }) {
    await this.pool.query(`insert into alpha_private.pocket_board_views (install_hash, day, surface, mode, best_rank)
      values ($1, $2::date, $3, $4, $5)
      on conflict (install_hash, day, surface, mode) do update set views = pocket_board_views.views + 1,
        best_rank = least(pocket_board_views.best_rank, excluded.best_rank)`, [install_hash, day, surface, mode, rank]);
  }

  /** Verified-run days and board-view days per device, for the board read. */
  async boardRead({ from, to, today = null }) {
    const runs = await this.pool.query(`select distinct install_hash,
        to_char(created_at at time zone 'America/Mexico_City', 'YYYY-MM-DD') as played_day, 'verified' as status
      from alpha_private.pocket_runs where status='verified' and recording->'unfinished' is null`);
    const views = await this.pool.query(`select install_hash, to_char(day, 'YYYY-MM-DD') as day, surface
      from alpha_private.pocket_board_views where day >= $1::date and day <= $2::date`, [from, to]);
    return boardRead(runs.rows, views.rows, { from, to, today });
  }

  /** The Mexico City days in [from, to] on which this device finished a verified run. */
  async playedDays({ install_hash, from, to }) {
    const { rows } = await this.pool.query(`select distinct to_char(created_at at time zone 'America/Mexico_City', 'YYYY-MM-DD') as day
      from alpha_private.pocket_runs
      where install_hash=$1 and status='verified' and recording->'unfinished' is null
        and created_at >= ($2::date - interval '1 day') and created_at < ($3::date + interval '2 day')`, [install_hash, from, to]);
    return rows.map(row => row.day).filter(day => day >= from && day <= to).sort();
  }

  async insertRoom(room) {
    const result = await this.pool.query(`insert into alpha_private.pocket_rooms
      (code, rules, seed, seats, members, actions, version, seat, turn, phase, winner)
      values ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11) on conflict (code) do nothing`,
    [room.code, room.rules, room.seed, JSON.stringify(room.seats), JSON.stringify(room.members), JSON.stringify(room.actions),
      room.version, room.seat, room.turn, room.phase, room.winner]);
    return result.rowCount === 1;
  }

  async getRoom(code) {
    const { rows } = await this.pool.query(`select code, rules, seed, seats, members, actions, version, seat, turn, phase, winner
      from alpha_private.pocket_rooms where code=$1`, [code]);
    return rows[0] ? { ...rows[0], seed: Number(rows[0].seed) } : null;
  }

  /** Puts a device in a free seat, unless someone got there first or it already has one. */
  async claimSeat(code, seat, hash) {
    const result = await this.pool.query(`update alpha_private.pocket_rooms
      set members = jsonb_set(members, array[$2::text], to_jsonb($3::text)), updated_at = now()
      where code=$1 and members->$2::int = 'null'::jsonb and not members @> jsonb_build_array($3::text)`,
    [code, seat, hash]);
    return result.rowCount === 1;
  }

  async updateRoom(code, version, patch) {
    const result = await this.pool.query(`update alpha_private.pocket_rooms
      set actions=$3, version=$4, seat=$5, turn=$6, phase=$7, winner=$8, updated_at=now()
      where code=$1 and version=$2`,
    [code, version, JSON.stringify(patch.actions), patch.version, patch.seat, patch.turn, patch.phase, patch.winner]);
    return result.rowCount === 1;
  }

  async roomsFor(hash) {
    const { rows } = await this.pool.query(`select code, rules, seed, seats, members, version, seat, turn, phase, winner
      from alpha_private.pocket_rooms where members @> jsonb_build_array($1::text)
      order by updated_at desc limit 40`, [hash]);
    return rows.map(row => ({ ...row, seed: Number(row.seed) }));
  }

  async duelist(hash) {
    const { rows } = await this.pool.query('select trophies, won, lost from alpha_private.pocket_duelists where install_hash=$1', [hash]);
    return rows[0] ?? { trophies: 0, won: 0, lost: 0 };
  }

  async moveTrophies(hash, change, outcome) {
    const won = outcome === 'win' ? 1 : 0;
    const lost = outcome === 'loss' ? 1 : 0;
    const { rows } = await this.pool.query(`insert into alpha_private.pocket_duelists as d (install_hash, trophies, won, lost)
      values ($1, greatest(0, $2::int), $3, $4) on conflict (install_hash) do update
      set trophies = greatest(0, d.trophies + $2::int), won = d.won + $3, lost = d.lost + $4, updated_at = now()
      returning trophies, won, lost`, [hash, change, won, lost]);
    return rows[0];
  }

  async insertDuel(duel) {
    await this.pool.query(`insert into alpha_private.pocket_duels (duel_id, rules, ranked, players, colonias, winner, ending, trophies, recording)
      values ($1,$2,$3,$4,$5,$6,$7,$8,$9)`, [duel.id, duel.rules, duel.ranked, JSON.stringify(duel.players), JSON.stringify(duel.colonias),
      duel.winner, duel.ending, JSON.stringify(duel.trophies), JSON.stringify(duel.recording)]);
  }

  async getDuel(id) {
    const { rows } = await this.pool.query(`select duel_id as id, ranked, players, colonias, winner, ending, trophies, recording
      from alpha_private.pocket_duels where duel_id=$1`, [id]);
    return rows[0] ?? null;
  }

  /** Ranked duels between these two devices on a Mexico City day. */
  async duelsBetween(hashes, day) {
    const { rows } = await this.pool.query(`select count(*)::int as n from alpha_private.pocket_duels
      where ranked and players @> $1::jsonb and to_char(created_at at time zone 'America/Mexico_City', 'YYYY-MM-DD') = $2`, [JSON.stringify(hashes), day]);
    return rows[0].n;
  }

  async duelsFor(hash) {
    const { rows } = await this.pool.query(`select duel_id as id, ranked, players, colonias, winner, ending, trophies
      from alpha_private.pocket_duels where players @> jsonb_build_array($1::text) order by created_at desc limit 10`, [hash]);
    return rows;
  }

  async close() { await this.pool.end(); }
}

const plusDays = (day, count) => new Date(Date.parse(`${day}T12:00:00Z`) + count * 86400000).toISOString().slice(0, 10);

/** The board read (slice 38): devices whose first verified run falls in [from, to], split by
 * whether they opened a board tab that day, and whether they finished another verified run
 * on a later Mexico City day within seven days. The result card isn't a choice (every ranked
 * daily shows it), so only the tabs count as looking. A cohort whose window hasn't closed is
 * left out, so a young cohort can't pass for a bad one. */
export function boardRead(runs, views, { from, to, today = null }) {
  const days = new Map();
  for (const run of runs) {
    if (run.status !== 'verified' || !run.played_day) continue;
    if (!days.has(run.install_hash)) days.set(run.install_hash, new Set());
    days.get(run.install_hash).add(run.played_day);
  }
  const looked = new Set([...views].filter(view => view.surface !== 'result').map(view => `${view.install_hash}|${view.day}`));
  const cards = new Set([...views].filter(view => view.surface === 'result').map(view => `${view.install_hash}|${view.day}`));
  const groups = { looked: { players: 0, returned: 0 }, did_not_look: { players: 0, returned: 0 } };
  let pending = 0;
  let saw_card = 0;
  for (const [hash, set] of days) {
    const sorted = [...set].sort();
    const first = sorted[0];
    if (first < from || first > to) continue;
    if (today && plusDays(first, 7) > today) { pending += 1; continue; }
    const group = looked.has(`${hash}|${first}`) ? groups.looked : groups.did_not_look;
    if (cards.has(`${hash}|${first}`)) saw_card += 1;
    group.players += 1;
    if (sorted.some(day => day > first && day <= plusDays(first, 7))) group.returned += 1;
  }
  const rate = group => group.players ? Math.round(1000 * group.returned / group.players) / 10 : null;
  return { from, to, pending, saw_result_card: saw_card,
    looked: { ...groups.looked, rate: rate(groups.looked) }, did_not_look: { ...groups.did_not_look, rate: rate(groups.did_not_look) },
    directional: groups.looked.players + groups.did_not_look.players < 100 };
}
