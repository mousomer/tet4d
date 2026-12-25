create role authenticated; create role anon; create role service_role;
create schema auth; create table auth.users(id uuid primary key,email text);
create table auth.sessions(id uuid primary key,user_id uuid);
create function auth.uid() returns uuid language sql as $$select current_setting('test.uid',true)::uuid$$;
create function auth.jwt() returns jsonb language sql as $$select jsonb_build_object('session_id',current_setting('test.sid',true))$$;
