// The shared behaviour on plain PostgreSQL, plus failures that need a controllable
// issuer or mail service. TET4D_PG is the URL of a disposable PostgreSQL server.
import {after, test} from "node:test";
import assert from "node:assert/strict";
import {scenarios, ok, refused, mailbox, secret, uuid, aggregate, sha} from "./suite.mjs";
import {stack} from "./portable_stack.mjs";
import {sqlOperator, v1Driver} from "./v1_driver.mjs";
import {createApp} from "../src/app.js";
import {postgresStore} from "../src/adapters/postgres_store.js";
import {serve} from "../src/node_host.js";
import {testIdentity} from "./test_identity.mjs";

const server = process.env.TET4D_PG;
if (!["127.0.0.1", "localhost"].includes(new URL(server).hostname)) throw Error("disposable local server only");
const logs = [];
const main = await stack(server, "tet4d_contract", {log: entry => logs.push(entry)});
after(() => main.close());
const operator = sqlOperator(main.db.owner, main.app);
const driver = v1Driver(main.base, operator);
const steps = scenarios(driver);
const count = async (text, ...values) => Number((await operator.row(`select count(*) n from ${text}`, ...values)).n);

test("a repeated registration returns the first result", async () => {
  const code = await steps.room(await steps.teacher());
  const login = {kind: "class", code, username: "retry", password: secret()};
  const key = uuid(), before = main.identity.users.size;
  const both = await Promise.all([driver.register(login, null, key), driver.register(login, null, key)]);
  assert.ok(both.some(r => r.status === 200));
  for (const r of both) if (r.status !== 200) refused(r, "conflict");
  ok(await driver.register(login, null, key));
  assert.equal(main.identity.users.size, before + 1);
  assert.equal(await operator.members(code), 1);
  refused(await driver.register({...login, username: "other"}, null, key), "conflict");
  refused(await driver.register(login, null, "not-a-uuid"), "invalid_request");
});

test("an issuer outage leaves no account and no orphan", async () => {
  const code = await steps.room(await steps.teacher());
  const login = {kind: "class", code, username: "outage", password: secret()};
  main.identity.down = true;
  try { assert.equal((await driver.register(login)).status, 503); } finally { main.identity.down = false; }
  assert.equal(await operator.members(code), 0);
  ok(await driver.register(login));
  // A credential whose completion never arrived is swept by its handle.
  const handle = uuid();
  await main.identity.create(handle, secret());
  await operator.row("insert into tet4d.credential_work values($1,$2,now())", main.identity.issuer, handle);
  await main.app.maintain();
  assert.equal(main.identity.users.has(handle), false);
  assert.equal(await count("tet4d.credential_work where due<=now()"), 0);
});

test("a class that fills between the two steps leaves nothing behind", async () => {
  const code = await steps.room(await steps.teacher(), 1);
  const {create} = main.identity;
  const before = main.identity.users.size;
  main.identity.create = async (...args) => { await operator.row("update tet4d.classes set open=false where code=$1", code); return create(...args); };
  try { refused(await driver.register({kind: "class", code, username: "late", password: secret()}), "denied"); }
  finally { main.identity.create = create; }
  assert.equal(main.identity.users.size, before);
  assert.equal(await count("tet4d.registrations where not done"), 0);
});

test("a failed password change can be retried with the same ticket", async () => {
  const owner = await steps.teacher();
  const code = await steps.room(owner);
  const student = await steps.join(code);
  const {ticket} = ok(await driver.issueTicket({code, username: "student"}, owner.session.token));
  main.identity.down = true;
  try { assert.equal((await driver.redeemTicket({proof: ticket, password: secret()})).status, 503); } finally { main.identity.down = false; }
  ok(await driver.signIn(student.login), "the account is not locked");
  const password = secret();
  ok(await driver.redeemTicket({proof: ticket, password}));
  ok(await driver.signIn({...student.login, password}));
  // A crash inside the window unlocks by itself.
  await operator.row("update tet4d.people set resetting=now()+interval '1 minute' where id=$1", student.account.player_id);
  refused(await driver.signIn({...student.login, password}), "denied");
  await operator.row("update tet4d.people set resetting=now()-interval '1 second' where id=$1", student.account.player_id);
  ok(await driver.signIn({...student.login, password}));
});

test("deletion erases the player even when the issuer is down", async () => {
  const login = await steps.enrol("school");
  const signed = ok(await driver.signIn(login));
  await steps.store(signed.session);
  const users = main.identity.users.size;
  main.identity.down = true;
  try { ok(await driver.deleteAccount({confirmation: "DELETE"}, signed.session.token)); } finally { main.identity.down = false; }
  assert.equal(await operator.playerExists(signed.account.player_id), false);
  assert.equal(main.identity.users.size, users);
  await main.app.maintain();
  assert.equal(main.identity.users.size, users - 1);
});

test("a teacher with classes cannot delete the account", async () => {
  const owner = await steps.teacher();
  await steps.room(owner);
  refused(await driver.deleteAccount({confirmation: "DELETE"}, owner.session.token), "conflict");
});

test("failed mail is retried and never reported to the caller", async () => {
  const email = mailbox();
  main.mail.down = true;
  try { ok(await driver.sendChallenge({kind: "school", email})); } finally { main.mail.down = false; }
  assert.ok(!main.mail.outbox.some(m => m.recipient === email));
  await main.app.maintain();
  const sent = main.mail.outbox.filter(m => m.recipient === email);
  assert.equal(sent.length, 1);
  await main.app.maintain();
  assert.equal(main.mail.outbox.filter(m => m.recipient === email).length, 1);
  ok(await driver.register({kind: "school", email, proof: sent[0].proof, password: secret()}));
});

test("bindings decide ownership: missing, revoked and foreign ones are refused", async () => {
  const login = await steps.enrol("school"), other = await steps.enrol("school");
  const signed = ok(await driver.signIn(login)), kept = ok(await driver.signIn(other));
  await assert.rejects(operator.row("insert into tet4d.identities(issuer,subject,handle,player) select issuer,subject,'x',$1 from tet4d.identities where player=$2",
    kept.account.player_id, signed.account.player_id), {code: "23505"});
  await operator.row("update tet4d.identities set revoked=now() where player=$1", signed.account.player_id);
  refused(await driver.getAccount(signed.session.token), "unauthenticated");
  refused(await driver.listHistory({}, signed.session.token), "unauthenticated");
  refused(await driver.signIn(login), "denied");
  ok(await driver.getAccount(kept.session.token));
  // A credential the issuer knows but Tet4D never bound proves nothing.
  const handle = uuid(), password = secret();
  await main.identity.create(handle, password);
  const grant = await main.identity.authenticate(handle, password);
  refused(await driver.getAccount(grant.token), "unauthenticated");
  assert.equal(await operator.playerExists(signed.account.player_id), true);
});

test("another issuer and subject keep the player, history and progress", async () => {
  const code = await steps.room(await steps.teacher());
  const pupil = await steps.join(code, "mover"), other = await steps.join(code, "stayer");
  const {receipt, record} = await steps.store(pupil.session);
  const id = pupil.account.player_id;
  const before = ok(await driver.getAccount(pupil.session.token));
  const history = ok(await driver.listHistory({}, pupil.session.token));
  const bound = await operator.row("select issuer,subject,handle from tet4d.identities where player=$1", id);

  // The same application and database with a second provider behind the same port.
  const second = testIdentity("https://issuer-two.test");
  const app = createApp({identity: second, store: postgresStore(main.db.login), mail: main.mail, log: () => {}});
  const host = await serve(app, 0);
  try {
    const next = v1Driver("http://127.0.0.1:" + host.address().port, operator);
    const login = {...pupil.login, password: secret()}, handle = uuid();
    const subject = await second.create(handle, login.password);
    refused(await next.signIn(login), "denied");
    await operator.row("select tet4d.rebind($1,$2,$3,$4)", id, second.issuer, handle, subject);

    const signed = ok(await next.signIn(login));
    assert.deepEqual(signed.account, before);
    assert.equal(signed.account.player_id, id);
    assert.deepEqual(ok(await next.listHistory({}, signed.session.token)), history);
    assert.deepEqual([history.records[0].record_id, history.records[0].receipt], [record, receipt]);
    const now = await operator.row("select issuer,subject from tet4d.identities where player=$1 and revoked is null", id);
    assert.deepEqual(now, {issuer: second.issuer, subject});
    assert.notEqual(now.subject, bound.subject);
    // Neither issuer accepts the other's tokens, and the old login opens nothing.
    refused(await driver.getAccount(pupil.session.token), "unauthenticated");
    refused(await driver.signIn(pupil.login), "denied");
    refused(await driver.getAccount(signed.session.token), "unauthenticated");
    refused(await next.getAccount(other.session.token), "unauthenticated");
    // A login that belongs to somebody else cannot be attached.
    await assert.rejects(operator.row("select tet4d.rebind($1,$2,$3,$4)", other.account.player_id, second.issuer, handle, subject), {code: "TD409"});
    ok(await driver.getAccount(other.session.token));
    // The way back uses the earlier credential.
    await operator.row("select tet4d.rebind($1,$2,$3,$4)", id, bound.issuer, bound.handle, bound.subject);
    refused(await next.getAccount(signed.session.token), "unauthenticated");
    assert.deepEqual(ok(await driver.signIn(pupil.login)).account, before);
  } finally { host.closeAllConnections(); host.close(); }
});

test("the database login reaches nothing but the command", async () => {
  const db = main.db.login;
  for (const table of ["players", "identities", "history", "people", "proofs", "tickets"])
    await assert.rejects(db.query(`select * from tet4d.${table}`), {code: "42501"});
  await assert.rejects(db.query("select tet4d.history_change($1,'delete_profile','{}')", [uuid()]), {code: "42501"});
  await assert.rejects(db.query("select tet4d.rebind($1,'a','b','c')", [uuid()]), {code: "42501"});
  await assert.rejects(db.query("select tet4d.freeze(true)"), {code: "42501"});
  await assert.rejects(db.query("set role tet4d_rules"), {code: "42501"});
});

test("row security confines the history functions to one player", async () => {
  const mine = ok(await driver.signIn(await steps.enrol("school"))), theirs = ok(await driver.signIn(await steps.enrol("school")));
  await steps.store(mine.session); await steps.store(theirs.session);
  const client = await main.db.owner.connect();
  try {
    await client.query("begin");
    await client.query("set local role tet4d_rules");
    assert.equal((await client.query("select * from tet4d.history")).rowCount, 0);
    await client.query("select set_config('tet4d.player',$1,true)", [mine.account.player_id]);
    const {rows} = await client.query("select distinct owner from tet4d.history");
    assert.deepEqual(rows, [{owner: mine.account.player_id}]);
    assert.equal((await client.query("delete from tet4d.history where owner=$1", [theirs.account.player_id])).rowCount, 0);
  } finally { await client.query("rollback"); client.release(); }
});

test("submission rate and storage limits keep their codes", async () => {
  const signed = ok(await driver.signIn(await steps.enrol("school")));
  const id = signed.account.player_id, token = signed.session.token;
  // Start just after a minute boundary so that the bucket cannot roll over.
  const second = new Date().getSeconds();
  if (second > 50) await new Promise(done => setTimeout(done, (61 - second) * 1000));
  const day = {profile_id: uuid(), day: "2026-01-02", games: 1, active_ms: 1};
  for (let revision = 1; revision <= 30; revision++) ok(await driver.putTotals({...day, revision}, token));
  refused(await driver.putTotals({...day, revision: 31}, token), "rate_limited");
  await operator.row("update tet4d.rate set calls=1 where owner=$1", id);
  await operator.row("insert into tet4d.history(owner,record_id) select $1,gen_random_uuid() from generate_series(1,4*1024*4-1)", id);
  refused(await driver.deleteRecord({profile_id: uuid(), record_id: uuid()}, token), "limit_reached");
});

test("malformed requests, paths and versions are refused before any rule runs", async () => {
  const signed = ok(await driver.signIn(await steps.enrol("school")));
  const headers = {Authorization: "Bearer " + signed.session.token};
  const post = (path, body) => fetch(main.base + path, {method: "POST", headers, body}).then(async r => [r.status, (await r.json()).error]);
  assert.deepEqual(await post("/v2/account/deletion", "{}"), [404, "not_found"]);
  assert.deepEqual(await post("/v1/nothing", "{}"), [404, "not_found"]);
  assert.deepEqual(await post("/v1/account/deletion", "{"), [400, "invalid_request"]);
  assert.deepEqual(await post("/v1/history/uploads", "x".repeat(3 * 1024 * 1024)), [400, "invalid_request"]);
  assert.deepEqual(await post("/v1/account/upload-preference", '{"enabled":true,"player_id":"x"}'), [400, "invalid_request"]);
  refused(await driver.listHistory({limit: 101}, signed.session.token), "invalid_request");
  const profile = uuid(), record = uuid();
  refused(await driver.uploadRecord({profile_id: profile, record_id: record, body: "{broken"}, signed.session.token), "invalid_request");
  refused(await driver.uploadRecord({profile_id: profile, record_id: record, body: '{"windows":' + "[".repeat(5000)}, signed.session.token), "invalid_request");
  const {receipt} = await steps.store(signed.session, profile, record);
  assert.equal(receipt, sha(aggregate(profile, record)));
});

test("history pages without gaps", async () => {
  const signed = ok(await driver.signIn(await steps.enrol("school")));
  const profile = uuid(), stored = [];
  for (let i = 0; i < 5; i++) stored.push((await steps.store(signed.session, profile)).record);
  const seen = [];
  for (let after; ;) {
    const {records} = ok(await driver.listHistory({limit: 2, ...(after && {after})}, signed.session.token));
    if (!records.length) break;
    seen.push(...records.map(r => r.record_id));
    after = seen.at(-1);
  }
  assert.deepEqual(seen, stored.sort());
});

test("freezing stops every command and is reported as temporary", async () => {
  const signed = ok(await driver.signIn(await steps.enrol("school")));
  await operator.row("select tet4d.freeze(true)");
  try {
    assert.equal((await driver.getAccount(signed.session.token)).status, 503);
    await assert.rejects(main.app.maintain());
  } finally { await operator.row("select tet4d.freeze(false)"); }
  ok(await driver.getAccount(signed.session.token));
});

test("logs carry no address, password, token or code", () => {
  assert.ok(logs.length > 0);
  for (const entry of logs) assert.ok(Object.keys(entry).every(k => ["operation", "step", "fault"].includes(k)), JSON.stringify(entry));
  assert.ok(!/@|Pw-|Bearer|[0-9a-f]{8}-[0-9a-f]{4}/.test(JSON.stringify(logs)), JSON.stringify(logs));
});
