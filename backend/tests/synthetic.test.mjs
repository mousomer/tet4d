// Whom a test run may share a database with. Runs on plain PostgreSQL with an Auth stub.
import {after, test} from "node:test";
import assert from "node:assert/strict";
import {randomUUID as uuid} from "node:crypto";
import {install} from "../tools/install.mjs";
import {legacy} from "./legacy_stack.mjs";
import {admit, approve, census, local, recorder} from "./synthetic.mjs";

const project = "abcdefghijklmnopqrst", other = "tsrqponmlkjihgfedcba", issuer = "https://auth.test/auth/v1";
const db = await legacy("tet4d_synthetic", false);
await install(db, {provider: new URL("../../supabase/pilot/adapter.sql", import.meta.url), issuer});
await db.query("insert into tet4d.domains values('school.test')");
after(() => db.end());

const approveAll = async () => approve(db, project, (await census(db)).digest);

// Every case starts from the same empty backend.
const it = (name, work) => test(name, async () => {
  await db.query("begin");
  try { await work(); } finally { await db.query("rollback"); }
});
async function refusedAfter(pattern, change, name = project) {
  await db.query("savepoint before");
  await change();
  await assert.rejects(admit(db, name), pattern);
  await db.query("rollback to before");
  await admit(db, name);
}
// The guard on Auth admits a login that the backend announced.
async function login(id, email = id + "@accounts.invalid", phone = null) {
  await db.query("insert into tet4d.credential_work values('test',$1,now()+interval '1 minute')", [id]);
  await db.query("insert into auth.users(id,email,phone) values($1,$2,$3)", [id, email, phone]);
}
// What a completed registration leaves behind, with ids of its own as on Supabase.
async function pupil(username, {code = "ROOM", player = uuid(), subject = uuid()} = {}) {
  await login(subject);
  await db.query("insert into tet4d.players(id) values($1)", [player]);
  await db.query("insert into tet4d.people(id,origin,recovery) values($1,'class','teacher')", [player]);
  await db.query("insert into tet4d.members values($1,$2,$3)", [code, username, player]);
  await db.query("insert into tet4d.identities(issuer,subject,handle,player) values($1,$2,$2,$3)", [issuer, subject, player]);
}
async function teacher(email = "t@school.test") {
  const id = uuid();
  await login(id);
  await db.query("insert into tet4d.players(id) values($1)", [id]);
  await db.query("insert into tet4d.people(id,origin,recovery,email) values($1,'teacher','school',$2)", [id, email]);
  await db.query("insert into tet4d.identities(issuer,subject,handle,player) values($1,$2,$2,$3)", [issuer, id, id]);
  await db.query("insert into tet4d.classes values('ROOM',$1,30,'2099-01-01',true)", [id]);
}

it("a hosted project needs the owner's approval of exactly these accounts", async () => {
  await assert.rejects(admit(db, project), /not approved/);
  await teacher(); await pupil("one");
  const {accounts, digest} = await census(db);
  assert.deepEqual(accounts.map(a => a.kind), ["login", "login", "player", "player"]);
  for (const [name, set] of [["short", digest], ["x'; drop schema tet4d; --", digest], [project, "4"], [project, 4], [project, undefined], [project, digest.slice(1)], [project, digest + "'"]])
    await assert.rejects(approve(db, name, set), /by its reference/);
  await db.query("savepoint wrong");
  await assert.rejects(approve(db, project, "0".repeat(64)), /not the ones that were reviewed/);
  await db.query("rollback to wrong");
  await assert.rejects(admit(db, project), /not approved/, "a refused approval approves nothing");
  await approve(db, project, digest);
  await admit(db, project);
  await db.query("savepoint named");
  await assert.rejects(admit(db, other), /another name/);
  await assert.rejects(admit(db, local), /another name/);
  await assert.rejects(approve(db, other, digest), /another name/);
  await db.query("rollback to named");
});

it("an account swapped for another is not approved, first or later", async () => {
  await teacher(); await pupil("one");
  const swap = async () => {
    const before = await census(db);
    await db.query("savepoint swap");
    await db.query("delete from tet4d.players where id=(select player from tet4d.members)");
    await db.query("delete from auth.users where id not in (select subject::uuid from tet4d.identities)");
    await pupil("real");
    const after_ = await census(db);
    assert.equal(after_.accounts.length, before.accounts.length);
    assert.notEqual(after_.digest, before.digest);
    await assert.rejects(approve(db, project, before.digest), /not the ones that were reviewed/);
    await db.query("rollback to swap");
  };
  await swap();
  await approveAll();
  await swap();
  // A repeated approval covers what was reviewed then, and nobody who came after.
  const {digest} = await census(db);
  await approve(db, project, digest);
  await pupil("later");
  await db.query("savepoint later");
  await assert.rejects(approve(db, project, digest), /not the ones that were reviewed/);
  await db.query("rollback to later");
  await assert.rejects(admit(db, project), /no test recorded/);
  await approveAll();
  await admit(db, project);
});

it("an unrecorded account is refused, however synthetic it looks", async () => {
  await teacher();
  await approveAll();
  const unknown = /no test recorded/;
  await refusedAfter(unknown, () => pupil("real"));
  await refusedAfter(unknown, () => login(uuid()));
  await refusedAfter(unknown, () => login(uuid(), "a@example.com"));
  await refusedAfter(unknown, () => db.query("insert into tet4d.players default values"));
});

it("an unrecorded owner of history is refused", async () => {
  await approveAll();
  await db.query("alter table public.history drop constraint history_auth_owner");
  await refusedAfter(/more than synthetic/, () => db.query("insert into public.history(owner,record_id) values($1,$1)", [uuid()]));
  await refusedAfter(/no test recorded/, async () => {
    const id = uuid();
    await login(id);
    await db.query("insert into public.history(owner,record_id) values($1,$1)", [id]);
  });
});

it("an obvious stranger is refused, and cannot be approved", async () => {
  await approveAll();
  const id = uuid();
  for (const change of [() => login(id, "a@real.example"), () => login(id, "a@notexample.com"), () => login(id, null, "441110000000"),
    () => login(id, id + "@accounts.invalid", "441110000000"), () => teacher("a@real.example"),
    () => db.query("insert into tet4d.domains values('school.example')")]) {
    await refusedAfter(/more than synthetic/, change);
    await db.query("savepoint stranger");
    await change();
    await assert.rejects(approveAll(), /more than synthetic/);
    await db.query("rollback to stranger");
  }
});

it("a run records only the accounts that it registered", async () => {
  await approveAll();
  const driver = {register: async ({username, email, status = 200}) => {
    if (status === 200) await (email ? teacher(email.toLowerCase()) : pupil(username.toLowerCase())); // As the backend stores them.
    return {status};
  }};
  const record = recorder(db, driver);
  await record();
  await driver.register({kind: "teacher", email: "T@school.test"});
  await driver.register({kind: "class", code: "room", username: "One"});
  await driver.register({kind: "class", code: "room", username: "late", status: 403});
  await assert.rejects(admit(db, project), /no test recorded/, "a run that stops before recording blocks the next");
  await record();
  await admit(db, project);
  await refusedAfter(/holds 2 accounts/, () => pupil("late"));
  await record();
});

it("a local stack is approved only while it is empty", async () => {
  await db.query("savepoint empty");
  await admit(db);
  await teacher();
  await admit(db);
  await assert.rejects(admit(db, project), /another name/);
  await db.query("rollback to empty");
  await login(uuid());
  await assert.rejects(admit(db), /reset it/);
});
