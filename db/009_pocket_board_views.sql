-- La Roma Pocket board views (slice 38). Apply as aomx_admin; additive, so older
-- images keep working. One row per device, Mexico City day, surface and mode, with
-- a count: enough to compare later-day return for people who look at the board.
-- The device is the same install hash as pocket_runs; nothing here is free text.
begin;
create table if not exists alpha_private.pocket_board_views (
  install_hash text not null check (install_hash ~ '^[0-9a-f]{64}$'),
  day date not null,
  surface text not null check (surface in ('result', 'today', 'yesterday', 'week')),
  mode text not null default '',
  first_at timestamptz not null default now(),
  views integer not null default 1,
  best_rank integer,
  primary key (install_hash, day, surface, mode)
);
create index if not exists pocket_board_views_first on alpha_private.pocket_board_views (first_at);

revoke all on alpha_private.pocket_board_views from public;
grant usage on schema alpha_private to aomx_match;
grant select, insert on alpha_private.pocket_board_views to aomx_match;
grant update (views, best_rank) on alpha_private.pocket_board_views to aomx_match;
grant usage on schema alpha_private to aomx_retention;
grant select, delete on alpha_private.pocket_board_views to aomx_retention;
commit;
