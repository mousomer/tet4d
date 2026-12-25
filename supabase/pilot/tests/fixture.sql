create role authenticated; create role anon; create role service_role;
create schema auth; create table auth.users(id uuid primary key,email text);
create table auth.sessions(id uuid primary key,user_id uuid);
create function auth.uid() returns uuid language sql as $$select current_setting('test.uid',true)::uuid$$;
create function auth.jwt() returns jsonb language sql as $$select jsonb_build_object('session_id',current_setting('test.sid',true))$$;
create table public.history(owner uuid,kind text,payload jsonb); create table public.short_totals(owner uuid);
create function public.history_sync(text,uuid,uuid,text,date,bigint,bigint,bigint) returns text language sql as $$select 'ok'::text$$;

alter table public.history enable row level security;
alter table public.short_totals enable row level security;
grant select on public.history,public.short_totals to authenticated;
grant usage on schema auth to authenticated;
create policy own_history on public.history for select to authenticated
 using (owner=auth.uid() and payload is not null);
create policy own_totals on public.short_totals for select to authenticated using (owner=auth.uid());
