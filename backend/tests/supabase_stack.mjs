// One Supabase as a side of a test: a disposable local stack, or the hosted project
// that target.mjs has admitted.
import assert from "node:assert/strict";
import pg from "pg";
import {supabaseAuth} from "../src/adapters/supabase_auth.js";
import {admit, recorder} from "./synthetic.mjs";
import {sqlOperator, v1Driver} from "./v1_driver.mjs";

export async function connect({project, url, key, service, database, prefix,
  db = new pg.Pool({connectionString: database, max: 4, allowExitOnIdle: true})}) {
  await admit(db, project);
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
  const operator = sqlOperator(db, app), driver = v1Driver(url + root, operator);
  // Only a hosted project keeps a list of fixtures. A local stack is disposable as a whole.
  const record = project && recorder(db, driver);
  return {db, direct, app, operator, service, root, unprefixed: entry, driver, record,
    identity: supabaseAuth({url, key: service, issuer: url + "/auth/v1"})};
}
