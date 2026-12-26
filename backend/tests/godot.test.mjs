// One Godot project, two backends, one changed variable. GODOT_BIN and
// TET4D_GODOT_PROJECT name the engine and an imported copy of the project, or a
// pack exported from it with the project's bin directory beside the pack.
// PYTHON_BIN names a Python with jsonschema, for the export of the shared computer.
import {test} from "node:test";
import assert from "node:assert/strict";
import {execFileSync, spawn} from "node:child_process";
import {createServer, request} from "node:http";
import {mkdirSync, mkdtempSync, readFileSync, renameSync, writeFileSync, rmSync} from "node:fs";
import {tmpdir} from "node:os";
import {fileURLToPath} from "node:url";
import {dirname, join} from "node:path";
import pg from "pg";
import {ok, refused, secret, mailbox} from "./suite.mjs";
import {scenarioSteps} from "./steps.mjs";
import {stack} from "./portable_stack.mjs";
import {localTarget} from "./target.mjs";
import {sqlOperator, v1Driver} from "./v1_driver.mjs";

const {GODOT_BIN, PYTHON_BIN, TET4D_GODOT_PROJECT, TET4D_PG, TET4D_TEST_URL} = process.env;
const source = [TET4D_GODOT_PROJECT.endsWith(".pck") ? "--main-pack" : "--path", TET4D_GODOT_PROJECT];
const local = path => fileURLToPath(new URL(path, import.meta.url));

async function play(address, settings, answer, link = () => {}) {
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
    for (const [, state] of output.matchAll(/LINK (\S+)\n/g)) if (!answered.has(state)) {
      answered.add(state);
      link(state);
      writeFileSync(join(inbox, state), "");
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

// Stands between the game and the backend, so that a test can cut the connection.
async function cable(base) {
  const target = new URL(base);
  let connected = true;
  const server = createServer((from, to) => {
    if (!connected) return from.socket.destroy();
    const on = request({host: target.hostname, port: target.port, method: from.method, headers: from.headers,
      path: target.pathname.replace(/\/$/, "") + from.url}, reply => { to.writeHead(reply.statusCode, reply.headers); reply.pipe(to); });
    on.on("error", () => to.destroy());
    from.pipe(on);
  });
  await new Promise(done => server.listen(0, "127.0.0.1", done));
  return {base: "http://127.0.0.1:" + server.address().port, set: state => { connected = state === "up"; },
    close: () => { server.closeAllConnections(); server.close(); }};
}

// Reads the export back: one entry per pupil, whatever code the export gave them.
function exported(database) {
  const work = mkdtempSync(join(tmpdir(), "tet4d-export-"));
  try {
    const lines = execFileSync(process.execPath, [local("../tools/statistics.mjs")], {env: {...process.env, TET4D_OWNER_DB: database}});
    if (lines.toString().trim() === '{"end" : 0}') return [];
    execFileSync(PYTHON_BIN, [local("../../tools/history/export_server.py"), join(work, "out"), "--key", join(work, "key"), "--new-key"], {input: lines});
    const table = name => {
      const [head, ...rows] = readFileSync(join(work, "out", name + ".csv"), "utf8").trim().split("\r\n").map(line => line.split(","));
      return rows.map(row => Object.fromEntries(head.map((column, i) => [column, row[i]])));
    };
    const players = {};
    const of = row => players[row.player] ??= {games: [], short: 0};
    for (const row of table("games")) of(row).games.push([row.dimension, row.locks, row.score].map(Number).join());
    for (const row of table("short_totals")) of(row).short += Number(row.count);
    return Object.values(players).map(p => ({...p, games: p.games.sort()}));
  } finally { rmSync(work, {recursive: true, force: true}); }
}

async function sharedComputer(base, operator, database) {
  const before = exported(database); // Results of earlier tests must stay as they were.
  const steps = scenarioSteps(v1Driver(base, operator)), wire = await cable(base);
  try {
    const output = await play(wire.base, {TET4D_E2E: "shared", TET4D_E2E_CODE: await steps.room(await steps.teacher()),
      TET4D_E2E_PASSWORD: secret()}, undefined, wire.set);
    const played = [...output.matchAll(/PLAYED (.+)/g)].map(([, line]) => JSON.parse(line));
    assert.equal(played.length, 6);
    // Games under ten pieces are kept as a daily count only.
    const expected = ["pupil-a", "pupil-b"].map(name => played.filter(p => p.pupil === name)).map(own => ({
      games: own.filter(p => p.locks >= 10).map(p => [p.dimension, p.locks, p.score].join()).sort(),
      short: own.filter(p => p.locks < 10).length}));
    const order = list => list.map(p => JSON.stringify(p)).sort();
    assert.deepEqual(order(exported(database)), order([...before, ...expected]));
  } finally { wire.close(); }
}

test("two pupils on one computer each get exactly their own statistics", {skip: !TET4D_PG}, async () => {
  const main = await stack(TET4D_PG, "tet4d_godot_shared");
  try { await sharedComputer(main.base, sqlOperator(main.db.owner, main.app), main.db.url); } finally { await main.close(); }
});

test("two pupils on one computer each get exactly their own statistics on Supabase", {skip: !TET4D_TEST_URL}, async () => {
  const {url, prefix, database} = localTarget(process.env);
  const db = new pg.Pool({connectionString: database, max: 2, allowExitOnIdle: true});
  await sharedComputer(url + "/functions/v1/tet4d/" + prefix, sqlOperator(db), database);
  await db.end();
});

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
