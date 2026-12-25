-- Supabase only. Run by backend/tools/install.mjs after the portable SQL, with
-- the setting tet4d.issuer equal to the iss claim of this project's tokens.
create schema tet4d_supabase;
revoke all on schema tet4d_supabase from public;

-- PostgREST exposes public only. Nobody but the backend's service role may call this.
create function public.tet4d_command(op text, args jsonb, identity jsonb default null) returns jsonb
language sql security definer set search_path='' as $$ select tet4d.command(op,args,identity) $$;
revoke all on function public.tet4d_command(text,jsonb,jsonb) from public,anon,authenticated,service_role;
grant execute on function public.tet4d_command(text,jsonb,jsonb) to service_role;

-- A learner's token also opens Auth itself. Auth must not create, rename, unlink
-- or change the password of a bound account unless the backend has asked for it.
create function tet4d_supabase.guard() returns trigger language plpgsql security definer
set search_path=pg_catalog,tet4d,pg_temp as $$
begin
 if tg_op='INSERT' then
  if not exists(select from credential_work where handle=new.id::text and due>now()) then
   raise exception 'registration requires the Tet4D backend'; end if;
  return new;
 end if;
 if not exists(select from identities where subject=old.id::text and revoked is null) then
  return case when tg_op='DELETE' then old else new end; end if;
 if tg_op='DELETE' then raise exception 'deletion requires the Tet4D backend'; end if;
 if new.email is distinct from old.email or new.phone is distinct from old.phone
  or coalesce(new.email_change,'') not in ('',coalesce(old.email_change,''))
  or coalesce(new.phone_change,'') not in ('',coalesce(old.phone_change,'')) then
  raise exception 'login names never change'; end if;
 if new.encrypted_password is distinct from old.encrypted_password and not exists(
   select from identities i join people p on p.id=i.player
   where i.subject=old.id::text and i.revoked is null and p.resetting>now()) then
  raise exception 'password change requires the Tet4D backend'; end if;
 return new;
end $$;

-- Backfill. Every existing Auth UUID becomes the player UUID unchanged.
insert into tet4d.players(id,created) select id,coalesce(created_at,now()) from auth.users;
-- Some synthetic history predates its account. It keeps its owner but nobody can sign in.
insert into tet4d.players(id) select owner from public.history union select owner from public.short_totals
 on conflict do nothing;
insert into tet4d.identities(issuer,subject,handle,player)
 select current_setting('tet4d.issuer'),id::text,id::text,id from auth.users;
insert into tet4d.history(owner,record_id,source_profile,kind,schema_version,payload,digest)
 select owner,record_id,source_profile,kind,schema_version,payload,digest from public.history;
insert into tet4d.short_totals select owner,source_profile,utc_day,revision,game_count,active_ms from public.short_totals;
do $$ begin
 if to_regclass('school.people') is not null then
  insert into tet4d.domains select domain from school.domains;
  insert into tet4d.people(id,origin,recovery,email,approved,sync,suspended)
   select id,origin,recovery,email,approved,sync,suspended from school.people;
  insert into tet4d.classes select code,teacher,capacity,ends,open from school.classes;
  insert into tet4d.members select code,username,player from school.members;
  -- The project owner may not drop triggers on auth.users, only its own functions.
  drop function school.enrol() cascade;
  drop function school.lock_alias() cascade;
  revoke all on function public.school_command(text,jsonb),public.school_limit(text) from service_role;
  revoke all on function public.school_access() from authenticated;
  if (select count(*) from school.people)<>(select count(*) from tet4d.people)
   or (select count(*) from school.members)<>(select count(*) from tet4d.members) then
   raise exception 'incomplete school backfill'; end if;
 end if;
end $$;
-- Ordinary accounts sign in by their confirmed address. Uploads stay off until chosen.
insert into tet4d.people(id,origin,recovery,email,sync)
 select id,'earlier','personal',lower(email),false from auth.users u
 where email_confirmed_at is not null and email not like '%@accounts.invalid'
  and not exists(select from tet4d.people p where p.id=u.id or p.email=lower(u.email));
do $$ begin
 if (select count(*) from auth.users)<>(select count(*) from tet4d.identities)
  or exists(select owner,record_id,digest from public.history except select owner,record_id,digest from tet4d.history)
  or exists(select * from public.short_totals except select * from tet4d.short_totals) then
  raise exception 'incomplete backfill'; end if;
end $$;

create trigger tet4d_guard before insert or delete or update on auth.users
 for each row execute function tet4d_supabase.guard();
-- Clients lose their direct path. The earlier rows stay, unreadable, for rollback.sql.
revoke all on public.history,public.short_totals from public,anon,authenticated,service_role;
revoke all on function public.history_sync(text,uuid,uuid,text,date,bigint,bigint,bigint) from public,anon,authenticated,service_role;
notify pgrst,'reload schema';
