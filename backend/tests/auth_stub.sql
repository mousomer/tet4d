-- The smallest shape of Supabase Auth that the ordinary migrations and the
-- adapter refer to. For backfill.test.mjs on plain PostgreSQL, never on Supabase.
do $$ declare name text; begin
 foreach name in array array['anon','authenticated','service_role'] loop
  if not exists(select from pg_roles where rolname=name) then execute format('create role %I nologin',name); end if;
 end loop;
end $$;
create schema auth;
create schema extensions;
create table auth.users(id uuid primary key, email text, phone text, email_change text, phone_change text,
 encrypted_password text, email_confirmed_at timestamptz default now(), created_at timestamptz default now());
create function auth.uid() returns uuid language sql stable as
 $$ select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid $$;
grant usage on schema auth,public to authenticated;
