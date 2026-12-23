create extension if not exists pg_jsonschema with schema extensions;

create function public.valid_game_history(doc jsonb, profile_id uuid, item_id uuid)
returns boolean language plpgsql immutable set search_path = '' as $$
declare
    part jsonb;
    offset_ms bigint := 0;
    locks bigint := 0;
    layers bigint := 0;
begin
    if doc is null or not extensions.jsonb_matches_schema($schema${"oneOf":[{"type":"object","additionalProperties":false,"properties":{"schema":{"enum":[6]},"player_id":{"type":"string","pattern":"^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$"},"record_id":{"type":"string","pattern":"^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$"},"started":{"type":"string","pattern":"^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$"},"build":{"type":"string","pattern":"^[0-9]{1,4}([.][0-9]{1,4}){2}$"},"config":{"type":"object","additionalProperties":false,"properties":{"dimension":{"enum":[2,3,4]},"shape":{"type":"array","minItems":2,"maxItems":4,"items":{"type":"integer","minimum":0,"maximum":9007199254740991}},"set":{"enum":["classic","native_3d","embedded_2d","large_debug_3d","standard_4d_5","embedded_3d","large_debug_4d"]},"topology":{"enum":["bounded","custom"]},"initial_level":{"type":"integer","minimum":0,"maximum":9007199254740991},"gravity_ms":{"type":"integer","minimum":0,"maximum":9007199254740991},"binding":{"enum":["relative","absolute"]},"actor":{"enum":["human"]},"rules":{"enum":[1]},"view":{"enum":["live_2d","live_3d","live_4d"]},"assistance":{"enum":["none"]}},"required":["dimension","shape","set","topology","initial_level","gravity_ms","binding","actor","rules","view","assistance"]},"active_ms":{"type":"integer","minimum":0,"maximum":9007199254740991},"end":{"enum":["restart","switch","quit","top_out","completed"]},"kind":{"enum":["play"]},"locks":{"type":"integer","minimum":10},"score":{"type":"integer","minimum":0,"maximum":9007199254740991},"start_score":{"type":"integer","minimum":0,"maximum":9007199254740991},"layers":{"type":"integer","minimum":0,"maximum":9007199254740991},"clears":{"type":"object","additionalProperties":false,"patternProperties":{"^[1-9][0-9]?$":{"type":"integer","minimum":0,"maximum":9007199254740991}}},"max_level":{"type":"integer","minimum":0,"maximum":9007199254740991},"occupied":{"anyOf":[{"type":"integer","minimum":0,"maximum":9007199254740991},{"type":"null"}]},"windows":{"type":"array","minItems":1,"maxItems":4096,"items":{"type":"object","additionalProperties":false,"properties":{"start_ms":{"type":"integer","minimum":0,"maximum":9007199254740991},"duration_ms":{"type":"integer","minimum":1,"maximum":120000},"complete":{"type":"boolean"},"help_ms":{"type":"integer","minimum":0,"maximum":9007199254740991},"help_count":{"type":"integer","minimum":0,"maximum":9007199254740991},"actions":{"type":"object","additionalProperties":false,"patternProperties":{"^(auto_)?(move_(left|right|up|down|[xyzw]_(neg|pos))|rotate_([xyzw]{2}_)?(cw|ccw|pos|neg)|hard_drop|soft_drop|hold|camera_(orbit|zoom|pan|fit_view|reset_view|yaw_left|yaw_right|pitch_up|pitch_down)|retry|replace|play|next|previous|reset|topology_(bounded|wrap)|board_[xyzw]_(inc|dec))$":{"type":"array","minItems":7,"maxItems":7,"items":{"type":"integer","minimum":0,"maximum":9007199254740991}}}},"pairs":{"type":"object","additionalProperties":false,"patternProperties":{"^(move|rotate|w|camera|drop|hold|other)/(move|rotate|w|camera|drop|hold|other)$":{"type":"integer","minimum":0,"maximum":9007199254740991}}},"planning":{"type":"array","minItems":3,"maxItems":3,"items":{"type":"integer","minimum":0,"maximum":9007199254740991}},"travel":{"type":"object","additionalProperties":false,"patternProperties":{"^(orbit|zoom|pan)$":{"type":"number","minimum":0}}},"changes":{"type":"array","minItems":0,"maxItems":500,"items":{"type":"array","items":[{"type":"integer","minimum":0,"maximum":9007199254740991},{"enum":["level"]},{"type":"integer","minimum":0,"maximum":9007199254740991}],"minItems":3,"maxItems":3}},"locks":{"type":"integer","minimum":0,"maximum":9007199254740991},"layers":{"type":"integer","minimum":0,"maximum":9007199254740991},"score_delta":{"type":"integer"},"occupied":{"anyOf":[{"type":"integer","minimum":0,"maximum":9007199254740991},{"type":"null"}]},"peak":{"anyOf":[{"type":"integer","minimum":0,"maximum":9007199254740991},{"type":"null"}]},"level":{"type":"integer","minimum":0,"maximum":9007199254740991},"start_level":{"type":"integer","minimum":0,"maximum":9007199254740991}},"required":["start_ms","duration_ms","complete","help_ms","help_count","actions","pairs","planning","travel","changes","locks","layers","score_delta","occupied","peak","level","start_level"]}}},"required":["schema","player_id","record_id","started","build","config","active_ms","end","kind","locks","score","start_score","layers","clears","max_level","occupied","windows"]},{"type":"object","additionalProperties":false,"properties":{"schema":{"enum":[6]},"player_id":{"type":"string","pattern":"^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$"},"record_id":{"type":"string","pattern":"^[a-f0-9]{8}-[a-f0-9]{4}-4[a-f0-9]{3}-[89ab][a-f0-9]{3}-[a-f0-9]{12}$"},"started":{"type":"string","pattern":"^[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z$"},"build":{"type":"string","pattern":"^[0-9]{1,4}([.][0-9]{1,4}){2}$"},"config":{"type":"object","additionalProperties":false,"properties":{"dimension":{"enum":[2,3,4]},"shape":{"type":"array","minItems":2,"maxItems":4,"items":{"type":"integer","minimum":0,"maximum":9007199254740991}},"set":{"enum":["classic","native_3d","embedded_2d","large_debug_3d","standard_4d_5","embedded_3d","large_debug_4d"]},"topology":{"enum":["bounded","custom"]},"initial_level":{"type":"integer","minimum":0,"maximum":9007199254740991},"gravity_ms":{"type":"integer","minimum":0,"maximum":9007199254740991},"binding":{"enum":["relative","absolute"]},"actor":{"enum":["human"]},"rules":{"enum":[1]},"view":{"enum":["live_2d","live_3d","live_4d"]},"assistance":{"enum":["none"]}},"required":["dimension","shape","set","topology","initial_level","gravity_ms","binding","actor","rules","view","assistance"]},"active_ms":{"type":"integer","minimum":0,"maximum":9007199254740991},"end":{"enum":["restart","switch","quit","top_out","completed"]},"kind":{"enum":["explorer","tutorial"]},"completed":{"type":"boolean"},"windows":{"type":"array","minItems":1,"maxItems":4096,"items":{"type":"object","additionalProperties":false,"properties":{"start_ms":{"type":"integer","minimum":0,"maximum":9007199254740991},"duration_ms":{"type":"integer","minimum":1,"maximum":120000},"complete":{"type":"boolean"},"help_ms":{"type":"integer","minimum":0,"maximum":9007199254740991},"help_count":{"type":"integer","minimum":0,"maximum":9007199254740991},"actions":{"type":"object","additionalProperties":false,"patternProperties":{"^(auto_)?(move_(left|right|up|down|[xyzw]_(neg|pos))|rotate_([xyzw]{2}_)?(cw|ccw|pos|neg)|hard_drop|soft_drop|hold|camera_(orbit|zoom|pan|fit_view|reset_view|yaw_left|yaw_right|pitch_up|pitch_down)|retry|replace|play|next|previous|reset|topology_(bounded|wrap)|board_[xyzw]_(inc|dec))$":{"type":"array","minItems":7,"maxItems":7,"items":{"type":"integer","minimum":0,"maximum":9007199254740991}}}},"pairs":{"type":"object","additionalProperties":false,"patternProperties":{"^(move|rotate|w|camera|drop|hold|other)/(move|rotate|w|camera|drop|hold|other)$":{"type":"integer","minimum":0,"maximum":9007199254740991}}},"planning":{"type":"array","minItems":3,"maxItems":3,"items":{"type":"integer","minimum":0,"maximum":9007199254740991}},"travel":{"type":"object","additionalProperties":false,"patternProperties":{"^(orbit|zoom|pan)$":{"type":"number","minimum":0}}},"changes":{"type":"array","minItems":0,"maxItems":500,"items":{"type":"array","items":[{"type":"integer","minimum":0,"maximum":9007199254740991},{"enum":["level"]},{"type":"integer","minimum":0,"maximum":9007199254740991}],"minItems":3,"maxItems":3}}},"required":["start_ms","duration_ms","complete","help_ms","help_count","actions","pairs","planning","travel","changes"]}}},"required":["schema","player_id","record_id","started","build","config","active_ms","end","kind","completed","windows"]}]}$schema$::json,doc)
        or doc->>'player_id' is distinct from profile_id::text
        or doc->>'record_id' is distinct from item_id::text
        or jsonb_array_length(doc->'config'->'shape') <> (doc->'config'->>'dimension')::int
        then return false; end if;
    for part in select value from jsonb_array_elements(doc->'windows') loop
        if (part->>'start_ms')::bigint <> offset_ms or offset_ms % 120000 <> 0 then return false; end if;
        offset_ms := offset_ms + (part->>'duration_ms')::bigint;
        locks := locks + coalesce((part->>'locks')::bigint,0);
        layers := layers + coalesce((part->>'layers')::bigint,0);
    end loop;
    return offset_ms = (doc->>'active_ms')::bigint and
        (doc->>'kind' <> 'play' or (locks = (doc->>'locks')::bigint and layers = (doc->>'layers')::bigint));
end;
$$;
revoke all on function public.valid_game_history from public, anon, authenticated;

-- Only authenticated RPCs mutate rows. Null payloads are permanent tombstones.
create table public.history (
    owner uuid not null,
    record_id uuid not null,
    source_profile uuid,
    kind text check (kind in ('play','explorer','tutorial')),
    schema_version smallint check (schema_version = 6),
    payload jsonb,
    digest text,
    primary key (owner, record_id),
    check ((payload is null and source_profile is null and kind is null
            and schema_version is null and digest is null) or
           (payload is not null and source_profile is not null and kind is not null
            and schema_version is not null and digest is not null))
);
create index history_source on public.history(owner, source_profile);

create table public.short_totals (
    owner uuid not null,
    source_profile uuid not null,
    utc_day date not null,
    revision bigint not null check (revision > 0),
    game_count bigint not null check (game_count >= 0),
    active_ms bigint not null check (active_ms >= 0),
    primary key (owner, source_profile, utc_day)
);

alter table public.history enable row level security;
alter table public.short_totals enable row level security;
revoke all on public.history, public.short_totals from public, anon, authenticated;
grant select on public.history, public.short_totals to authenticated;
create policy own_history on public.history for select to authenticated
    using (owner = (select auth.uid()) and payload is not null);
create policy own_totals on public.short_totals for select to authenticated
    using (owner = (select auth.uid()) and utc_day > date '0001-01-01');

-- Serialize mutations per owner, including a delete arriving before an upload.
create function public.history_sync(
    operation text, profile_id uuid, item_id uuid default null,
    body text default null, day_utc date default null,
    version_no bigint default null, games bigint default null, duration_ms bigint default null
) returns text language plpgsql security definer set search_path = '' as $$
declare
    caller uuid := auth.uid();
    document jsonb;
    receipt text;
    previous public.short_totals%rowtype;
    marker constant date := date '0001-01-01';
begin
    if caller is null or profile_id is null then
        raise exception 'authentication and profile required' using errcode = '42501';
    end if;
    perform pg_advisory_xact_lock(hashtextextended(caller::text, 0));
    if operation = 'delete_profile' then
        update public.history set source_profile=null, kind=null, schema_version=null,
            payload=null, digest=null where owner=caller and source_profile=profile_id;
        delete from public.short_totals where owner=caller and source_profile=profile_id
            and utc_day <> marker;
        insert into public.short_totals values (caller,profile_id,marker,1,0,0)
            on conflict do nothing;
        return 'deleted';
    end if;
    if operation = 'delete_record' and item_id is not null then
        insert into public.history(owner,record_id) values (caller,item_id)
        on conflict (owner,record_id) do update set source_profile=null, kind=null,
            schema_version=null, payload=null, digest=null
            where history.source_profile=profile_id or history.source_profile is null;
        if not found then raise exception 'wrong profile'; end if;
        return 'deleted';
    end if;
    if exists (select from public.short_totals where owner=caller
            and source_profile=profile_id and utc_day=marker) then
        raise exception 'deleted profile';
    end if;
    if operation = 'totals' and day_utc between date '1970-01-01' and current_date + 1
            and version_no > 0 and games >= 0 and duration_ms >= 0 then
        select * into previous from public.short_totals where owner=caller
            and source_profile=profile_id and utc_day=day_utc;
        if found and (previous.revision > version_no or
            (previous.revision = version_no and
             (previous.game_count,previous.active_ms) <> (games,duration_ms))) then
            raise exception 'stale or conflicting revision';
        end if;
        insert into public.short_totals values
            (caller,profile_id,day_utc,version_no,games,duration_ms)
        on conflict (owner,source_profile,utc_day) do update set
            revision=excluded.revision,game_count=excluded.game_count,active_ms=excluded.active_ms;
        return version_no::text;
    end if;
    if operation is distinct from 'upload' or item_id is null or body is null
            or octet_length(body) > 1048576 then
        raise exception 'invalid request';
    end if;
    document := body::jsonb;
    if not public.valid_game_history(document,profile_id,item_id) then
        raise exception 'invalid aggregate';
    end if;
    receipt := encode(sha256(convert_to(body,'UTF8')),'hex');
    insert into public.history values
        (caller,item_id,profile_id,document->>'kind',6,document,receipt)
        on conflict do nothing;
    if not found and not exists (select from public.history
            where owner=caller and record_id=item_id and digest=receipt) then
        raise exception 'conflicting or deleted record';
    end if;
    return receipt;
end;
$$;
revoke all on function public.history_sync from public, anon, authenticated;
grant execute on function public.history_sync to authenticated;
