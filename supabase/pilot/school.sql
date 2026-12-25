-- Disposable synthetic stack only. Apply after the history migrations.
-- Deliberately separate: enabling this replaces legacy account authorisation.
begin;
create schema school;
revoke all on schema school from public,anon,authenticated,service_role;
create table school.domains(domain text primary key check(domain=lower(domain)));
create table school.people(
 id uuid primary key references auth.users on delete cascade,
 origin text not null check(origin in ('class','school','teacher')),
 recovery text not null check(recovery in ('teacher','school','personal')),
 email text unique, approved boolean not null default false,
 sync boolean not null default true, suspended boolean not null default false,
 check((email is null)=(recovery='teacher'))
);
-- Recovery mail is a verified application alias. Auth identifiers never change.
create function school.lock_alias() returns trigger language plpgsql security definer
set search_path=school,pg_catalog as $$
begin
 if new.email is distinct from old.email and exists(select from people where id=old.id)
 then raise exception 'use account conversion'; end if;
 return new;
end $$;
create trigger school_immutable_alias before update of email on auth.users
 for each row execute function school.lock_alias();

create table school.classes(
 code text primary key, teacher uuid not null references school.people on delete restrict,
 capacity int not null check(capacity between 1 and 500),
 ends timestamptz not null, open boolean not null default true
);
create table school.members(
 code text references school.classes, username text check(username ~ '^[a-z0-9_.-]{3,24}$'),
 player uuid unique not null references school.people on delete cascade,
 primary key(code,username)
);
create table school.sessions(
 sid uuid primary key, player uuid not null references school.people on delete cascade,
 route text not null check(route in ('class','email')), expires timestamptz not null
);
-- Local mailbox simulator. Never expose a read function to the client.
create table school.inbox(
 recipient text primary key, purpose text not null, subject uuid,
 proof uuid not null default gen_random_uuid(), expires timestamptz default now()+interval '10 minutes'
);
create table school.pending(
 alias text primary key, registration jsonb not null, expires timestamptz not null
);
create table school.resets(
 player uuid primary key references school.people on delete cascade,
 ticket uuid not null unique default gen_random_uuid(), expires timestamptz not null
);
create table school.limits(bucket text primary key, count int, expires timestamptz);
create function public.school_limit(bucket_id text) returns boolean language plpgsql
security definer set search_path=school,pg_catalog as $$
begin
 delete from limits where expires<=now();
 insert into limits values(bucket_id,1,now()+interval '5 minutes')
 on conflict(bucket) do update set count=limits.count+1 where limits.count<8;
 return found;
end $$;

create function school.state(u uuid) returns text language sql stable security definer
set search_path=school,pg_catalog as $$
 select case when p.suspended then 'blocked'
   when p.origin='teacher' then case when p.approved then 'teacher' else 'pending' end
   when p.recovery<>'teacher' or c.ends>now() then 'active'
   when c.ends+interval '90 days'>now() then 'grace' else 'blocked' end
 from people p left join members m on m.player=p.id left join classes c using(code)
 where p.id=u
$$;

create function public.school_access() returns boolean language sql stable security definer
set search_path=school,pg_catalog as $$
 select exists(select from sessions s join auth.sessions a on a.id=s.sid and a.user_id=s.player
 where s.sid=(auth.jwt()->>'session_id')::uuid and s.player=auth.uid()
 and s.expires>now() and state(s.player)='active'
 and (s.route='email' or exists(select from members m join classes c using(code)
 where m.player=s.player and c.ends>now())))
$$;
create policy school_history on public.history as restrictive for select to authenticated
 using (public.school_access());
create policy school_totals on public.short_totals as restrictive for select to authenticated
 using (public.school_access());
alter function public.history_sync(text,uuid,uuid,text,date,bigint,bigint,bigint) set schema school;
create function public.history_sync(operation text,profile_id uuid,item_id uuid default null,
 body text default null,day_utc date default null,version_no bigint default null,
 games bigint default null,duration_ms bigint default null) returns text language plpgsql
 security definer set search_path=school,pg_catalog as $$
begin
 if not public.school_access() or (operation not like 'delete%' and
 not exists(select from people where id=auth.uid() and sync)) then
 raise exception 'account unavailable' using errcode='42501'; end if;
 return school.history_sync(operation,profile_id,item_id,body,day_utc,version_no,games,duration_ms);
end $$;

-- Only the gateway can supply actor, session and newly created Auth identity.
create function public.school_command(op text, args jsonb) returns jsonb language plpgsql
security definer set search_path=school,pg_catalog as $$
declare
 u uuid := (args->>'actor')::uuid;
 sid_arg uuid := (args->>'sid')::uuid;
 mail text := lower(trim(args->>'email'));
 room text := upper(args->>'code');
 nick text := lower(args->>'username');
 kind text := args->>'kind';
 c classes;
 p people;
 target uuid;
begin
 if op='challenge' then
   if mail !~ '^[a-z0-9_.+-]+@[a-z0-9.-]+[.]test$' or kind not in ('school','teacher','personal','recover')
     then raise exception 'invalid'; end if;
   if kind in ('school','teacher') and not exists(select from domains where domain=split_part(mail,'@',2))
     then raise exception 'institution required'; end if;
   if kind='personal' and (u is null or state(u) not in ('active','grace')) then raise exception 'denied'; end if;
   if (kind='recover')=exists(select from people where email=mail) then
     insert into inbox(recipient,purpose,subject) values(mail,kind,u)
     on conflict(recipient) do update set proof=excluded.proof,purpose=kind,subject=u,expires=excluded.expires;
   end if;
   return '{}';
 elsif op='preflight' then
   if kind='class' then
     if nick is null or nick !~ '^[a-z0-9_.-]{3,24}$' or not exists(
       select from classes cc where cc.code=room and cc.open and cc.ends>now()
       and (select count(*) from members where code=room)<cc.capacity)
       or exists(select from members where code=room and username=nick) then raise exception 'invalid'; end if;
   elsif kind not in ('teacher','school') or not exists(
     select from inbox where recipient=mail and purpose=kind and proof=(args->>'proof')::uuid and expires>now())
     then raise exception 'invalid'; end if;
   insert into pending values(args->>'alias',args-'alias',now()+interval '2 minutes');
   return '{}';
 elsif op='register' then
   if kind='class' then
     select * into strict c from classes where code=room for update;
     if not c.open or c.ends<=now() or (select count(*) from members where code=room)>=c.capacity
       then raise exception 'closed'; end if;
     insert into people(id,origin,recovery) values(u,kind,'teacher');
     insert into members values(room,nick,u);
   elsif kind in ('school','teacher') then
     delete from inbox where recipient=mail and purpose=kind and proof=(args->>'proof')::uuid
       and expires>now() and subject is null and exists(select from domains where domain=split_part(mail,'@',2));
     if not found then raise exception 'verification required'; end if;
     insert into people(id,origin,recovery,email) values(u,kind,'school',mail);
   else raise exception 'invalid'; end if;
   return '{}';
 elsif op='lookup' then
   if kind='class' then
     select player into target from members m join classes cc using(code)
      where m.code=room and username=nick and (cc.ends>now() or state(player)='grace');
   elsif kind='email' then select id into target from people where email=mail;
   end if;
   if state(target) in ('blocked','pending') then target:=null; end if;
   return jsonb_build_object('id',target);
 elsif op='redeem' then
   select pp.id into strict target from resets r join people pp on pp.id=r.player
     where r.ticket=(args->>'proof')::uuid and r.expires>now() and pp.recovery='teacher'
     and state(pp.id) in ('active','grace') for update of pp;
   delete from resets where player=target and ticket=(args->>'proof')::uuid;
   if not found then raise exception 'invalid'; end if;
   update people set suspended=true where id=target;
   delete from sessions where player=target;
   return jsonb_build_object('id',target);
 elsif op='resume' then
   update people set suspended=false where id=u;
   return '{}';
 elsif op='recover' then
   delete from inbox where recipient=mail and purpose='recover' and proof=(args->>'proof')::uuid
     and expires>now() returning recipient into mail;
   select id into strict target from people where email=mail and not suspended for update;
   update people set suspended=true where id=target;
   delete from sessions where player=target;
   return jsonb_build_object('id',target);
 end if;
 select * into strict p from people where id=u and not suspended for update;
 if state(u) in ('blocked','pending') then raise exception 'unavailable'; end if;
 if op='session' then
   if not exists(select from auth.sessions where id=sid_arg and user_id=u) then raise exception 'invalid session'; end if;
   insert into sessions values(sid_arg,u,kind,now()+interval '8 hours');
 end if;
 if not exists(select from sessions ss join auth.sessions a on a.id=ss.sid and a.user_id=ss.player
   where ss.sid=sid_arg and ss.player=u and ss.expires>now() and
     (ss.route='email' or state(u)='grace' or exists(select from members m join classes cc using(code)
        where m.player=u and cc.ends>now()))) then raise exception 'expired'; end if;
 if op='ticket' and state(u)='teacher' then
   select pp.id into strict target from people pp join members m on m.player=pp.id
     join classes cc using(code) where cc.teacher=u and cc.code=room and m.username=nick
     and pp.recovery='teacher' and state(pp.id) in ('active','grace') for update of pp;
   insert into resets(player,expires) values(target,now()+interval '10 minutes')
     on conflict(player) do update set ticket=excluded.ticket,expires=excluded.expires
     returning ticket into target;
   return jsonb_build_object('ticket',target);
 elsif op='convert' and state(u) in ('grace','active') and p.recovery<>'personal' then
   delete from inbox where recipient=mail and subject=u and purpose='personal' and
     proof=(args->>'proof')::uuid and expires>now();
   if not found then raise exception 'verification required'; end if;
   delete from resets where player=u;
   update people set recovery='personal',email=mail where id=u;
   delete from sessions where player=u;
   return '{}';
 elsif op='create_class' and state(u)='teacher' then
   room:=upper(left(replace(gen_random_uuid()::text,'-',''),10));
   if (args->>'ends')::timestamptz<=now() then raise exception 'invalid date'; end if;
   insert into classes values(room,u,(args->>'capacity')::int,(args->>'ends')::timestamptz,true);
   return jsonb_build_object('code',room);
 elsif op='close_class' and state(u)='teacher' then
   update classes set open=false where code=room and teacher=u;
   if not found then raise exception 'denied'; end if;
   return '{}';
 elsif op='sync' and state(u)='active' then
   update people set sync=(args->>'enabled')::boolean where id=u returning * into p;
 elsif op not in ('session','status') then raise exception 'denied'; end if;
 return jsonb_build_object('progress',case when state(u)='active' then
   (select jsonb_build_object('games',count(*),'level',coalesce(max((payload->>'max_level')::bigint),0))
    from public.history h where owner=u and h.kind='play' and payload is not null) end,'state',state(u),'recovery',p.recovery,'sync',p.sync);
end $$;
revoke all on function public.school_command(text,jsonb),public.school_limit(text),public.school_access(),
 public.history_sync(text,uuid,uuid,text,date,bigint,bigint,bigint) from public,anon,authenticated,service_role;
grant execute on function public.school_command(text,jsonb),public.school_limit(text) to service_role;
grant execute on function public.school_access(),public.history_sync(text,uuid,uuid,text,date,bigint,bigint,bigint) to authenticated;
-- The admin create and enrolment share the Auth INSERT transaction.
-- A full class, duplicate username or used proof rolls back both rows.
create function school.enrol() returns trigger language plpgsql security definer
set search_path=school,pg_catalog as $$
declare request jsonb;
begin
 delete from pending where alias=new.email and expires>now() returning registration into request;
 if not found then raise exception 'registration requires school gateway'; end if;
 perform public.school_command('register',request || jsonb_build_object('actor',new.id));
 return new;
end $$;
create trigger school_enrol after insert on auth.users for each row execute function school.enrol();

-- Operator-only maintenance, called on the disposable stack by the pilot harness.
create function school.maintain() returns int language plpgsql security definer
set search_path=school,pg_catalog as $$
declare removed int;
begin
 delete from inbox where expires<=now();
 delete from pending where expires<=now();
 delete from resets where expires<=now();
 delete from limits where expires<=now();
 delete from sessions where expires<=now() or not exists(select from auth.sessions a where a.id=sid);
 with due as (select p.id from people p join members m on m.player=p.id join classes cc using(code)
    where recovery='teacher' and cc.ends+interval '90 days'<=now() for update of p,cc)
 delete from auth.users a using due where a.id=due.id;
 get diagnostics removed=row_count;
 return removed;
end $$;
revoke all on all functions in schema school from public,anon,authenticated,service_role;
commit;
