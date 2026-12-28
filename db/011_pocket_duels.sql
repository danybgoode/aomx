-- Bronca en la Glorieta (#33 S2): finished live duels and each device's trophies. Apply as
-- aomx_admin before the image that writes them; additive, so older images keep working.
-- Devices are the same install hashes as pocket_runs. Nothing here is text a player typed.
begin;
create table if not exists alpha_private.pocket_duels (
  duel_id text primary key check (duel_id ~ '^[A-Za-z0-9_-]{16}$'),
  created_at timestamptz not null default now(),
  rules text not null,
  ranked boolean not null,
  players jsonb not null,        -- the two install hashes, bottom side first
  colonias jsonb not null,
  winner integer not null check (winner between 0 and 2),
  ending text not null check (ending in ('played', 'left')),
  trophies jsonb not null,       -- what each side won or lost
  recording jsonb not null
);
create index if not exists pocket_duels_players on alpha_private.pocket_duels using gin (players);
create index if not exists pocket_duels_created on alpha_private.pocket_duels (created_at);

create table if not exists alpha_private.pocket_duelists (
  install_hash text primary key check (install_hash ~ '^[0-9a-f]{64}$'),
  trophies integer not null default 0 check (trophies >= 0),
  won integer not null default 0,
  lost integer not null default 0,
  updated_at timestamptz not null default now()
);

revoke all on alpha_private.pocket_duels, alpha_private.pocket_duelists from public;
grant usage on schema alpha_private to aomx_match, aomx_retention;
grant select, insert on alpha_private.pocket_duels to aomx_match;
grant select, insert, update on alpha_private.pocket_duelists to aomx_match;
grant select, delete on alpha_private.pocket_duels, alpha_private.pocket_duelists to aomx_retention;
commit;
