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
    return [...best.values()].map(({ install_hash, alias, colonia, score, won, at }) => ({ install_hash, alias, colonia, score, won, at }));
  }
  async playedDays({ install_hash, from, to }) {
    const days = new Set();
    for (const run of this.runs.values()) {
      if (run.install_hash === install_hash && run.status === 'verified' && run.played_day >= from && run.played_day <= to) days.add(run.played_day);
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

  async finishRun(id, { status, reason = null, score = null, won = null, round = null }) {
    await this.pool.query(`update alpha_private.pocket_runs set status=$2, reason=$3, score=$4, won=$5,
      reached_round=$6, checked_at=now() where run_id=$1`, [id, status, reason, score, won, round]);
  }

  async getRun(id) {
    const { rows } = await this.pool.query(`select run_id, install_hash, mode, colonia, alias, status, recording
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
        extract(epoch from created_at) as at
      from alpha_private.pocket_runs
      where mode=$1 and rules=$2 and day=$3::date and status='verified'
      order by install_hash, score desc, created_at limit 5000`, [mode, rules, day]);
    return rows.map(row => ({ ...row, at: Number(row.at) }));
  }

  /** The Mexico City days in [from, to] on which this device finished a verified run. */
  async playedDays({ install_hash, from, to }) {
    const { rows } = await this.pool.query(`select distinct to_char(created_at at time zone 'America/Mexico_City', 'YYYY-MM-DD') as day
      from alpha_private.pocket_runs
      where install_hash=$1 and status='verified'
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

  async close() { await this.pool.end(); }
}
