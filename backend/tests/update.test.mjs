// An existing installation takes the current schema 6 document without losing or
// refusing anything it already holds. TET4D_PG is a disposable PostgreSQL server.
import {after, test} from "node:test";
import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {statement, update} from "../tools/install.mjs";
import {aggregate, ok, refused, uuid} from "./values.mjs";
import {scenarioSteps} from "./steps.mjs";
import {stack} from "./portable_stack.mjs";
import {sqlOperator, v1Driver} from "./v1_driver.mjs";

const server = process.env.TET4D_PG;
if (!["127.0.0.1", "localhost"].includes(new URL(server).hostname)) throw Error("disposable local server only");
const added = ["balanced_4d", "five_cell_4d", "standard_4d_6", "standard_4d_7"];
const current = JSON.parse(readFileSync(new URL("../../config/schema/game_history_v6.schema.json", import.meta.url), "utf8"));
const without = names => JSON.parse(JSON.stringify(current), (_, v) => Array.isArray(v) ? v.filter(x => !names.includes(x)) : v);

const main = await stack(server, "tet4d_update");
after(() => main.close());
const owner = main.db.owner;
const driver = v1Driver(main.base, sqlOperator(owner, main.app));
const steps = scenarioSteps(driver);
const pupil = await steps.join(await steps.room(await steps.teacher()), "pupil");
const token = pupil.session.token, profile = uuid();
const setDocument = document => owner.query("update tet4d.payload_schemas set document=$1 where version=6", [document]);
const stored = async () => (await owner.query("select document from tet4d.payload_schemas where version=6")).rows[0].document;
const run = async (work, options) => {
  const client = await owner.connect();
  try { return await work(client, options); } finally { client.release(); }
};
function upload(set) {
  const record = uuid(), game = JSON.parse(aggregate(profile, record));
  Object.assign(game.config, {dimension: 4, shape: [5, 10, 4, 4], view: "live_4d", set});
  return driver.uploadRecord({profile_id: profile, record_id: record, body: JSON.stringify(game)}, token);
}

test("a new installation accepts every current 4D set", async () => {
  for (const set of ["standard_4d_5", ...added]) ok(await upload(set));
});

for (const [name, apply] of [
  ["directly", () => run(update)],
  ["from the printed statement", async () => owner.query(await statement({}, update))],
]) test(`an older installation accepts the new sets once updated ${name}`, async () => {
  await owner.query("delete from tet4d.history");
  await setDocument(without(added));
  ok(await upload("standard_4d_5"));
  for (const set of added) refused(await upload(set), "invalid_request");
  const before = (await owner.query("select * from tet4d.history")).rows;
  await apply();
  assert.deepEqual(await stored(), current);
  assert.deepEqual((await owner.query("select * from tet4d.history")).rows, before);
  for (const set of added) ok(await upload(set));
  refused(await upload("unknown_set"), "invalid_request");
  await apply(); // A repeat changes nothing.
  assert.deepEqual(await stored(), current);
});

test("a second sign-in sees all four sets without exposing another pupil's games", async () => {
  await owner.query("delete from tet4d.history");
  const other = await steps.join(pupil.login.code, "other");
  for (const set of added) ok(await upload(set));
  const resumed = ok(await driver.signIn(pupil.login)).account;
  assert.equal(resumed.player_id, pupil.account.player_id);
  assert.deepEqual(resumed.progress, {games: added.length, level: JSON.parse(aggregate(profile, uuid())).max_level});
  assert.deepEqual(ok(await driver.signIn(other.login)).account.progress, {games: 0, level: 0});
});

test("a document that would refuse a stored record changes nothing", async () => {
  ok(await upload("five_cell_4d"));
  const narrower = {document: without(["five_cell_4d"])};
  await assert.rejects(run(update, narrower), /refuse a stored record/);
  await assert.rejects(statement(narrower, update).then(text => owner.query(text)), /refuse a stored record/);
  assert.deepEqual(await stored(), current);
});

test("queued games remain valid even when history is empty", async () => {
  await owner.query("delete from tet4d.history");
  for (const index of [0, 1]) {
    const document = structuredClone(current);
    const values = document.oneOf[index].properties.config.properties.set.enum;
    values.splice(values.indexOf("balanced_4d"), 1);
    await assert.rejects(run(update, {document}), /queued games/);
    await assert.rejects(statement({document}, update).then(sql => owner.query(sql)), /queued games/);
    assert.deepEqual(await stored(), current);
  }
  const document = structuredClone(current);
  document.oneOf[0].properties.config.properties.set.pattern = "^classic$";
  await assert.rejects(run(update, {document}), /only piece-set list extensions/);
  assert.deepEqual(await stored(), current);
});

test("an update needs an installation and supported rules", async () => {
  await assert.rejects(run(update, {document: {...current, format: "x"}}), /unsupported keyword/);
  await owner.query("begin; delete from tet4d.history; delete from tet4d.payload_schemas; commit");
  await assert.rejects(run(update), /no rows/);
});
