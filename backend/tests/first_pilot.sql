-- Tables of the first school pilot (3894f6ba), kept only to prove its backfill.
create schema school;
create table school.domains(domain text primary key);
create table school.people(id uuid primary key references auth.users on delete cascade, origin text, recovery text,
 email text unique, approved boolean, sync boolean, suspended boolean);
create table school.classes(code text primary key, teacher uuid references school.people, capacity int, ends timestamptz, open boolean);
create table school.members(code text references school.classes, username text, player uuid unique references school.people on delete cascade, primary key(code,username));
create function school.enrol() returns trigger language plpgsql as $$ begin raise exception 'registration requires school gateway'; end $$;
create function school.lock_alias() returns trigger language plpgsql as $$ begin return new; end $$;
create function public.school_command(text,jsonb) returns jsonb language sql as $$ select '{}'::jsonb $$;
create function public.school_limit(text) returns boolean language sql as $$ select true $$;
create function public.school_access() returns boolean language sql as $$ select true $$;
