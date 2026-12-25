// The disposable Supabase stack as one side of a test.
import assert from "node:assert/strict";
import pg from "pg";
import {supabaseAuth} from "../src/adapters/supabase_auth.js";
import {sqlOperator, v1Driver} from "./v1_driver.mjs";

// url, key and service come from `supabase status` of a disposable stack.
export const {TET4D_TEST_URL: url, TET4D_TEST_KEY: key, TET4D_TEST_SERVICE: service, TET4D_TEST_DB: database} = process.env;
if (!/^http:\/\/127\.0\.0\.1:/.test(url)) throw Error("disposable local stack only");
export const db = new pg.Pool({connectionString: database, max: 4, allowExitOnIdle: true});
await db.query("insert into tet4d.domains values('school.test') on conflict do nothing");

export async function direct(method, path, {body, token, apikey = key} = {}) {
  const response = await fetch(url + path, {method, headers: {apikey, "Content-Type": "application/json",
    Authorization: "Bearer " + (token ?? apikey)}, body: body && JSON.stringify(body)});
  const text = await response.text();
  let data; try { data = JSON.parse(text); } catch { data = text; }
  return {status: response.status, data};
}
const app = {async maintain() {
  const reply = await direct("POST", "/functions/v1/tet4d/maintenance", {body: {}, apikey: service});
  assert.equal(reply.status, 200);
  return reply.data;
}};
export const operator = sqlOperator(db, app);
export const driver = v1Driver(url + "/functions/v1/tet4d", operator);
export const identity = supabaseAuth({url, key: service, issuer: url + "/auth/v1"});
export {app};
