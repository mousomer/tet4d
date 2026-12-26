// The shared behaviour through real local Auth, PostgREST and Edge, then every
// direct path that a learner's own token opens at the provider.
import {test} from "node:test";
import assert from "node:assert/strict";
import {scenarios, uuid, aggregate} from "./suite.mjs";
import {accessChecks} from "./supabase_access.mjs";
import {connect, onlySynthetic} from "./supabase_stack.mjs";
import {localTarget} from "./target.mjs";

const stack = await connect(localTarget(process.env)), {db} = stack;
scenarios(stack.driver);
accessChecks(stack);

test("a database that holds anybody's data is refused", async () => {
  const client = await db.connect();
  try {
    await onlySynthetic(client);
    // Auth logins need no Tet4D account. The guard admits one that the backend announced.
    const login = values => ["insert into tet4d.credential_work values('test',$1,now()+interval '1 minute')",
      `insert into auth.users(id,email,phone) values($1::uuid,${values})`];
    for (const statements of [["insert into tet4d.domains values('school.example')"],
      ["update tet4d.people set email='a@real.example' where id=(select id from tet4d.people where email is not null limit 1)"],
      login("'a@real.example',null"), login("null,'441110000000'"), login("$1||'@accounts.invalid','441110000000'")]) {
      const id = uuid();
      await client.query("begin");
      for (const text of statements) assert.equal((await client.query(text, text.includes("$1") ? [id] : [])).rowCount, 1);
      await assert.rejects(onlySynthetic(client), /more than synthetic/, statements.at(-1));
      await client.query("rollback");
    }
    // The form that the backend creates stays allowed.
    const id = uuid();
    await client.query("begin");
    for (const text of login("$1||'@accounts.invalid',null")) await client.query(text, [id]);
    await onlySynthetic(client);
  } finally { await client.query("rollback"); client.release(); }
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
