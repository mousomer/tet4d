-- Return a Supabase project to the ordinary direct path. Use only before the
-- backend has accepted writes. Afterwards export them first, as described in
-- docs/architecture/portable_backend.md. The tet4d schema is left for inspection.
begin;
select tet4d.freeze(true);
drop function public.tet4d_command(text,jsonb,jsonb);
drop schema tet4d_supabase cascade; -- Includes the guard on auth.users.
grant select on public.history,public.short_totals to authenticated;
grant execute on function public.history_sync(text,uuid,uuid,text,date,bigint,bigint,bigint) to authenticated;
notify pgrst,'reload schema';
commit;
