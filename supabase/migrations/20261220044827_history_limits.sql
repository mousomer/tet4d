-- Keep the existing mutation implementation behind a single guarded RPC.
create schema tet4d_history;
revoke all on schema tet4d_history from public, anon, authenticated, service_role;
alter function public.history_sync set schema tet4d_history;
alter function tet4d_history.history_sync security invoker;
revoke all on function tet4d_history.history_sync from public, anon, authenticated, service_role;
revoke all on public.history, public.short_totals from service_role;

create table tet4d_history.rate (
    owner uuid primary key references auth.users(id) on delete cascade,
    bucket timestamptz not null,
    calls integer not null check (calls between 1 and 120)
);
alter table tet4d_history.rate enable row level security;
revoke all on tet4d_history.rate from public, anon, authenticated, service_role;

create function tet4d_history.usage_bytes(subject uuid) returns bigint
language sql stable set search_path = '' as $$
    select (select count(*) * 256 + coalesce(sum(pg_column_size(payload)),0)
            from public.history where owner=subject)
         + (select count(*) * 256 from public.short_totals where owner=subject)
$$;
revoke all on function tet4d_history.usage_bytes from public, anon, authenticated, service_role;

create function public.history_sync(
    operation text, profile_id uuid, item_id uuid default null,
    body text default null, day_utc date default null,
    version_no bigint default null, games bigint default null, duration_ms bigint default null
) returns text language plpgsql security definer set search_path = '' as $$
declare
    caller uuid := auth.uid();
    document jsonb;
    result text;
    used bigint;
begin
    if caller is null or profile_id is null or not exists
        (select from auth.users where id=caller) then
        raise exception 'active account required' using errcode='42501';
    end if;
    if octet_length(operation) > 16 or octet_length(body) > 1048576
       or (body is not null and operation is distinct from 'upload') then
        raise exception 'invalid request';
    end if;
    perform pg_advisory_xact_lock(hashtextextended(caller::text,0));
    insert into tet4d_history.rate as r values
        (caller,date_trunc('minute',clock_timestamp()),1)
    on conflict (owner) do update set bucket=excluded.bucket,
        calls=case when r.bucket=excluded.bucket then r.calls+1 else 1 end
        where r.bucket<>excluded.bucket or r.calls<120;
    if not found then
        raise exception 'history submission limit' using errcode='PT429';
    end if;
    if operation='upload' then
        document := body::jsonb;
        if jsonb_array_length(document->'windows') > 4096 then
            raise exception 'window limit';
        end if;
        -- Validate shape before reading aggregate counters. The mutation
        -- also checks the schema and hashes the original, unmodified text.
        if public.valid_game_history(document,profile_id,item_id) is not true then
            raise exception 'invalid aggregate';
        end if;
        if (select sum((a.value->>0)::numeric) from jsonb_array_elements(document->'windows') w,
                lateral jsonb_each(w.value->'actions') a) > 1000000
           or (select sum(p.value::numeric) from jsonb_array_elements(document->'windows') w,
                lateral jsonb_each_text(w.value->'pairs') p) > 1000000 then
            raise exception 'action limit';
        end if;
    end if;
    used := tet4d_history.usage_bytes(caller);
    result := tet4d_history.history_sync(operation,profile_id,item_id,body,
                                        day_utc,version_no,games,duration_ms);
    if tet4d_history.usage_bytes(caller) > greatest(67108864,used) then
        raise exception 'history storage limit' using errcode='PT413';
    end if;
    return result;
end;
$$;
revoke all on function public.history_sync from public, anon, authenticated, service_role;
grant execute on function public.history_sync to authenticated;

do $check$
begin
    if not exists (select from public.history h where not exists
                   (select from auth.users u where u.id=h.owner)) then
        alter table public.history validate constraint history_auth_owner;
    end if;
    if not exists (select from public.short_totals h where not exists
                   (select from auth.users u where u.id=h.owner)) then
        alter table public.short_totals validate constraint totals_auth_owner;
    end if;
end;
$check$;
