-- Remove the locked copies that adapter.sql left behind. Deleting a record in
-- Tet4D does not reach them, so run this as soon as rollback.sql is ruled out.
begin;
truncate public.history,public.short_totals;
drop schema if exists school cascade;
commit;
