// One Supabase as a side of a test: a disposable local stack, or the hosted project
// that target.mjs has admitted.
import assert from "node:assert/strict";
import pg from "pg";
import {supabaseAuth} from "../src/adapters/supabase_auth.js";
import {sqlOperator, v1Driver} from "./v1_driver.mjs";

// The suites write accounts and history, so refuse a database that holds anybody's.
// Auth is asked too: an account that never confirmed its address exists only there.
// The backend creates every login as <id>@accounts.invalid, without a phone number.
export async function onlySynthetic(client) {
  const {rows: [found]} = await client.query(`select
    (select count(*) from public.history)+(select count(*) from public.short_totals) earlier,
    (select count(*) from auth.users where email is distinct from id::text||'@accounts.invalid' or phone is not null) logins,
    (select count(*) from tet4d.people where email not like '%.test') addresses,
    (select count(*) from tet4d.domains where domain not like '%.test') schools`);
  if (Object.values(found).some(Number)) throw Error("this database holds more than synthetic data: " + JSON.stringify(found));
}

export async function connect({url, key, service, database, prefix}) {
  const db = new pg.Pool({connectionString: database, max: 4, allowExitOnIdle: true});
  await onlySynthetic(db);
  await db.query("insert into tet4d.domains values('school.test') on conflict do nothing");

  async function direct(method, path, {body, token, apikey = key, headers} = {}) {
    const response = await fetch(url + path, {method, redirect: "error", signal: AbortSignal.timeout(20000), headers: {apikey, "Content-Type": "application/json",
      Authorization: "Bearer " + (token ?? apikey), ...headers}, body: body && JSON.stringify(body)});
    const text = await response.text();
    let data; try { data = JSON.parse(text); } catch { data = text; }
    return {status: response.status, data};
  }
  const entry = "/functions/v1/tet4d", root = entry + "/" + prefix;
  const app = {async maintain() {
    const reply = await direct("POST", root + "/maintenance", {body: {}, apikey: service});
    assert.equal(reply.status, 200);
    return reply.data;
  }};
  const operator = sqlOperator(db, app);
  return {db, direct, app, operator, service, root, unprefixed: entry, driver: v1Driver(url + root, operator),
    identity: supabaseAuth({url, key: service, issuer: url + "/auth/v1"})};
}
