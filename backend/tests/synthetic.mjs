// Which accounts a test run may share a database with. An address cannot answer that:
// a real pupil in a class has none, and the login the backend creates looks like a
// fixture's. So a database must say that it was approved for tests, and by which name.
// On a hosted project every account must also be on the list of recorded fixtures.
const everyone = `select 'login' kind,id from auth.users union select 'history',owner from public.history
  union select 'history',owner from public.short_totals union select 'player',id from tet4d.players`;
// Names one exact set of accounts. Swapping one account for another changes it.
const digest = "encode(sha256(convert_to(coalesce(string_agg(kind||':'||id,',' order by kind,id),''),'UTF8')),'hex')";
export const local = "local";
const known = name => name === local || /^[a-z]{20}$/.test(name);

// Counts what breaks the conventions of synthetic data. The backend creates every login
// as <id>@accounts.invalid, without a phone number. Earlier tests used example.com. This
// finds obvious strangers. It never shows that an account is a fixture.
async function strangers(client) {
  const {rows: [found]} = await client.query(`with usual as (select id from auth.users where phone is null
      and (email=id::text||'@accounts.invalid' or email like '%@example.com'))
    select (select count(*) from (select owner from public.history union all select owner from public.short_totals) h
      where owner not in (select id from usual)) earlier,
    (select count(*) from auth.users where id not in (select id from usual)) logins,
    (select count(*) from tet4d.people where email not like '%.test' and email not like '%@example.com') addresses,
    (select count(*) from tet4d.domains where domain not like '%.test') schools`);
  if (Object.values(found).some(Number)) throw Error("this database holds more than synthetic data: " + JSON.stringify(found));
}

// What the owner reviews before an approval: every account, and the digest of that set.
export async function census(client) {
  const {rows: [found]} = await client.query(`select ${digest} digest, coalesce(json_agg(json_build_object('kind',kind,'id',id) order by kind,id),'[]') accounts from (${everyone}) e`);
  return found;
}

// Records exactly the set that the owner reviewed, also when more accounts are approved
// later. One statement reads the set, so the set that is compared is the one recorded.
export async function approve(client, project, reviewed) {
  if (!known(project) || !/^[0-9a-f]{64}$/.test(reviewed)) throw Error("approve a project by its reference and the digest of its accounts");
  await strangers(client);
  await client.query(`do $approve$ declare found text; ids uuid[]; begin
    select ${digest}, array_agg(distinct id) into found,ids from (${everyone}) e;
    if found<>'${reviewed}' then raise exception 'the accounts are not the ones that were reviewed'; end if;
    create schema if not exists tet4d_test;
    create table if not exists tet4d_test.dataset(one boolean primary key default true check(one), project text not null);
    create table if not exists tet4d_test.fixtures(id uuid primary key);
    insert into tet4d_test.dataset(project) values('${project}') on conflict do nothing;
    if (select project from tet4d_test.dataset)<>'${project}' then raise exception 'approved under another name'; end if;
    insert into tet4d_test.fixtures select unnest(ids) on conflict do nothing;
  end $approve$`);
}

// Runs before the first write. A local stack is approved while it is still empty.
export async function admit(client, project = local) {
  if (!known(project)) throw Error("name the project by its reference");
  await strangers(client);
  const {rows: [{approved}]} = await client.query("select to_regclass('tet4d_test.dataset') is not null approved");
  if (!approved) {
    if (project !== local) throw Error("the owner has not approved this project for tests");
    const found = await census(client);
    if (found.accounts.length) throw Error("this local stack held accounts before its first test, so reset it");
    return approve(client, local, found.digest);
  }
  const {rows: [dataset]} = await client.query("select project from tet4d_test.dataset");
  if (dataset?.project !== project) throw Error("this database was approved under another name");
  if (project === local) return;
  const {rows: [{n}]} = await client.query(`select count(distinct id) n from (${everyone}) e where id not in (select id from tet4d_test.fixtures)`);
  if (Number(n)) throw Error(`this project holds ${n} accounts that no test recorded`);
}

// Collects what a run registers, for record() to list as fixtures. A run that stops
// before that leaves unknown accounts, and the next one is refused until the owner looks.
export function recorder(client, driver) {
  const {register} = driver;
  let made = [];
  driver.register = async (login, ...rest) => {
    const reply = await register(login, ...rest);
    if (reply.status === 200) made.push({code: login.code, username: login.username, email: login.email});
    return reply;
  };
  return async function record() {
    const logins = made;
    if (!logins.length) return;
    await client.query(`with logins as (select value l from jsonb_array_elements($1::jsonb)),
      made as (select player from tet4d.members join logins on code=upper(l->>'code') and username=lower(l->>'username')
        union select id from tet4d.people join logins on email=lower(l->>'email'))
      insert into tet4d_test.fixtures select player from made
        union select subject::uuid from tet4d.identities join made using(player) on conflict do nothing`, [JSON.stringify(logins)]);
    made = made.slice(logins.length);
  };
}
