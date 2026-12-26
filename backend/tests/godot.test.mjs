// One Godot project, two backends, one changed variable. GODOT_BIN and
// TET4D_GODOT_PROJECT name the engine and an imported copy of the project, or a
// pack exported from it with the project's bin directory beside the pack.
import {test} from "node:test";
import assert from "node:assert/strict";
import {spawn} from "node:child_process";
import {mkdirSync, mkdtempSync, renameSync, writeFileSync, rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {fileURLToPath} from "node:url";
import {dirname, join} from "node:path";
import pg from "pg";
import {ok, refused, secret, mailbox} from "./suite.mjs";
import {scenarioSteps} from "./steps.mjs";
import {stack} from "./portable_stack.mjs";
import {localTarget} from "./target.mjs";
import {sqlOperator, v1Driver} from "./v1_driver.mjs";

const {GODOT_BIN, TET4D_GODOT_PROJECT, TET4D_PG, TET4D_TEST_URL} = process.env;
const source = [TET4D_GODOT_PROJECT.endsWith(".pck") ? "--main-pack" : "--path", TET4D_GODOT_PROJECT];
const local = path => fileURLToPath(new URL(path, import.meta.url));

async function play(address, settings, answer) {
  const home = mkdtempSync(join(tmpdir(), "tet4d-e2e-"));
  const inbox = join(home, "inbox");
  mkdirSync(inbox);
  const child = spawn(GODOT_BIN, ["--headless", ...source, "--script", local("godot_client.gd")], {cwd: dirname(TET4D_GODOT_PROJECT), env: {
    PATH: process.env.PATH, HOME: home, XDG_DATA_HOME: home, XDG_CONFIG_HOME: home, XDG_CACHE_HOME: home,
    TET4D_SYNTHETIC_SCHOOL: "1", TET4D_API_URL: address, TET4D_E2E_INBOX: inbox, ...settings}});
  let output = "";
  const answered = new Set();
  child.stdout.on("data", async chunk => {
    output += chunk;
    for (const [, address] of output.matchAll(/CODE_WANTED (\S+)\n/g)) if (!answered.has(address)) {
      answered.add(address);
      const file = join(inbox, address); // Appears complete, so the game never reads half a code.
      writeFileSync(file + ".part", await answer(address));
      renameSync(file + ".part", file);
    }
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

// Two installations: the first enters by class code or school address, plays and
// converts. The second starts empty and must show the same account.
async function journey(base, operator, route) {
  const driver = v1Driver(base, operator);
  const steps = scenarioSteps(driver);
  const school = mailbox();
  const entry = route === "school" ? {TET4D_E2E_SCHOOL: school} : {TET4D_E2E_CODE: await steps.room(await steps.teacher())};
  const password = secret(), email = mailbox("personal.test");
  const output = await play(base, {...entry, TET4D_E2E_PASSWORD: password, TET4D_E2E_EMAIL: email,
    TET4D_E2E_PLAY: local("../../supabase/tests/play.json")}, address => operator.proof(address));
  const [, player] = output.match(/PLAYER (\S+)/), [, record, receipt] = output.match(/RECORD (\S+) (\S+)/);
  const signed = ok(await driver.signIn({kind: "email", email, password}));
  assert.equal(signed.account.player_id, player);
  const {records} = ok(await driver.listHistory({}, signed.session.token));
  assert.deepEqual(records.map(r => [r.record_id, r.receipt]), [[record, receipt]]);
  if (route === "school") refused(await driver.signIn({kind: "email", email: school, password}), "denied");
  const other = await play(base, {TET4D_E2E: "second", TET4D_E2E_PASSWORD: password, TET4D_E2E_EMAIL: email});
  const shown = text => [text.match(/PLAYER (\S+)/)[1], text.match(/SUMMARY (.+)/)[1]];
  assert.match(shown(output)[1], /^Saved games: 1 · Highest level: \d+$/);
  assert.deepEqual(shown(other), shown(output));
}

for (const route of ["class", "school"]) {
  test(`the game completes the ${route} journey on plain PostgreSQL`, {skip: !TET4D_PG}, async () => {
    const main = await stack(TET4D_PG, "tet4d_godot_" + route);
    try { await journey(main.base, sqlOperator(main.db.owner, main.app), route); } finally { await main.close(); }
  });

  test(`the game completes the ${route} journey on Supabase`, {skip: !TET4D_TEST_URL}, async () => {
    const {url, prefix, database} = localTarget(process.env);
    const db = new pg.Pool({connectionString: database, max: 2, allowExitOnIdle: true});
    await journey(url + "/functions/v1/tet4d/" + prefix, sqlOperator(db), route);
    await db.end();
  });
}

test("an unreachable service still leaves guest play", async () => {
  await play("http://127.0.0.1:9", {TET4D_E2E: "outage"});
});
