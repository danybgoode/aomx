-- La Roma Pocket services (#27 S2). Apply as aomx_admin; additive, so older
-- images keep working. Runs are pseudonymous: the install hash is a SHA-256
-- of a random id made on the device, and colonias come from a preset
-- list, so nothing here is free text written by a player.
begin;
create table if not exists alpha_private.pocket_runs (
  run_id text primary key,
  created_at timestamptz not null default now(),
  checked_at timestamptz,
  install_hash text not null check (install_hash ~ '^[0-9a-f]{64}$'),
  mode text not null,
  rules text not null,
  day date,
  seed bigint not null,
  colonia text not null,
  alias text not null,
  record_hash text not null unique,
  recording jsonb not null,
  status text not null default 'pending' check (status in ('pending', 'verified', 'quarantined', 'unverified')),
  reason text,
  score integer,
  won boolean,
  reached_round integer
);
create index if not exists pocket_runs_daily on alpha_private.pocket_runs (mode, rules, day, status, score desc);
create index if not exists pocket_runs_install on alpha_private.pocket_runs (install_hash);

create table if not exists alpha_private.pocket_ghosts (
  run_id text not null references alpha_private.pocket_runs (run_id) on delete cascade,
  round integer not null,
  created_at timestamptz not null default now(),
  mode text not null,
  rules text not null,
  day date not null,
  install_hash text not null,
  alias text not null,
  colonia text not null,
  strength integer not null,
  board jsonb not null,
  primary key (run_id, round)
);
create index if not exists pocket_ghosts_pool on alpha_private.pocket_ghosts (mode, rules, round, created_at desc);

revoke all on alpha_private.pocket_runs, alpha_private.pocket_ghosts from public;
grant usage on schema alpha_private to aomx_match;
grant select, insert on alpha_private.pocket_runs to aomx_match;
grant update (status, reason, score, won, reached_round, checked_at) on alpha_private.pocket_runs to aomx_match;
grant select, insert on alpha_private.pocket_ghosts to aomx_match;
grant usage on schema alpha_private to aomx_retention;
grant select, delete on alpha_private.pocket_runs, alpha_private.pocket_ghosts to aomx_retention;
commit;
