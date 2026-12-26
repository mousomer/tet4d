// The rehearsal between two plain databases with two issuers, and damaged input.
import {after, test} from "node:test";
import assert from "node:assert/strict";
import {cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {createHash} from "node:crypto";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {database, stack} from "./portable_stack.mjs";
import {sqlOperator, v1Driver} from "./v1_driver.mjs";
import {testIdentity} from "./test_identity.mjs";
import {rehearsal} from "./rehearsal.mjs";
import {scenarioSteps} from "./steps.mjs";
import {refused} from "./values.mjs";
import {exportData, freeze, importData, provision, verify} from "../tools/transfer.mjs";

const server = process.env.TET4D_PG;
async function side(name, issuer, domain) {
  const made = await stack(server, name, {identity: testIdentity(issuer), domain});
  after(() => made.close());
  const operator = sqlOperator(made.db.owner, made.app);
  return {db: made.db.owner, driver: v1Driver(made.base, operator), operator, app: made.app, identity: made.identity};
}
const source = await side("tet4d_move_a", "https://issuer-one.test");
rehearsal(source, await side("tet4d_move_b", "https://issuer-two.test", null));

test("every credential can be replaced without touching a player", async () => {
  const steps = scenarioSteps(source.driver);
  const player = await steps.join(await steps.room(await steps.teacher()));
  const {body} = await steps.store(player.session);
  const {n} = await source.operator.row("select count(*)::int n from tet4d.people");
  const client = await source.db.connect();
  try { assert.equal(await provision(client, source.identity, {all: true}), n); } finally { client.release(); }
  await source.app.maintain();
  assert.equal(source.identity.users.size, n);
  refused(await source.driver.getAccount(player.session.token), "unauthenticated");
  refused(await source.driver.signIn(player.login), "denied");
  const kept = await source.operator.row("select submitted from tet4d.history where owner=$1", player.account.player_id);
  assert.equal(kept.submitted, body);
});

test("damaged, foreign or invalid exports change nothing", async () => {
  const work = mkdtempSync(join(tmpdir(), "tet4d-damaged-")), good = join(work, "good"), logins = join(work, "logins");
  const steps = scenarioSteps(source.driver);
  await steps.store((await steps.join(await steps.room(await steps.teacher()))).session);
  const empty = await database(server, "tet4d_move_c");
  const from = await source.db.connect(), to = await empty.owner.connect();
  // Rewrites one file and, unless told otherwise, its checksum.
  function copy(name, table, edit, honest = true) {
    const dir = join(work, name), file = join(dir, table + ".jsonl");
    cpSync(good, dir, {recursive: true});
    const text = edit(readFileSync(file, "utf8"));
    writeFileSync(file, text);
    const manifest = JSON.parse(readFileSync(join(dir, "manifest.json")));
    if (honest) manifest.tables[table] = {rows: text.split("\n").length - 1, sha256: createHash("sha256").update(text).digest("hex")};
    writeFileSync(join(dir, "manifest.json"), JSON.stringify(manifest));
    return dir;
  }
  try {
    await freeze(from, true);
    await exportData(from, good, {identities: logins});
    const refuse = async (dir, reason, options) => {
      await assert.rejects(importData(to, dir, options), reason);
      assert.equal((await to.query("select from tet4d.players")).rowCount, 0);
    };
    await refuse(copy("cut", "history", t => t.slice(0, -40), false), /damaged/);
    await refuse(copy("short", "members", t => t.slice(t.indexOf("\n") + 1), false), /damaged/);
    await refuse(copy("orphan", "players", t => t.slice(t.indexOf("\n") + 1)), {code: "23503"});
    // A changed record no longer matches its receipt, even with a fresh checksum.
    await refuse(copy("receipt", "history", t => t.replace(/"max_level": \d+/, '"max_level": 99')), {code: "23514"});
    await refuse(copy("extra", "people", t => t.replace("{", '{"note": 1, ')), /content differs/);
    const other = copy("schema", "domains", t => t);
    const manifest = JSON.parse(readFileSync(join(other, "manifest.json")));
    writeFileSync(join(other, "manifest.json"), JSON.stringify({...manifest, schema: 2}));
    await refuse(other, /schema versions/);
    writeFileSync(join(other, "manifest.json"), JSON.stringify({...manifest, version: 2}));
    await refuse(other, /unknown transfer format/);
    await refuse(good, /keeps the logins/, {identities: logins, replace: true});
    // The untouched export still loads, here with its logins for the same issuer.
    await importData(to, good, {identities: logins});
    await verify(to, good, {identities: logins});
    await to.query("delete from tet4d.short_totals");
    await to.query("delete from tet4d.members");
    await assert.rejects(verify(to, good), /content differs/);
  } finally { from.release(); to.release(); await empty.close(); rmSync(work, {recursive: true}); }
});
