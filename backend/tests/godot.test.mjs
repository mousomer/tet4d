// One Godot project, two backends, one changed variable. GODOT_BIN and
// TET4D_GODOT_PROJECT name the engine and an imported copy of the project, or a
// pack exported from it with the project's bin directory beside the pack.
import {test} from "node:test";
import assert from "node:assert/strict";
import {spawn} from "node:child_process";
import {mkdtempSync, writeFileSync, rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {fileURLToPath} from "node:url";
import {dirname, join} from "node:path";
import pg from "pg";
import {ok, secret, mailbox} from "./suite.mjs";
import {scenarioSteps} from "./steps.mjs";
import {stack} from "./portable_stack.mjs";
import {sqlOperator, v1Driver} from "./v1_driver.mjs";

const {GODOT_BIN, TET4D_GODOT_PROJECT, TET4D_PG, TET4D_TEST_URL, TET4D_TEST_DB} = process.env;
const source = [TET4D_GODOT_PROJECT.endsWith(".pck") ? "--main-pack" : "--path", TET4D_GODOT_PROJECT];
const local = path => fileURLToPath(new URL(path, import.meta.url));

async function play(address, settings, answer) {
  const home = mkdtempSync(join(tmpdir(), "tet4d-e2e-"));
  const inbox = join(home, "inbox");
  const child = spawn(GODOT_BIN, ["--headless", ...source, "--script", local("godot_client.gd")], {cwd: dirname(TET4D_GODOT_PROJECT), env: {
    PATH: process.env.PATH, HOME: home, XDG_DATA_HOME: home, XDG_CONFIG_HOME: home, XDG_CACHE_HOME: home,
    TET4D_SYNTHETIC_SCHOOL: "1", TET4D_API_URL: address, TET4D_E2E_INBOX: inbox, ...settings}});
  let output = "";
  let answered = false;
  child.stdout.on("data", async chunk => {
    output += chunk;
    const wanted = output.match(/CODE_WANTED (\S+)\n/);
    if (wanted && !answered) { answered = true; writeFileSync(inbox, await answer(wanted[1])); }
  });
  child.stderr.on("data", chunk => { output += chunk; });
  const limit = setTimeout(() => child.kill("SIGKILL"), 120000);
  const status = await new Promise(done => child.on("close", done));
  clearTimeout(limit);
  rmSync(home, {recursive: true, force: true});
  assert.equal(status, 0, output.slice(-3000));
  assert.ok(!output.includes("SCRIPT ERROR"), output.slice(-3000));
  assert.match(output, /RESULT \{"failures":\[\]\}/);
  return output;
}

async function journey(base, operator) {
  const driver = v1Driver(base, operator);
  const steps = scenarioSteps(driver);
  const code = await steps.room(await steps.teacher());
  const password = secret(), email = mailbox("personal.test");
  const output = await play(base, {TET4D_E2E_CODE: code, TET4D_E2E_PASSWORD: password, TET4D_E2E_EMAIL: email,
    TET4D_E2E_PLAY: local("../../supabase/tests/play.json")}, address => operator.proof(address));
  const [, player] = output.match(/PLAYER (\S+)/), [, record, receipt] = output.match(/RECORD (\S+) (\S+)/);
  const signed = ok(await driver.signIn({kind: "email", email, password}));
  assert.equal(signed.account.player_id, player);
  const {records} = ok(await driver.listHistory({}, signed.session.token));
  assert.deepEqual(records.map(r => [r.record_id, r.receipt]), [[record, receipt]]);
}

test("the game completes the account journey on plain PostgreSQL", {skip: !TET4D_PG}, async () => {
  const main = await stack(TET4D_PG, "tet4d_godot");
  try { await journey(main.base, sqlOperator(main.db.owner, main.app)); } finally { await main.close(); }
});

test("the game completes the account journey on Supabase", {skip: !TET4D_TEST_URL}, async () => {
  const db = new pg.Pool({connectionString: TET4D_TEST_DB, max: 2, allowExitOnIdle: true});
  await journey(TET4D_TEST_URL + "/functions/v1/tet4d", sqlOperator(db));
  await db.end();
});

test("an unreachable service still leaves guest play", async () => {
  await play("http://127.0.0.1:9", {TET4D_E2E: "outage"});
});
