// What the analysis export reads: every player's own results, and nobody's name.
import {after, test} from "node:test";
import assert from "node:assert/strict";
import {stack} from "./portable_stack.mjs";
import {sqlOperator, v1Driver} from "./v1_driver.mjs";
import {scenarioSteps} from "./steps.mjs";
import {ok, uuid} from "./values.mjs";
import {statement, statistics} from "../tools/statistics.mjs";

const main = await stack(process.env.TET4D_PG, "tet4d_statistics");
after(() => main.close());
const driver = v1Driver(main.base, sqlOperator(main.db.owner, main.app));
const steps = scenarioSteps(driver);

test("statistics are read per player, exactly as uploaded and without names", async () => {
  const teacher = await steps.teacher(), code = await steps.room(teacher);
  const [a, b] = [await steps.join(code, "Visible-name-a"), await steps.join(code, "Visible-name-b")];
  const first = await steps.store(a.session), elsewhere = await steps.store(a.session), other = await steps.store(b.session);
  const removed = await steps.store(b.session, other.profile);
  ok(await driver.deleteRecord({profile_id: other.profile, record_id: removed.record}, b.session.token));
  ok(await driver.putTotals({profile_id: first.profile, day: "2026-12-26", revision: 2, games: 2, active_ms: 900}, a.session.token));
  const gone = uuid();
  ok(await driver.deleteProfile({profile_id: gone}, b.session.token));

  const client = await main.db.owner.connect();
  let lines;
  try { lines = await statistics(client); } finally { client.release(); }
  const rows = lines.map(line => JSON.parse(line)), end = rows.pop();
  assert.deepEqual(end, {end: rows.length});
  const of = player => rows.filter(row => row.player === player.account.player_id);
  assert.deepEqual(of(a).filter(r => r.body.includes("windows")).map(r => r.body).sort(), [first.body, elsewhere.body].sort());
  assert.deepEqual(of(a).filter(r => !r.body.includes("windows")).map(r => [r.profile, JSON.parse(r.body)]),
    [[first.profile, {day: "2026-12-26", revision: 2, count: 2, active_ms: 900}]]);
  assert.deepEqual(of(b).map(r => r.body), [other.body]);
  assert.equal(rows.length, 4);
  for (const word of ["Visible-name", code, teacher.login.email, "@"]) assert.ok(!lines.join().toLowerCase().includes(word.toLowerCase()), word);
  assert.doesNotMatch(statement, /;/);
});
