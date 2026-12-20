-- Disposable local Supabase only. Run with psql -v ON_ERROR_STOP=1.
begin;
set local role authenticated;
do $test$
declare
    a constant uuid := current_setting('tet4d.test_owner_a')::uuid;
    b constant uuid := current_setting('tet4d.test_owner_b')::uuid;
    p constant uuid := gen_random_uuid();
    r constant uuid := gen_random_uuid();
    body text := (current_setting('tet4d.test_play')::jsonb || jsonb_build_object('player_id',p,'record_id',r))::text;
    receipt text;
    invalid jsonb;
begin
    perform set_config('request.jwt.claim.sub',a::text,true);
    assert not has_function_privilege('anon','public.history_sync(text,uuid,uuid,text,date,bigint,bigint,bigint)','execute');
    assert not has_schema_privilege('authenticated','tet4d_history','usage');
    assert not has_table_privilege('authenticated','public.history','insert');
    assert (select count(*)=2 from pg_constraint where convalidated and
            conname in ('history_auth_owner','totals_auth_owner'));
    begin
        perform public.history_sync('upload',p,r,repeat('x',512*1024+1));
        raise exception 'oversize accepted' using errcode='XX000';
    exception when raise_exception then assert sqlerrm='invalid request'; end;
    begin
        perform public.history_sync('upload',p,r,jsonb_set(body::jsonb,'{windows}',
            (select jsonb_agg(i) from generate_series(1,361) i))::text);
        raise exception 'too many windows' using errcode='XX000';
    exception when raise_exception then assert sqlerrm='window limit'; end;
    begin
        perform public.history_sync('upload',p,r,jsonb_set(body::jsonb,
            '{windows,0,actions,hard_drop,0}','499999')::text);
        raise exception 'aggregate overflow' using errcode='XX000';
    exception when raise_exception then assert sqlerrm='action limit'; end;
    foreach invalid in array array[
        jsonb_set(body::jsonb,'{windows,0,actions,hard_drop,1}','13'),
        jsonb_set(body::jsonb,'{score}','61'),
        jsonb_set(body::jsonb,'{clears}','{"2":1}'),
        jsonb_set(body::jsonb,'{schema}','7'),
        jsonb_set(body::jsonb,'{windows,0,planning}','[1]'),
        jsonb_set(body::jsonb,'{windows,0,actions,bad_key}','[1,0,0,0,0,0,0]'),
        body::jsonb - 'build'
    ] loop
        begin
            perform public.history_sync('upload',p,r,invalid::text);
            raise exception 'invalid document accepted' using errcode='XX000';
        exception when raise_exception then assert sqlerrm='invalid aggregate'; end;
    end loop;
    body := jsonb_set(body::jsonb,'{config,dimension}','2.0')::text;
    receipt := public.history_sync('upload',p,r,body);
    assert receipt = public.history_sync('upload',p,r,body);
    assert (select count(*) from public.history where record_id=r) = 1;
    begin
        perform public.history_sync('upload',p,r,body || ' ');
        raise exception 'conflict accepted' using errcode='XX000';
    exception when raise_exception then assert sqlerrm='conflicting or deleted record'; end;
    begin
        perform public.history_sync('upload',p,r,(body::jsonb || '{"alias":"guest"}')::text);
        raise exception 'metadata accepted' using errcode='XX000';
    exception when raise_exception then assert sqlerrm='invalid aggregate'; end;
    perform public.history_sync('totals',p,null,null,current_date,1,1,40000);
    perform public.history_sync('totals',p,null,null,current_date,2,2,50000);
    perform public.history_sync('totals',p,null,null,current_date,2,2,50000);
    assert (select game_count from public.short_totals where source_profile=p) = 2;
    begin
        perform public.history_sync('totals',p,null,null,current_date,1,1,40000);
        raise exception 'stale revision accepted' using errcode='XX000';
    exception when raise_exception then assert sqlerrm='stale or conflicting revision'; end;
    perform set_config('request.jwt.claim.sub',b::text,true);
    assert not exists (select from public.history where record_id=r);
    assert not exists (select from public.short_totals where source_profile=p);
    begin
        insert into public.history(owner,record_id) values(a,gen_random_uuid());
        raise exception 'foreign write allowed';
    exception when insufficient_privilege then null; end;
    begin
        update public.history set digest='wrong' where owner=a;
        raise exception 'foreign update allowed';
    exception when insufficient_privilege then null; end;
    perform public.history_sync('delete_profile',p);
    perform set_config('request.jwt.claim.sub',a::text,true);
    assert (select digest from public.history where record_id=r) = receipt;
    perform public.history_sync('delete_record',p,r);
    assert not exists (select from public.history where record_id=r);
    begin
        perform public.history_sync('upload',p,r,body);
        raise exception 'resurrected record' using errcode='XX000';
    exception when raise_exception then assert sqlerrm='conflicting or deleted record'; end;
    perform public.history_sync('delete_profile',p);
    assert not exists (select from public.short_totals where source_profile=p);
    begin
        perform public.history_sync('totals',p,null,null,current_date,3,3,60000);
        raise exception 'resurrected profile' using errcode='XX000';
    exception when raise_exception then assert sqlerrm='deleted profile'; end;
end;
$test$;
reset role;
-- Fill a synthetic account with exactly 4 MiB of charged tombstones.
insert into public.history(owner,record_id)
select current_setting('tet4d.test_owner_a')::uuid,gen_random_uuid()
from generate_series(1,4*1024*1024/256 - (select count(*)::int from public.history
    where owner=current_setting('tet4d.test_owner_a')::uuid)
    - (select count(*)::int from public.short_totals
    where owner=current_setting('tet4d.test_owner_a')::uuid));
set local role authenticated;
do $quota$
begin
    perform public.history_sync('delete_record',gen_random_uuid(),gen_random_uuid());
    raise exception 'quota bypass';
exception when sqlstate 'PT413' then null;
end;
$quota$;
reset role;
do $monitor$
begin
    assert (select database_bytes >= history_bytes and history_bytes > 0
            from tet4d_history.storage_monitor);
    assert not has_table_privilege('authenticated','tet4d_history.storage_monitor','select');
    assert not has_table_privilege('anon','tet4d_history.storage_monitor','select');
end;
$monitor$;
-- Use the other account so storage pressure cannot mask a rate failure.
update tet4d_history.rate set bucket=now()-interval '2 minutes'
    where owner=current_setting('tet4d.test_owner_b')::uuid;
set local role authenticated;
do $rate$
declare
    profile uuid := gen_random_uuid();
    started timestamptz;
begin
    perform set_config('request.jwt.claim.sub',current_setting('tet4d.test_owner_b'),true);
    -- A minute boundary can split the batch. Retry in a fresh subtransaction.
    for attempt in 1..2 loop
        begin
            started := date_trunc('minute',clock_timestamp());
            for i in 1..30 loop
                perform public.history_sync('totals',profile,null,null,current_date,i,i,1000);
            end loop;
            begin
                perform public.history_sync('totals',profile,null,null,current_date,31,31,1000);
            exception when sqlstate 'PT429' then return;
            end;
            if started = date_trunc('minute',clock_timestamp()) then raise exception 'rate bypass'; end if;
            raise sqlstate 'PT400';
        exception
            when sqlstate 'PT400' then null;
        end;
    end loop;
    raise exception 'unable to verify rate';
end;
$rate$;
rollback;
