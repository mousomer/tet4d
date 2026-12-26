// Every direct path that a learner's own token opens at Supabase. The local suite
// and the hosted run share these checks. The expected answers were observed on a
// local stack on 2026-12-26. A hosted project that differs needs a look, not a
// looser check.
import {test} from "node:test";
import assert from "node:assert/strict";
import {scenarioSteps} from "./steps.mjs";
import {aggregate, ok, refused, secret, uuid} from "./values.mjs";

// A status alone cannot tell a refusal from an outage: our guard on Auth answers
// 500, and so does a broken mail service. The code and message name who refused.
export function answers(what, {status, data}, expected) {
  const seen = {status, code: data?.error ?? data?.error_code ?? data?.code, message: data?.message};
  assert.deepEqual({...seen, message: expected.message && seen.message}, {message: undefined, ...expected}, `${what} answered ${JSON.stringify(seen)}`);
}
export const answer = {
  learner: {status: 403, code: "42501"},     // PostgreSQL refuses the role
  anonymous: {status: 401, code: "42501"},
  absent: {status: 404, code: "PGRST205"},   // not in an exposed schema
  hidden: {status: 406, code: "PGRST106"},   // the schema itself is not exposed
  closed: {status: 404, code: "not_found"},  // our function
  signup: {status: 422, code: "signup_disabled"},
  guard: message => ({status: 500, code: "P0001", message}),
  address: {status: 400, code: "email_address_invalid"}, // hosted Auth checks the address first
};

export function accessChecks({direct, driver, operator, service, root, unprefixed, ownEmail = answer.guard("login names never change")}) {
  const steps = scenarioSteps(driver);
  const users = async () => Number((await operator.row("select count(*) n from auth.users")).n);
  // One call through the function, Auth, PostgREST and PostgreSQL, then Auth directly.
  async function serving(token) {
    ok(await driver.getAccount(token), "the service must be healthy");
    assert.equal((await direct("GET", "/auth/v1/user", {token})).status, 200, "Auth must accept this token");
  }
  async function learner() {
    const login = await steps.enrol("school"), {session: {token}, account} = ok(await driver.signIn(login));
    const {subject} = await operator.row("select subject from tet4d.identities where player=$1", account.player_id);
    await serving(token);
    return {login, token, account, subject};
  }

  test("a learner's token reaches no data and no rule outside the backend", async () => {
    const {token, account} = await learner();
    await steps.store({token});
    for (const [who, options] of [["learner", {token}], ["anonymous", {}]]) {
      for (const table of ["history", "short_totals"]) answers(`${who} ${table}`, await direct("GET", "/rest/v1/" + table, options), answer[who]);
      for (const table of ["people", "players"]) answers(`${who} ${table}`, await direct("GET", "/rest/v1/" + table, options), answer.absent);
      answers(`${who} schema`, await direct("GET", "/rest/v1/people", {...options, headers: {"Accept-Profile": "tet4d"}}), answer.hidden);
      const profile = uuid(), record = uuid();
      answers(`${who} history_sync`, await direct("POST", "/rest/v1/rpc/history_sync", {...options,
        body: {operation: "upload", profile_id: profile, item_id: record, body: aggregate(profile, record)}}), answer[who]);
      answers(`${who} command`, await direct("POST", "/rest/v1/rpc/tet4d_command", {...options,
        body: {op: "account", args: {}, identity: {issuer: "x", subject: account.player_id, session: "x"}}}), answer[who]);
    }
    await serving(token);
  });

  // A wrong prefix and a wrong credential give the same 404. Only the service key
  // succeeding on the same path shows that the credential was what failed.
  test("maintenance needs both the prefix and the service key", async () => {
    const {token} = await learner();
    const call = (base, options, method = "POST") => direct(method, base + "/maintenance", {body: method === "POST" ? {} : undefined, ...options});
    const allowed = async () => assert.equal((await call(root, {apikey: service})).status, 200, "the service key must be accepted");
    await allowed();
    for (const [who, options] of [["learner", {token}], ["publishable key", {}], ["wrong key", {token: "x"}]])
      answers(who + " on the real path", await call(root, options), answer.closed);
    answers("service key with GET", await call(root, {apikey: service}, "GET"), answer.closed);
    for (const base of [unprefixed, unprefixed + "/" + "q".repeat(48)])
      answers("service key on a wrong path", await call(base, {apikey: service}), answer.closed);
    await allowed();
  });

  test("Auth refuses changes that the backend did not ask for", async () => {
    const {login, token, subject} = await learner();
    const bound = () => operator.row("select email,phone,email_change,phone_change,md5(encrypted_password) secret from auth.users where id=$1", subject);
    const before = await bound(), count = await users();
    const email = () => uuid() + "@personal.test", own = "/auth/v1/user", admin = "/auth/v1/admin/users";
    const [create, rename, password, remove] = ["registration requires the Tet4D backend", "login names never change",
      "password change requires the Tet4D backend", "deletion requires the Tet4D backend"].map(answer.guard);
    answers("signup", await direct("POST", "/auth/v1/signup", {body: {email: email(), password: secret()}}), answer.signup);
    answers("admin create", await direct("POST", admin, {apikey: service, body: {email: email(), password: secret(), email_confirm: true}}), create);
    answers("own password", await direct("PUT", own, {token, body: {password: secret()}}), password);
    // Auth sends mail before it saves the change, so this one needs a working mail service.
    // Hosted Auth refuses a .test address before that, so the rule is also asked directly.
    answers("own email", await direct("PUT", own, {token, body: {email: email()}}), ownEmail);
    await assert.rejects(operator.row("update auth.users set email_change=$2 where id=$1", subject, email()), /login names never change/);
    answers("admin email", await direct("PUT", `${admin}/${subject}`, {apikey: service, body: {email: email(), email_confirm: true}}), rename);
    answers("admin password", await direct("PUT", `${admin}/${subject}`, {apikey: service, body: {password: secret()}}), password);
    answers("admin delete", await direct("DELETE", `${admin}/${subject}`, {apikey: service}), remove);
    assert.deepEqual(await bound(), before);
    assert.equal(await users(), count);
    await serving(token);
    ok(await driver.signIn(login), "nothing changed");
  });

  test("signing in at Auth directly gives no Tet4D access", async () => {
    const login = await steps.enrol("school");
    const {account} = ok(await driver.signIn(login));
    const {email} = await operator.row("select u.email from auth.users u join tet4d.identities i on i.subject=u.id::text where i.player=$1", account.player_id);
    const grant = await direct("POST", "/auth/v1/token?grant_type=password", {body: {email, password: login.password}});
    assert.equal(grant.status, 200);
    refused(await driver.getAccount(grant.data.access_token), "unauthenticated");
    refused(await driver.listHistory({}, grant.data.access_token), "unauthenticated");
  });

  test("ending the provider session ends access at once", async () => {
    const {session} = ok(await driver.signIn(await steps.enrol("school")));
    await direct("POST", "/auth/v1/logout?scope=local", {token: session.token, body: {}});
    refused(await driver.getAccount(session.token), "unauthenticated");
  });

  test("deletion and refused registrations leave no Auth user", async () => {
    const code = await steps.room(await steps.teacher(), 1);
    const student = await steps.join(code);
    const before = await users();
    refused(await driver.register({kind: "class", code, username: "late", password: secret()}), "denied");
    assert.equal(await users(), before);
    ok(await driver.deleteAccount({confirmation: "DELETE"}, student.session.token));
    assert.equal(await users(), before - 1);
    assert.equal(Number((await operator.row("select count(*) n from tet4d.credential_work where due<=now()")).n), 0);
  });
}
