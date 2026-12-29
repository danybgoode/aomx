-- Online 2 v 2: a finished match can have two, three or four people in it (the computer is not a player).
-- Apply as aomx_admin. Older hosts only ever write two, so it can go in before the host that needs it.
begin;
alter table alpha_private.match_records drop constraint if exists match_record_players;
alter table alpha_private.match_records add constraint match_record_players check (jsonb_array_length(players) between 2 and 4);
commit;
