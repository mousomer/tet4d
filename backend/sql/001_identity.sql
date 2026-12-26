-- Portable PostgreSQL. No provider schema, role, claim or extension belongs here.
create schema tet4d;
revoke all on schema tet4d from public;

-- tet4d_backend is the application. tet4d_rules owns the history functions and
-- cannot bypass row security. Roles are shared by all databases of a cluster.
do $$ begin
 if not exists(select from pg_roles where rolname='tet4d_backend') then create role tet4d_backend nologin; end if;
 if not exists(select from pg_roles where rolname='tet4d_rules') then create role tet4d_rules nologin; end if;
end $$;
grant tet4d_rules to current_user;

create table tet4d.installation(
 one boolean primary key default true check(one),
 version int not null, frozen boolean not null default false
);
insert into tet4d.installation(version) values(1);

-- The permanent player. Every owned row refers to this and never to a provider.
create table tet4d.players(
 id uuid primary key default gen_random_uuid(),
 created timestamptz not null default now()
);

-- Who may act as a player. subject is what the provider proves, handle is the
-- login key the backend chose there. Neither is ever derived from an email.
create table tet4d.identities(
 issuer text not null check(issuer<>''), subject text not null check(subject<>''),
 handle text not null check(handle<>''),
 player uuid not null references tet4d.players on delete cascade,
 created timestamptz not null default now(), revoked timestamptz,
 primary key(issuer,subject), unique(issuer,handle)
);
create unique index one_active_identity on tet4d.identities(player) where revoked is null;

create table tet4d.sessions(
 issuer text not null, session text not null, subject text not null,
 player uuid not null references tet4d.players on delete cascade,
 route text not null check(route in ('class','email')), expires timestamptz not null,
 primary key(issuer,session),
 foreign key(issuer,subject) references tet4d.identities on delete cascade
);
create index session_player on tet4d.sessions(player);

-- Written before a credential is created and after its player is erased. The
-- schedule removes whatever is still listed when due, so a crash leaves no orphan.
create table tet4d.credential_work(
 issuer text not null, handle text not null, due timestamptz not null,
 primary key(issuer,handle)
);

create function tet4d.refuse(code text, note text) returns void language plpgsql
set search_path=pg_catalog as $$ begin raise exception '%',note using errcode=code; end $$;

-- Every command holds the shared lock, so freezing waits for running commands.
create function tet4d.freeze(stop boolean) returns void language plpgsql
set search_path=pg_catalog,tet4d,pg_temp as $$
begin
 perform pg_advisory_xact_lock(hashtextextended('tet4d.freeze',0));
 update installation set frozen=stop;
end $$;

-- Operator only. Replace the login of one player and end what the old one opened.
create function tet4d.rebind(target uuid, new_issuer text, new_handle text, new_subject text) returns void
language plpgsql set search_path=pg_catalog,tet4d,pg_temp as $$
begin
 perform from players where id=target for update;
 if not found then perform refuse('TD400','unknown player'); end if;
 delete from sessions where player=target;
 update identities set revoked=now() where player=target and revoked is null;
 -- A return to an earlier login revives its row. Another player's login is never taken.
 insert into identities(issuer,subject,handle,player) values(new_issuer,new_subject,new_handle,target)
  on conflict(issuer,subject) do update set revoked=null
   where identities.player=excluded.player and identities.handle=excluded.handle;
 if not found then perform refuse('TD409','bound elsewhere'); end if;
 delete from credential_work where issuer=new_issuer and handle=new_handle;
end $$;
