// The shared behaviour through real local Auth, PostgREST and Edge, then every
// direct path that a learner's own token opens at the provider.
import {test} from "node:test";
import assert from "node:assert/strict";
import pg from "pg";
import {scenarios, ok, refused, secret, uuid, aggregate} from "./suite.mjs";
import {sqlOperator, v1Driver} from "./v1_driver.mjs";

// url, key and service come from `supabase status` of a disposable stack.
const {TET4D_TEST_URL: url, TET4D_TEST_KEY: key, TET4D_TEST_SERVICE: service, TET4D_TEST_DB: database} = process.env;
if (!/^http:\/\/127\.0\.0\.1:/.test(url)) throw Error("disposable local stack only");
const db = new pg.Pool({connectionString: database, max: 4, allowExitOnIdle: true});
await db.query("insert into tet4d.domains values('school.test') on conflict do nothing");

async function direct(method, path, {body, token, apikey = key} = {}) {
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
const operator = sqlOperator(db, app);
const driver = v1Driver(url + "/functions/v1/tet4d", operator);
const steps = scenarios(driver);
const users = async () => Number((await operator.row("select count(*) n from auth.users")).n);
const closed = (reply, what) => assert.ok(reply.status >= 400 && reply.status < 600, `${what} answered ${reply.status}`);

test("a learner's token reaches no data and no rule outside the backend", async () => {
  const login = await steps.enrol("school");
  const {session: {token}, account} = ok(await driver.signIn(login));
  await steps.store({token});
  for (const path of ["history", "short_totals", "people", "players"])
    closed(await direct("GET", "/rest/v1/" + path, {token}), path);
  const schema = await fetch(url + "/rest/v1/people", {headers: {apikey: key, Authorization: "Bearer " + token, "Accept-Profile": "tet4d"}});
  assert.ok(schema.status >= 400);
  const profile = uuid(), record = uuid();
  closed(await direct("POST", "/rest/v1/rpc/history_sync", {token, body: {operation: "upload", profile_id: profile, item_id: record, body: aggregate(profile, record)}}), "history_sync");
  const forged = {op: "account", args: {}, identity: {issuer: "x", subject: account.player_id, session: "x"}};
  closed(await direct("POST", "/rest/v1/rpc/tet4d_command", {token, body: forged}), "command as learner");
  closed(await direct("POST", "/rest/v1/rpc/tet4d_command", {body: forged}), "command as anonymous");
  closed(await direct("POST", "/functions/v1/tet4d/maintenance", {token, body: {}}), "maintenance");
});

test("Auth refuses changes that the backend did not ask for", async () => {
  const login = await steps.enrol("school");
  const {session: {token}, account} = ok(await driver.signIn(login));
  const {subject} = await operator.row("select subject from tet4d.identities where player=$1", account.player_id);
  const before = await users();
  closed(await direct("POST", "/auth/v1/signup", {body: {email: uuid() + "@example.com", password: secret()}}), "signup");
  closed(await direct("POST", "/auth/v1/admin/users", {apikey: service, body: {email: uuid() + "@example.com", password: secret(), email_confirm: true}}), "admin create");
  closed(await direct("PUT", "/auth/v1/user", {token, body: {password: secret()}}), "own password");
  closed(await direct("PUT", "/auth/v1/user", {token, body: {email: uuid() + "@example.com"}}), "own email");
  closed(await direct("PUT", "/auth/v1/admin/users/" + subject, {apikey: service, body: {password: secret()}}), "admin password");
  closed(await direct("DELETE", "/auth/v1/admin/users/" + subject, {apikey: service}), "admin delete");
  assert.equal(await users(), before);
  ok(await driver.signIn(login), "nothing changed");
});

test("signing in at Auth directly gives no Tet4D access", async () => {
  const login = await steps.enrol("school");
  const {account} = ok(await driver.signIn(login));
  const {email} = await operator.row("select u.email from auth.users u join tet4d.identities i on i.subject=u.id::text where i.player=$1", account.player_id);
  const grant = await direct("POST", "/auth/v1/token?grant_type=password", {body: {email, password: login.password}});
  assert.equal(grant.status, 200);
  refused(driver, await driver.getAccount(grant.data.access_token), "unauthenticated");
  refused(driver, await driver.listHistory({}, grant.data.access_token), "unauthenticated");
});

test("ending the provider session ends access at once", async () => {
  const {session} = ok(await driver.signIn(await steps.enrol("school")));
  await direct("POST", "/auth/v1/logout?scope=local", {token: session.token, body: {}});
  refused(driver, await driver.getAccount(session.token), "unauthenticated");
});

test("deletion and refused registrations leave no Auth user", async () => {
  const code = await steps.room(await steps.teacher(), 1);
  const student = await steps.join(code);
  const before = await users();
  refused(driver, await driver.register({kind: "class", code, username: "late", password: secret()}), "denied");
  assert.equal(await users(), before);
  ok(await driver.deleteAccount({confirmation: "DELETE"}, student.session.token));
  assert.equal(await users(), before - 1);
  assert.equal(Number((await operator.row("select count(*) n from tet4d.credential_work where due<=now()")).n), 0);
});

test("the portable validator agrees with pg_jsonschema", async () => {
  const profile = uuid(), record = uuid(), base = JSON.parse(aggregate(profile, record));
  const cases = [base];
  const values = [null, true, -1, 0, 1.5, 2.0, 1e20, "", "play", "level", [], [1], {}, {a: 1}, 2 ** 53];
  (function visit(node, path) {
    for (const [name, value] of Object.entries(node)) {
      const at = [...path, name];
      for (const replacement of values) { const copy = structuredClone(base); at.slice(0, -1).reduce((o, k) => o[k], copy)[name] = replacement; cases.push(copy); }
      const without = structuredClone(base), parent = at.slice(0, -1).reduce((o, k) => o[k], without);
      if (Array.isArray(parent)) parent.splice(Number(name), 1); else delete parent[name];
      cases.push(without);
      const extra = structuredClone(base), host = at.slice(0, -1).reduce((o, k) => o[k], extra);
      if (!Array.isArray(host)) { host["x" + name] = value; cases.push(extra); }
      if (value && typeof value === "object") visit(value, at);
    }
  })(base, []);
  const {rows} = await db.query(`select e.value as doc, tet4d.matches(e.value,s.document) ours,
     extensions.jsonb_matches_schema(s.document::json,e.value) theirs
    from tet4d.payload_schemas s, jsonb_array_elements($1::jsonb) e`, [JSON.stringify(cases)]);
  assert.equal(rows.length, cases.length);
  assert.ok(rows.some(r => r.ours) && rows.filter(r => !r.ours).length > 500);
  assert.deepEqual(rows.filter(r => r.ours !== r.theirs).map(r => r.doc), []);
});
