-- La Tabla (2026-12-13): every checked Pocket match keeps the Puntos de barrio it earned, so the
-- leaderboard can sum each player's best matches per mode and day. Apply as aomx_admin before the
-- image that writes it; additive, so older images keep working.
begin;
alter table alpha_private.pocket_runs add column if not exists points integer;
create index if not exists pocket_runs_points on alpha_private.pocket_runs (created_at) where status = 'verified' and points is not null;
grant update (points) on alpha_private.pocket_runs to aomx_match;
commit;
