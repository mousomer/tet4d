-- Immutable aggregates, daily totals and deletion markers, owned by the player.
create table tet4d.payload_schemas(version smallint primary key, document jsonb not null);

-- payload and digest keep their first meaning. submitted holds the exact text
-- behind the receipt and is null only for records that predate this column.
create table tet4d.history(
 owner uuid not null references tet4d.players on delete cascade,
 record_id uuid not null, source_profile uuid,
 kind text check(kind in ('play','explorer','tutorial')),
 schema_version smallint references tet4d.payload_schemas,
 payload jsonb, digest text, submitted text,
 primary key(owner,record_id),
 constraint record_or_marker check(
  (payload is null and source_profile is null and kind is null and schema_version is null
   and digest is null and submitted is null) or
  (payload is not null and source_profile is not null and kind is not null
   and schema_version is not null and digest is not null)),
 constraint exact_receipt check(submitted is null or
  (digest=encode(sha256(convert_to(submitted,'UTF8')),'hex') and payload=submitted::jsonb))
);
create index history_source on tet4d.history(owner,source_profile);

create table tet4d.short_totals(
 owner uuid not null references tet4d.players on delete cascade,
 source_profile uuid not null, utc_day date not null,
 revision bigint not null check(revision>0),
 game_count bigint not null check(game_count>=0),
 active_ms bigint not null check(active_ms>=0),
 primary key(owner,source_profile,utc_day)
);

create table tet4d.rate(
 owner uuid primary key references tet4d.players on delete cascade,
 bucket timestamptz not null, calls int not null check(calls>=1)
);

-- Row security backs up the owner filters. The functions below run as
-- tet4d_rules, which sees only the player named for the transaction.
alter table tet4d.history enable row level security;
alter table tet4d.short_totals enable row level security;
alter table tet4d.rate enable row level security;
create function tet4d.acting() returns uuid language sql stable set search_path=pg_catalog as
 $$ select nullif(current_setting('tet4d.player',true),'')::uuid $$;
create policy own_history on tet4d.history to tet4d_rules using(owner=tet4d.acting());
create policy own_totals on tet4d.short_totals to tet4d_rules using(owner=tet4d.acting());
create policy own_rate on tet4d.rate to tet4d_rules using(owner=tet4d.acting());

-- The part of JSON Schema that payload_schemas uses. tools/install.mjs refuses
-- a document with any other keyword, so nothing is silently ignored here.
create function tet4d.matches(doc jsonb, rule jsonb) returns boolean language plpgsql immutable
set search_path=pg_catalog,tet4d,pg_temp as $$
declare
 kind text := jsonb_typeof(doc);
 wanted text := rule->>'type';
 item record;
 known boolean;
begin
 if wanted is not null and kind<>(case wanted when 'integer' then 'number' else wanted end) then return false; end if;
 -- Nested, because the planner may evaluate both sides of an AND.
 if wanted='integer' then
  if (doc#>>'{}')::numeric % 1<>0 then return false; end if;
 end if;
 if rule ? 'enum' and not exists(select from jsonb_array_elements(rule->'enum') e where e.value=doc) then return false; end if;
 if rule ? 'anyOf' and not exists(select from jsonb_array_elements(rule->'anyOf') r where matches(doc,r.value)) then return false; end if;
 if rule ? 'oneOf' and (select count(*) from jsonb_array_elements(rule->'oneOf') r where matches(doc,r.value))<>1 then return false; end if;
 if kind='number' then
  return coalesce((doc#>>'{}')::numeric>=(rule->>'minimum')::numeric,true)
   and coalesce((doc#>>'{}')::numeric<=(rule->>'maximum')::numeric,true);
 elsif kind='string' then
  return coalesce((doc#>>'{}') ~ (rule->>'pattern'),true);
 elsif kind='array' then
  if jsonb_array_length(doc)<(rule->>'minItems')::int or jsonb_array_length(doc)>(rule->>'maxItems')::int then return false; end if;
  if jsonb_typeof(rule->'items')='array' then
   for item in select e.value,r.value as rule from jsonb_array_elements(doc) with ordinality e
     join jsonb_array_elements(rule->'items') with ordinality r using(ordinality) loop
    if not matches(item.value,item.rule) then return false; end if;
   end loop;
  elsif rule ? 'items' then
   for item in select e.value from jsonb_array_elements(doc) e loop
    if not matches(item.value,rule->'items') then return false; end if;
   end loop;
  end if;
 elsif kind='object' then
  if exists(select from jsonb_array_elements_text(rule->'required') r where not doc ? r.value) then return false; end if;
  for item in select e.key,e.value from jsonb_each(doc) e loop
   known := coalesce(rule->'properties' ? item.key,false);
   if known and not matches(item.value,rule->'properties'->item.key) then return false; end if;
   if rule ? 'patternProperties' then
    declare extra record; begin
     for extra in select r.value from jsonb_each(rule->'patternProperties') r where item.key ~ r.key loop
      known := true;
      if not matches(item.value,extra.value) then return false; end if;
     end loop;
    end;
   end if;
   if not known and rule->'additionalProperties'='false' then return false; end if;
  end loop;
 end if;
 return true;
end $$;

-- What the schema cannot say: identities, contiguous windows and matching sums.
create function tet4d.valid_aggregate(doc jsonb, profile_id uuid, item_id uuid) returns boolean
language plpgsql stable set search_path=pg_catalog,tet4d,pg_temp as $$
declare
 part jsonb;
 offset_ms numeric := 0;
 locks numeric := 0;
 layers numeric := 0;
 score_delta numeric := 0;
 complete boolean := true;
 window_ms constant int := 120000;
begin
 if (select matches(doc,s.document) from payload_schemas s where s.version=6) is not true
  or doc->>'player_id' is distinct from profile_id::text
  or doc->>'record_id' is distinct from item_id::text then return false; end if;
 if jsonb_array_length(doc->'config'->'shape')<>(doc->'config'->>'dimension')::numeric then return false; end if;
 for part in select value from jsonb_array_elements(doc->'windows') loop
  if (part->>'start_ms')::numeric<>offset_ms or offset_ms % window_ms<>0 then return false; end if;
  if exists(select from jsonb_each(part->'actions') a
    where (a.value->>1)::numeric+(a.value->>2)::numeric>(a.value->>0)::numeric
     or greatest((a.value->>3)::numeric,(a.value->>4)::numeric)>(a.value->>0)::numeric) then return false; end if;
  offset_ms := offset_ms+(part->>'duration_ms')::numeric;
  locks := locks+(part->>'locks')::numeric;
  layers := layers+(part->>'layers')::numeric;
  score_delta := score_delta+(part->>'score_delta')::numeric;
  complete := complete and (part->>'complete')::boolean;
 end loop;
 if offset_ms<>(doc->>'active_ms')::numeric then return false; end if;
 if doc->>'kind'<>'play' then return true; end if;
 return locks=(doc->>'locks')::numeric and layers=(doc->>'layers')::numeric
  and layers=(select coalesce(sum(key::numeric*value::numeric),0) from jsonb_each_text(doc->'clears'))
  and (not complete or score_delta=(doc->>'score')::numeric-(doc->>'start_score')::numeric);
end $$;

create function tet4d.usage_bytes(subject uuid) returns bigint language sql stable
set search_path=pg_catalog,tet4d,pg_temp as $$
 select (select count(*)*256+coalesce(sum(pg_column_size(payload)),0) from history where owner=subject)
  +(select count(*)*256 from short_totals where owner=subject)
$$;

-- One writer per player at a time, including a delete that arrives before its upload.
create function tet4d.history_change(caller uuid, operation text, args jsonb) returns jsonb
language plpgsql security definer set search_path=pg_catalog,tet4d,pg_temp as $$
declare
 max_body constant int := 512*1024;
 max_windows constant int := 360;
 max_actions constant int := 500000;
 calls_per_minute constant int := 30;
 account_budget constant int := 4*1024*1024;
 marker constant date := date '0001-01-01';
 profile_id uuid := (args->>'profile_id')::uuid;
 item_id uuid := (args->>'record_id')::uuid;
 body text := args->>'body';
 day_utc date := (args->>'day')::date;
 version_no bigint := (args->>'revision')::bigint;
 games bigint := (args->>'games')::bigint;
 duration_ms bigint := (args->>'active_ms')::bigint;
 previous short_totals%rowtype;
 document jsonb;
 receipt text;
 used bigint;
 result jsonb;
begin
 perform set_config('tet4d.player',caller::text,true);
 if caller is null or profile_id is null or octet_length(body)>max_body then perform refuse('TD400','invalid request'); end if;
 perform pg_advisory_xact_lock(hashtextextended(caller::text,0));
 insert into rate as r values(caller,date_trunc('minute',clock_timestamp()),1)
  on conflict(owner) do update set bucket=excluded.bucket,
   calls=case when r.bucket=excluded.bucket then r.calls+1 else 1 end
   where r.bucket<>excluded.bucket or r.calls<calls_per_minute;
 if not found then perform refuse('TD429','history submission limit'); end if;
 used := usage_bytes(caller);
 if operation<>'delete_profile' and operation<>'delete_record' and exists(select from short_totals
   where owner=caller and source_profile=profile_id and utc_day=marker) then
  perform refuse('TD409','deleted profile');
 end if;
 case operation
 when 'delete_profile' then
  update history set source_profile=null,kind=null,schema_version=null,payload=null,digest=null,submitted=null
   where owner=caller and source_profile=profile_id;
  delete from short_totals where owner=caller and source_profile=profile_id and utc_day<>marker;
  insert into short_totals values(caller,profile_id,marker,1,0,0) on conflict do nothing;
  result := '{"deleted":true}';
 when 'delete_record' then
  insert into history(owner,record_id) values(caller,item_id)
   on conflict(owner,record_id) do update set source_profile=null,kind=null,schema_version=null,
    payload=null,digest=null,submitted=null
    where history.source_profile=profile_id or history.source_profile is null;
  if not found then perform refuse('TD409','wrong profile'); end if;
  result := '{"deleted":true}';
 when 'totals' then
  if (day_utc between date '1970-01-01' and current_date+1 and version_no>0 and games>=0 and duration_ms>=0) is not true then
   perform refuse('TD400','invalid totals');
  end if;
  select * into previous from short_totals where owner=caller and source_profile=profile_id and utc_day=day_utc;
  if found and (previous.revision>version_no or (previous.revision=version_no and
    (previous.game_count,previous.active_ms)<>(games,duration_ms))) then
   perform refuse('TD409','stale or conflicting revision');
  end if;
  insert into short_totals values(caller,profile_id,day_utc,version_no,games,duration_ms)
   on conflict(owner,source_profile,utc_day) do update set
    revision=excluded.revision,game_count=excluded.game_count,active_ms=excluded.active_ms;
  result := jsonb_build_object('revision',version_no);
 when 'upload' then
  if item_id is null or body is null then perform refuse('TD400','invalid request'); end if;
  document := body::jsonb;
  -- Cheap bounds first. Malformed counters fail here or in the full validation.
  if jsonb_array_length(document->'windows')>max_windows
   or (select sum((a.value->>0)::numeric) from jsonb_array_elements(document->'windows') w,
     lateral jsonb_each(w.value->'actions') a)>max_actions
   or (select sum(p.value::numeric) from jsonb_array_elements(document->'windows') w,
     lateral jsonb_each_text(w.value->'pairs') p)>max_actions then
   perform refuse('TD400','aggregate limit');
  end if;
  if valid_aggregate(document,profile_id,item_id) is not true then perform refuse('TD400','invalid aggregate'); end if;
  receipt := encode(sha256(convert_to(body,'UTF8')),'hex');
  insert into history values(caller,item_id,profile_id,document->>'kind',6,document,receipt,body) on conflict do nothing;
  if not found and not exists(select from history where owner=caller and record_id=item_id and digest=receipt) then
   perform refuse('TD409','conflicting or deleted record');
  end if;
  result := jsonb_build_object('receipt',receipt);
 else perform refuse('TD400','invalid operation');
 end case;
 if usage_bytes(caller)>greatest(account_budget,used) then perform refuse('TD413','history storage limit'); end if;
 return result;
end $$;

create function tet4d.history_read(caller uuid, wanted text, args jsonb) returns jsonb
language plpgsql security definer set search_path=pg_catalog,tet4d,pg_temp as $$
begin
 perform set_config('tet4d.player',caller::text,true);
 case wanted
 when 'records' then return jsonb_build_object('records',coalesce((select jsonb_agg(jsonb_build_object(
   'record_id',h.record_id,'profile_id',h.source_profile,'kind',h.kind,'receipt',h.digest,'payload',h.payload) order by h.record_id)
  from (select * from history where owner=caller and payload is not null
   and record_id>coalesce((args->>'after')::uuid,'00000000-0000-0000-0000-000000000000')
   order by record_id limit least(coalesce((args->>'limit')::int,100),100)) h),'[]'));
 when 'totals' then return jsonb_build_object('totals',coalesce((select jsonb_agg(jsonb_build_object(
   'profile_id',t.source_profile,'day',t.utc_day,'revision',t.revision,'games',t.game_count,'active_ms',t.active_ms)
   order by t.source_profile,t.utc_day)
  from short_totals t where t.owner=caller and t.utc_day>date '0001-01-01'),'[]'));
 when 'progress' then return (select jsonb_build_object('games',count(*),
   'level',coalesce(max((payload->>'max_level')::numeric),0)::bigint)
  from history h where h.owner=caller and h.kind='play' and h.payload is not null);
 end case;
end $$;

grant usage on schema tet4d to tet4d_rules;
grant select,insert,update,delete on tet4d.history,tet4d.short_totals,tet4d.rate to tet4d_rules;
grant select on tet4d.payload_schemas to tet4d_rules;
