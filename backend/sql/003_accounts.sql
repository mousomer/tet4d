-- Classes, recovery, conversion and expiry. One command is one transaction.
create table tet4d.domains(domain text primary key check(domain=lower(domain)));
create table tet4d.people(
 id uuid primary key references tet4d.players on delete cascade,
 origin text not null check(origin in ('class','school','teacher','earlier')),
 recovery text not null check(recovery in ('teacher','school','personal')),
 email text unique, approved boolean not null default false,
 sync boolean not null default true, suspended boolean not null default false,
 resetting timestamptz,
 check((email is null)=(recovery='teacher'))
);
create table tet4d.classes(
 code text primary key, teacher uuid not null references tet4d.people on delete restrict,
 capacity int not null check(capacity between 1 and 500),
 ends timestamptz not null, open boolean not null default true
);
create table tet4d.members(
 code text references tet4d.classes, username text check(username ~ '^[a-z0-9_.-]{3,24}$'),
 player uuid unique not null references tet4d.people on delete cascade,
 primary key(code,username)
);
-- A mailbox code. While delivered is false the schedule offers it to the mail port again.
create table tet4d.proofs(
 recipient text, purpose text check(purpose in ('school','teacher','personal','recover')),
 player uuid references tet4d.players on delete cascade,
 proof uuid not null default gen_random_uuid(), delivered boolean not null default false,
 expires timestamptz not null default now()+interval '10 minutes',
 primary key(recipient,purpose)
);
create table tet4d.tickets(
 player uuid primary key references tet4d.people on delete cascade,
 ticket uuid not null unique default gen_random_uuid(),
 expires timestamptz not null default now()+interval '10 minutes'
);
create table tet4d.limits(bucket text primary key, count int not null, expires timestamptz not null);
create table tet4d.registrations(
 key uuid primary key, digest text not null, details jsonb,
 issuer text not null, handle text not null, done boolean not null default false,
 expires timestamptz not null default now()+interval '2 minutes'
);

create function tet4d.state(u uuid) returns text language sql stable
set search_path=pg_catalog,tet4d,pg_temp as $$
 select case when p.suspended or p.resetting>now() then 'blocked'
   when p.origin='teacher' then case when p.approved then 'teacher' else 'pending' end
   when p.recovery<>'teacher' or c.ends>now() then 'active'
   when c.ends+interval '90 days'>now() then 'grace' else 'blocked' end
 from people p left join members m on m.player=p.id left join classes c using(code)
 where p.id=u
$$;

create function tet4d.in_class(u uuid) returns boolean language sql stable
set search_path=pg_catalog,tet4d,pg_temp as $$
 select exists(select from members m join classes c using(code) where m.player=u and c.ends>now())
$$;

-- The verified identity names the player. Locks the account for the transaction.
create function tet4d.caller(identity jsonb) returns tet4d.people language plpgsql
set search_path=pg_catalog,tet4d,pg_temp as $$
declare p people; way text;
begin
 select pp.* into p from people pp
  where pp.id=(select i.player from identities i where i.issuer=identity->>'issuer'
   and i.subject=identity->>'subject' and i.revoked is null) for update;
 if not found then perform refuse('TD401','no binding'); end if;
 select s.route into way from sessions s where s.issuer=identity->>'issuer' and s.subject=identity->>'subject'
  and s.session=identity->>'session' and s.player=p.id and s.expires>now();
 if not found or not (way='email' or state(p.id)='grace' or in_class(p.id)) then
  perform refuse('TD401','no session');
 end if;
 if state(p.id) in ('blocked','pending') then perform refuse('TD403','unavailable'); end if;
 return p;
end $$;

create function tet4d.account(u uuid) returns jsonb language sql
set search_path=pg_catalog,tet4d,pg_temp as $$
 select jsonb_build_object('player_id',p.id,'state',state(p.id),'recovery',p.recovery,'uploads',p.sync,
  'progress',case when state(p.id)='active' then history_read(p.id,'progress','{}') end)
 from people p where p.id=u
$$;

create function tet4d.challenge(args jsonb, identity jsonb) returns jsonb language plpgsql
set search_path=pg_catalog,tet4d,pg_temp as $$
declare
 mail text := lower(trim(args->>'email'));
 kind text := args->>'kind';
 u uuid;
 made proofs;
begin
 if kind='personal' then
  u := (caller(identity)).id;
  if state(u) not in ('active','grace') then perform refuse('TD403','denied'); end if;
 end if;
 -- Synthetic mailboxes only until the release gate in the login plan is approved.
 if mail !~ '^[a-z0-9_.+-]+@[a-z0-9.-]+[.]test$' then perform refuse('TD403','invalid mailbox'); end if;
 if kind in ('school','teacher') and not exists(select from domains where domain=split_part(mail,'@',2))
  then perform refuse('TD403','institution required'); end if;
 if (kind='recover')<>exists(select from people where email=mail) then return '{}'; end if;
 insert into proofs(recipient,purpose,player) values(mail,kind,u)
  on conflict(recipient,purpose) do update set proof=excluded.proof,player=excluded.player,
   delivered=false,expires=excluded.expires
  returning * into made;
 return jsonb_build_object('deliver',jsonb_build_object('recipient',made.recipient,'purpose',made.purpose,'proof',made.proof));
end $$;

create function tet4d.begin_registration(args jsonb) returns jsonb language plpgsql
set search_path=pg_catalog,tet4d,pg_temp as $$
declare
 details jsonb := args-'key'-'issuer'-'handle';
 mark text := encode(sha256(convert_to((args-'key'-'issuer'-'handle')::text,'UTF8')),'hex');
 attempt uuid := (args->>'key')::uuid;
 mail text := lower(trim(args->>'email'));
 room text := upper(args->>'code');
 nick text := lower(args->>'username');
 kind text := args->>'kind';
 known registrations;
begin
 perform pg_advisory_xact_lock(hashtextextended(attempt::text,1));
 select * into known from registrations where key=attempt;
 if found then
  if known.digest<>mark then perform refuse('TD409','key reused'); end if;
  if known.done then return '{"done":true}'; end if;
  if known.expires>now() then perform refuse('TD409','in progress'); end if;
  delete from registrations where key=attempt;
 end if;
 if kind='class' then
  if nick !~ '^[a-z0-9_.-]{3,24}$' or not exists(select from classes c where c.code=room and c.open and c.ends>now()
    and (select count(*) from members m where m.code=room)<c.capacity)
   or exists(select from members m where m.code=room and m.username=nick) then perform refuse('TD403','closed'); end if;
 elsif kind in ('school','teacher') then
  if not exists(select from proofs where recipient=mail and purpose=kind and proof::text=args->>'proof' and expires>now())
   then perform refuse('TD403','verification required'); end if;
 else perform refuse('TD400','invalid kind'); end if;
 insert into registrations(key,digest,details,issuer,handle) values(attempt,mark,details,args->>'issuer',args->>'handle');
 -- Due well after the registration expires, so the sweep cannot race completion.
 insert into credential_work values(args->>'issuer',args->>'handle',now()+interval '10 minutes');
 return '{"done":false}';
end $$;

-- Seats, usernames, proofs and the binding settle together or not at all.
create function tet4d.complete_registration(args jsonb) returns jsonb language plpgsql
set search_path=pg_catalog,tet4d,pg_temp as $$
declare
 r registrations;
 c classes;
 u uuid;
 mail text;
begin
 select * into r from registrations where key=(args->>'key')::uuid and handle=args->>'handle'
  and not done and expires>now() for update;
 if not found then perform refuse('TD403','expired registration'); end if;
 insert into players default values returning id into u;
 if r.details->>'kind'='class' then
  select * into c from classes where code=upper(r.details->>'code') for update;
  if not found or not c.open or c.ends<=now() or (select count(*) from members where code=c.code)>=c.capacity
   then perform refuse('TD403','closed'); end if;
  insert into people(id,origin,recovery) values(u,'class','teacher');
  insert into members values(c.code,lower(r.details->>'username'),u);
 else
  mail := lower(trim(r.details->>'email'));
  delete from proofs where recipient=mail and purpose=r.details->>'kind' and proof::text=r.details->>'proof'
   and expires>now() and exists(select from domains where domain=split_part(mail,'@',2));
  if not found then perform refuse('TD403','verification required'); end if;
  insert into people(id,origin,recovery,email) values(u,r.details->>'kind','school',mail);
 end if;
 insert into identities(issuer,subject,handle,player) values(r.issuer,args->>'subject',r.handle,u);
 delete from credential_work where issuer=r.issuer and handle=r.handle;
 update registrations set done=true,details=null,expires=now()+interval '1 day' where key=r.key;
 return '{}';
exception when unique_violation then
 perform refuse('TD403','taken');
end $$;

create function tet4d.lookup(args jsonb) returns jsonb language plpgsql
set search_path=pg_catalog,tet4d,pg_temp as $$
declare u uuid; login text;
begin
 if args->>'kind'='class' then
  select m.player into u from members m join classes c using(code)
   where m.code=upper(args->>'code') and m.username=lower(args->>'username')
   and (c.ends>now() or state(m.player)='grace');
 else select id into u from people where email=lower(trim(args->>'email')); end if;
 if state(u) not in ('blocked','pending') then
  select handle into login from identities where player=u and issuer=args->>'issuer' and revoked is null;
 end if;
 if login is null then perform refuse('TD403','denied'); end if;
 return jsonb_build_object('handle',login);
end $$;

create function tet4d.open_session(args jsonb, identity jsonb) returns jsonb language plpgsql
set search_path=pg_catalog,tet4d,pg_temp as $$
declare u uuid;
begin
 select player into u from identities where issuer=identity->>'issuer' and subject=identity->>'subject'
  and handle=args->>'handle' and revoked is null;
 if not found then perform refuse('TD403','no binding'); end if;
 insert into sessions values(identity->>'issuer',identity->>'session',identity->>'subject',u,args->>'kind',now()+interval '8 hours');
 return account((caller(identity)).id);
end $$;

-- The window blocks sign-in while the provider changes the password. It ends by
-- itself, and the proof is spent only after the change, so a failure can be retried.
create function tet4d.begin_reset(args jsonb) returns jsonb language plpgsql
set search_path=pg_catalog,tet4d,pg_temp as $$
declare u uuid; p people; login text;
begin
 if args->>'kind'='ticket' then
  select player into u from tickets where ticket::text=args->>'proof' and expires>now();
 else
  select pp.id into u from people pp join proofs r on r.recipient=pp.email
   where pp.email=lower(trim(args->>'email')) and r.purpose='recover' and r.proof::text=args->>'proof' and r.expires>now();
 end if;
 select * into p from people where id=u for update;
 -- Recheck after the lock. A conversion or another reset may have finished meanwhile.
 if not found or p.suspended or p.resetting>now()
  or (args->>'kind'='ticket' and (p.recovery<>'teacher' or state(u) not in ('active','grace')
    or not exists(select from tickets where player=u and ticket::text=args->>'proof')))
  or (args->>'kind'='mailbox' and not exists(select from proofs where recipient=p.email and purpose='recover'
    and proof::text=args->>'proof')) then perform refuse('TD403','denied'); end if;
 select handle into login from identities where player=u and issuer=args->>'issuer' and revoked is null;
 if login is null then perform refuse('TD403','no binding'); end if;
 update people set resetting=now()+interval '2 minutes' where id=u;
 delete from sessions where player=u;
 return jsonb_build_object('handle',login,'player',u);
end $$;

create function tet4d.finish_reset(args jsonb) returns jsonb language plpgsql
set search_path=pg_catalog,tet4d,pg_temp as $$
declare u uuid := (args->>'player')::uuid;
begin
 update people set resetting=null where id=u;
 if (args->>'changed')::boolean then
  delete from tickets where player=u and ticket::text=args->>'proof';
  delete from proofs where purpose='recover' and proof::text=args->>'proof'
   and recipient=(select email from people where id=u);
 end if;
 return '{}';
end $$;

create function tet4d.convert(p tet4d.people, args jsonb) returns jsonb language plpgsql
set search_path=pg_catalog,tet4d,pg_temp as $$
declare mail text := lower(trim(args->>'email'));
begin
 if state(p.id) not in ('grace','active') or p.recovery='personal' then perform refuse('TD403','denied'); end if;
 delete from proofs where recipient=mail and player=p.id and purpose='personal'
  and proof::text=args->>'proof' and expires>now();
 if not found then perform refuse('TD403','verification required'); end if;
 delete from tickets where player=p.id;
 delete from proofs where recipient=p.email;
 update people set recovery='personal',email=mail where id=p.id;
 delete from sessions where player=p.id;
 return '{"converted":true}';
exception when unique_violation then
 perform refuse('TD403','taken');
end $$;

create function tet4d.teach(p tet4d.people, op text, args jsonb) returns jsonb language plpgsql
set search_path=pg_catalog,tet4d,pg_temp set timezone='UTC' as $$
declare room text := upper(args->>'code'); target uuid;
begin
 if state(p.id)<>'teacher' then perform refuse('TD403','denied'); end if;
 case op
 when 'create_class' then
  if (args->>'ends')::timestamptz<=now() then perform refuse('TD400','invalid date'); end if;
  room := upper(left(replace(gen_random_uuid()::text,'-',''),10));
  insert into classes values(room,p.id,(args->>'capacity')::int,(args->>'ends')::timestamptz,true);
  return jsonb_build_object('code',room);
 when 'close_class' then
  update classes set open=false where code=room and teacher=p.id;
  if not found then perform refuse('TD403','denied'); end if;
  return '{}';
 when 'ticket' then
  select pp.id into target from people pp join members m on m.player=pp.id join classes c using(code)
   where c.teacher=p.id and c.code=room and m.username=lower(args->>'username')
   and pp.recovery='teacher' and state(pp.id) in ('active','grace') for update of pp;
  if not found then perform refuse('TD403','denied'); end if;
  insert into tickets(player) values(target)
   on conflict(player) do update set ticket=excluded.ticket,expires=excluded.expires returning ticket into target;
  return jsonb_build_object('ticket',target);
 end case;
end $$;

-- Erase the player first. The credential then opens nothing and is removed by handle.
create function tet4d.erase(target uuid) returns void language plpgsql
set search_path=pg_catalog,tet4d,pg_temp as $$
begin
 insert into credential_work select issuer,handle,now() from identities where player=target
  on conflict(issuer,handle) do update set due=excluded.due;
 delete from players where id=target;
end $$;

create function tet4d.maintain(args jsonb) returns jsonb language plpgsql
set search_path=pg_catalog,tet4d,pg_temp as $$
declare gone uuid; removed int := 0;
begin
 delete from proofs where expires<=now();
 delete from tickets where expires<=now();
 delete from limits where expires<=now();
 delete from sessions where expires<=now();
 delete from registrations where expires<=now();
 for gone in select p.id from people p join members m on m.player=p.id join classes c using(code)
   where p.recovery='teacher' and c.ends+interval '90 days'<=now() for update of p,c loop
  perform erase(gone);
  removed := removed+1;
 end loop;
 return jsonb_build_object('removed',removed,
  'credentials',coalesce((select jsonb_agg(handle) from credential_work where issuer=args->>'issuer' and due<=now()),'[]'),
  'mail',coalesce((select jsonb_agg(jsonb_build_object('recipient',recipient,'purpose',purpose,'proof',proof))
    from proofs where not delivered),'[]'));
end $$;

create function tet4d.change_history(p tet4d.people, args jsonb) returns jsonb language plpgsql
set search_path=pg_catalog,tet4d,pg_temp as $$
begin
 if state(p.id)<>'active' or (args->>'operation' not like 'delete%' and not p.sync) then
  perform refuse('TD403','denied');
 end if;
 return history_change(p.id,args->>'operation',args-'operation');
end $$;

-- The only entry. identity comes from the identity adapter and never from a request.
create function tet4d.command(op text, args jsonb, identity jsonb default null) returns jsonb
language plpgsql security definer set search_path=pg_catalog,tet4d,pg_temp as $$
declare p people;
begin
 perform pg_advisory_xact_lock_shared(hashtextextended('tet4d.freeze',0));
 if (select frozen from installation) then perform refuse('TD503','frozen'); end if;
 case op
 when 'limit' then
  delete from limits where expires<=now();
  insert into limits values(args->>'bucket',1,now()+interval '5 minutes')
   on conflict(bucket) do update set count=limits.count+1 where limits.count<8;
  if not found then perform refuse('TD429','too many attempts'); end if;
  return '{}';
 when 'challenge' then return challenge(args,identity);
 when 'delivered' then
  update proofs set delivered=true where recipient=args->>'recipient' and purpose=args->>'purpose' and proof::text=args->>'proof';
  return '{}';
 when 'begin_registration' then return begin_registration(args);
 when 'complete_registration' then return complete_registration(args);
 when 'abandon_registration' then
  delete from registrations where key=(args->>'key')::uuid and handle=args->>'handle' and not done;
  if found and (args->>'remove')::boolean then
   update credential_work set due=now() where issuer=args->>'issuer' and handle=args->>'handle';
  end if;
  return '{}';
 when 'credential_removed' then
  delete from credential_work where issuer=args->>'issuer' and handle=args->>'handle' and due<=now();
  return '{}';
 when 'lookup' then return lookup(args);
 when 'open_session' then return open_session(args,identity);
 when 'begin_reset' then return begin_reset(args);
 when 'finish_reset' then return finish_reset(args);
 when 'maintain' then return maintain(args);
 else null;
 end case;
 p := caller(identity);
 case op
 when 'account' then return account(p.id);
 when 'handle' then return (select jsonb_build_object('handle',handle) from identities where player=p.id and revoked is null);
 when 'sign_out' then
  delete from sessions where issuer=identity->>'issuer' and session=identity->>'session';
  return '{}';
 when 'uploads' then
  if state(p.id)<>'active' then perform refuse('TD403','denied'); end if;
  update people set sync=(args->>'enabled')::boolean where id=p.id;
  return account(p.id);
 when 'convert' then return convert(p,args);
 when 'create_class','close_class','ticket' then return teach(p,op,args);
 when 'delete_account' then
  if exists(select from classes where teacher=p.id) then perform refuse('TD409','classes remain'); end if;
  perform erase(p.id);
  return '{"deleted":true}';
 when 'change_history' then return change_history(p,args);
 when 'list_history','list_totals' then
  if state(p.id)<>'active' then perform refuse('TD403','denied'); end if;
  return history_read(p.id,case op when 'list_history' then 'records' else 'totals' end,args);
 else perform refuse('TD400','unknown command');
 end case;
end $$;

revoke all on all functions in schema tet4d from public;
revoke all on all tables in schema tet4d from public;
grant usage on schema tet4d to tet4d_backend;
grant execute on function tet4d.command(text,jsonb,jsonb) to tet4d_backend;
grant execute on function tet4d.acting(),tet4d.refuse(text,text),tet4d.matches(jsonb,jsonb),
 tet4d.valid_aggregate(jsonb,uuid,uuid),tet4d.usage_bytes(uuid) to tet4d_rules;
-- The history functions run under row security. The installer keeps execute only.
grant execute on function tet4d.history_change(uuid,text,jsonb),tet4d.history_read(uuid,text,jsonb) to current_user;
grant create on schema tet4d to tet4d_rules;
alter function tet4d.history_change(uuid,text,jsonb) owner to tet4d_rules;
alter function tet4d.history_read(uuid,text,jsonb) owner to tet4d_rules;
revoke create on schema tet4d from tet4d_rules;
