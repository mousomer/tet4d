-- Keep the RPC signature and the immutable receipt contract.
create or replace function public.history_sync(
    operation text, profile_id uuid, item_id uuid default null,
    body text default null, day_utc date default null,
    version_no bigint default null, games bigint default null, duration_ms bigint default null
) returns text language plpgsql security definer set search_path = '' as $$
declare
    max_body constant int := 512 * 1024;
    max_windows constant int := 360;
    max_actions constant int := 500000;
    calls_per_minute constant int := 30;
    account_budget constant int := 4 * 1024 * 1024;
    caller uuid := auth.uid();
    document jsonb;
    result text;
    used bigint;
begin
    if caller is null or profile_id is null or not exists
        (select from auth.users where id=caller) then
        raise exception 'active account required' using errcode='42501';
    end if;
    if octet_length(operation) > 16 or octet_length(body) > max_body
       or (body is not null and operation is distinct from 'upload') then
        raise exception 'invalid request';
    end if;
    perform pg_advisory_xact_lock(hashtextextended(caller::text,0));
    insert into tet4d_history.rate as r values
        (caller,date_trunc('minute',clock_timestamp()),1)
    on conflict (owner) do update set bucket=excluded.bucket,
        calls=case when r.bucket=excluded.bucket then r.calls+1 else 1 end
        where r.bucket<>excluded.bucket or r.calls<calls_per_minute;
    if not found then
        raise exception 'history submission limit' using errcode='PT429';
    end if;
    if operation='upload' then
        document := body::jsonb;
        if jsonb_array_length(document->'windows') > max_windows then
            raise exception 'window limit';
        end if;
        -- The private mutation validates the full schema once. Malformed
        -- counters fail closed here or during that validation.
        if (select sum((a.value->>0)::numeric) from jsonb_array_elements(document->'windows') w,
                lateral jsonb_each(w.value->'actions') a) > max_actions
           or (select sum(p.value::numeric) from jsonb_array_elements(document->'windows') w,
                lateral jsonb_each_text(w.value->'pairs') p) > max_actions then
            raise exception 'action limit';
        end if;
    end if;
    used := tet4d_history.usage_bytes(caller);
    result := tet4d_history.history_sync(operation,profile_id,item_id,body,
                                        day_utc,version_no,games,duration_ms);
    if tet4d_history.usage_bytes(caller) > greatest(account_budget,used) then
        raise exception 'history storage limit' using errcode='PT413';
    end if;
    return result;
end;
$$;
revoke all on function public.history_sync from public, anon, authenticated, service_role;
grant execute on function public.history_sync to authenticated;

-- Admin-only live snapshot. No owner identifiers or gameplay payloads.
create view tet4d_history.storage_monitor as
with sizes as (
    select pg_database_size(current_database()) as database_bytes,
           pg_total_relation_size('public.history') +
           pg_total_relation_size('public.short_totals') +
           pg_total_relation_size('tet4d_history.rate') as history_bytes,
           500000000::bigint as budget_bytes
)
select statement_timestamp() as measured_at, sizes.*,
       round(100.0 * database_bytes / budget_bytes, 2) as percent_used,
       case when database_bytes >= budget_bytes * 0.85 then 'intervene'
            when database_bytes >= budget_bytes * 0.70 then 'warn'
            else 'normal' end as band
from sizes;
revoke all on tet4d_history.storage_monitor from public, anon, authenticated, service_role;
