-- La Roma en 30 Turnos rooms (#34 S2). Apply as aomx_admin; additive, so older
-- images keep working. A room is a short code, a seed, the seats (faction and
-- whether a person or the computer plays them), the install hashes of the people
-- who joined, and the moves so far. Nothing here is free text written by a player.
begin;
create table if not exists alpha_private.pocket_rooms (
  code text primary key check (code ~ '^[A-Z2-9]{6}$'),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  rules text not null,
  seed bigint not null,
  seats jsonb not null,
  members jsonb not null,
  actions jsonb not null default '[]'::jsonb,
  version integer not null default 0,
  seat integer not null default 0,
  turn integer not null default 1,
  phase text not null default 'play' check (phase in ('play', 'card', 'over')),
  winner integer not null default -1
);
create index if not exists pocket_rooms_members on alpha_private.pocket_rooms using gin (members);
create index if not exists pocket_rooms_updated on alpha_private.pocket_rooms (updated_at);

revoke all on alpha_private.pocket_rooms from public;
grant usage on schema alpha_private to aomx_match;
grant select, insert on alpha_private.pocket_rooms to aomx_match;
grant update (members, actions, version, seat, turn, phase, winner, updated_at) on alpha_private.pocket_rooms to aomx_match;
grant usage on schema alpha_private to aomx_retention;
grant select, delete on alpha_private.pocket_rooms to aomx_retention;
commit;
