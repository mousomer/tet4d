// Existing Supabase data becomes Tet4D data without changing one identifier, and
// the ordinary path can be restored. Runs on plain PostgreSQL with an Auth stub.
import {test} from "node:test";
import assert from "node:assert/strict";
import {readFileSync, readdirSync} from "node:fs";
import {randomUUID as uuid} from "node:crypto";
import pg from "pg";
import {install, statement} from "../tools/install.mjs";

const server = process.env.TET4D_PG;
const read = path => readFileSync(new URL(path, import.meta.url), "utf8");
const issuer = "https://auth.test/auth/v1";
const migrations = new URL("../../supabase/migrations/", import.meta.url);

async function legacy(name, pilot) {
  const url = new URL(server);
  const admin = new pg.Client({connectionString: url.href});
  await admin.connect();
  await admin.query(`drop database if exists ${name} with (force)`);
  await admin.query(`create database ${name}`);
  await admin.end();
  url.pathname = name;
  const db = new pg.Client({connectionString: url.href});
  await db.connect();
  await db.query(read("auth_stub.sql"));
  for (const file of readdirSync(migrations).filter(f => f.endsWith(".sql")).sort())
    await db.query(readFileSync(new URL(file, migrations), "utf8").replace(/create extension[^;]*;/, ""));
  if (pilot) await db.query(read("first_pilot.sql"));
  return db;
}
const adapter = new URL("../../supabase/pilot/adapter.sql", import.meta.url);

test("ordinary and pilot accounts keep their UUID, records, markers and settings", async () => {
  const db = await legacy("tet4d_backfill", true);
  try {
    const [ordinary, teacher, pupil, lost] = [uuid(), uuid(), uuid(), uuid()];
    const [record, deleted, stray, profile] = [uuid(), uuid(), uuid(), uuid()];
    await db.query("insert into auth.users(id,email) values($1,'Me@Example.com'),($2,$4),($3,$5)",
      [ordinary, teacher, pupil, uuid() + "@accounts.invalid", uuid() + "@accounts.invalid"]);
    await db.query("insert into school.domains values('school.test')");
    await db.query("insert into school.people values($1,'teacher','school','t@school.test',true,true,false),($2,'class','teacher',null,false,false,false)", [teacher, pupil]);
    await db.query("insert into school.classes values('ROOM',$1,30,'2099-01-01',true)", [teacher]);
    await db.query("insert into school.members values('ROOM','pupil',$1)", [pupil]);
    const add = (owner, id) => db.query("insert into public.history values($1,$2,$3,'play',6,'{\"max_level\":4}','abc')", [owner, id, profile]);
    await add(ordinary, record);
    await db.query("insert into public.history(owner,record_id) values($1,$2)", [ordinary, deleted]);
    await db.query("insert into public.short_totals values($1,$2,'2026-01-02',3,2,77),($1,$2,'0001-01-01',1,0,0)", [pupil, profile]);
    // The ordinary schema allows such an owner only through its unvalidated history.
    await db.query("alter table public.history drop constraint history_auth_owner");
    await add(lost, stray);
    await install(db, {provider: adapter, issuer});
    const rows = async text => (await db.query(text)).rows;
    assert.deepEqual((await rows("select id from tet4d.players")).map(r => r.id).sort(), [ordinary, teacher, pupil, lost].sort());
    assert.deepEqual(await rows(`select distinct issuer from tet4d.identities`), [{issuer}]);
    assert.equal((await rows("select from tet4d.identities where subject<>player::text or handle<>player::text")).length, 0);
    assert.equal((await db.query("select from tet4d.identities where player=$1", [lost])).rowCount, 0);
    const people = Object.fromEntries((await rows("select * from tet4d.people")).map(p => [p.id, p]));
    assert.deepEqual([people[ordinary].origin, people[ordinary].email, people[ordinary].sync], ["earlier", "me@example.com", false]);
    assert.deepEqual([people[teacher].approved, people[pupil].recovery, people[pupil].sync], [true, "teacher", false]);
    assert.equal((await rows("select from tet4d.members where username='pupil'")).length, 1);
    const kept = Object.fromEntries((await rows("select * from tet4d.history")).map(h => [h.record_id, h]));
    assert.deepEqual([kept[record].owner, kept[record].digest, kept[record].submitted], [ordinary, "abc", null]);
    assert.equal(kept[deleted].payload, null);
    assert.equal(kept[stray].owner, lost);
    assert.equal((await rows("select from tet4d.short_totals")).length, 2);
    // Clients lose the direct path, and Auth changes need the backend.
    await db.query("set role authenticated");
    await assert.rejects(db.query("select * from public.history"), {code: "42501"});
    await assert.rejects(db.query("select public.history_sync('delete_profile',$1)", [profile]), {code: "42501"});
    await db.query("reset role");
    await assert.rejects(db.query("insert into auth.users(id) values($1)", [uuid()]), /requires the Tet4D backend/);
    await assert.rejects(db.query("delete from auth.users where id=$1", [ordinary]), /requires the Tet4D backend/);
    await assert.rejects(db.query("update auth.users set encrypted_password='x' where id=$1", [ordinary]), /requires the Tet4D backend/);
    assert.equal((await rows("select from tet4d.players")).length, 4);
    // Rollback returns the ordinary path to unchanged rows.
    await db.query(read("../../supabase/pilot/rollback.sql"));
    await db.query("select set_config('request.jwt.claim.sub',$1,false)", [ordinary]);
    await db.query("set role authenticated");
    assert.deepEqual((await rows("select record_id,digest from public.history")), [{record_id: record, digest: "abc"}]);
    await db.query("select public.history_sync('delete_record',$1,$2)", [profile, record]);
    assert.equal((await rows("select from public.history")).length, 0);
    await db.query("reset role");
    await db.query("insert into auth.users(id) values($1)", [uuid()]);
    // Once the way back is given up, the earlier copies go and Tet4D's stay.
    await db.query(read("../../supabase/pilot/retire.sql"));
    assert.equal((await rows("select to_regnamespace('school') n"))[0].n, null);
    assert.equal((await rows("select from public.history union all select from public.short_totals")).length, 0);
    assert.equal((await rows("select from tet4d.history")).length, 3);
  } finally { await db.end(); }
});

test("a project that never ran the pilot is migrated too, and a failure changes nothing", async () => {
  const db = await legacy("tet4d_backfill_plain", false);
  try {
    const owner = uuid();
    await db.query("insert into auth.users(id,email) values($1,'a@example.com')", [owner]);
    await assert.rejects(install(db, {provider: adapter}), /issuer/);
    assert.equal((await db.query("select to_regnamespace('tet4d') n")).rows[0].n, null);
    // The printed form installs the same and is as complete a unit.
    const printed = await statement({provider: adapter, issuer});
    await assert.rejects(db.query(printed.replace(/\nend \$tet4d_install\$;$/, "\nraise exception 'late failure';$&")), /late failure/);
    assert.equal((await db.query("select to_regnamespace('tet4d') n")).rows[0].n, null);
    await db.query(printed);
    assert.deepEqual((await db.query("select id from tet4d.players")).rows, [{id: owner}]);
    await assert.rejects(install(db), /already exists/);
  } finally { await db.end(); }
});
