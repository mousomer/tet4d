// One Godot project, two backends, one changed variable. GODOT_BIN and
// TET4D_GODOT_PROJECT name the engine and an imported copy of the project, or a
// pack exported from it with the project's bin directory beside the pack.
// PYTHON_BIN names a Python with jsonschema, for the export of the shared computer.
import {test} from "node:test";
import assert from "node:assert/strict";
import {execFileSync, spawn} from "node:child_process";
import {createServer, request} from "node:http";
import {createHmac} from "node:crypto";
import {existsSync, mkdirSync, mkdtempSync, readFileSync, renameSync, writeFileSync, rmSync} from "node:fs";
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

// Runs both export tools and reads the CSV files as an analyst would: by code.
function exported(database, work) {
  const out = mkdtempSync(join(work, "out-")), key = join(work, "key");
  const lines = execFileSync(process.execPath, [local("../tools/statistics.mjs")], {env: {...process.env, TET4D_OWNER_DB: database}});
  if (lines.toString().trim() === '{"end" : 0}') return {};
  execFileSync(PYTHON_BIN, [local("../../tools/history/export_server.py"), out, "--key", key, ...existsSync(key) ? [] : ["--new-key"]], {input: lines});
  const read = "import csv,json,sys;print(json.dumps([list(csv.DictReader(open(f'{sys.argv[1]}/{n}.csv',newline=''))) for n in sys.argv[2:]]))";
  const [games, windows, actions, changes, short] = JSON.parse(execFileSync(PYTHON_BIN,
    ["-c", read, out, "games", "windows", "actions", "changes", "short_totals"], {maxBuffer: 1e8}));
  const players = {}, of = row => players[row.player] ??= {games: [], short: []};
  for (const game of games) {
    const own = table => table.filter(row => row.record === game.record), sum = (rows, field) => rows.reduce((n, row) => n + Number(row[field]), 0);
    // The totals of a game and the sums of its parts must agree.
    for (const [total, part] of [["active_ms", "duration_ms"], ["locks", "locks"], ["layers", "layers"]])
      assert.equal(sum(own(windows), part), Number(game[total]), total);
    const counts = {};
    for (const {action, attempts, rejected} of own(actions)) {
      const count = counts[action] ??= [0, 0];
      count[0] += Number(attempts);
      count[1] += Number(rejected);
    }
    of(game).games.push({dimension: +game.dimension, initial_level: +game.initial_level, max_level: +game.max_level,
      level_changes: own(changes).length, locks: +game.locks, layers: +game.layers, clears: JSON.parse(game.clears),
      score: +game.score, actions: counts, active_ms: +game.active_ms});
  }
  for (const row of short) of(row).short.push({count: +row.count, active_ms: +row.active_ms});
  return players;
}

// Every code must hold the results of its own pupil. Time has two limits, measured
// around the play. A frame may fall on either side of them.
function verify(found, expected) {
  const slack = 50, within = (ms, [low, high]) => assert.ok(ms >= low - slack && ms <= high + slack, `${ms} ms is not within ${low} to ${high}`);
  const sorted = games => games.map(({active_ms, ...game}) => ({game, active_ms})).sort((a, b) => a.game.score - b.game.score);
  assert.deepEqual(Object.keys(found).sort(), Object.keys(expected).sort());
  for (const [code, pupil] of Object.entries(expected)) {
    const games = sorted(found[code].games), wanted = sorted(pupil.games);
    assert.deepEqual(games.map(g => g.game), wanted.map(g => g.game));
    games.forEach((g, i) => within(g.active_ms, wanted[i].active_ms));
    assert.deepEqual(found[code].short.map(s => s.count), pupil.short.map(s => s.count));
    found[code].short.forEach((s, i) => within(s.active_ms, pupil.short[i].active_ms));
  }
}

async function sharedComputer(base, operator, database) {
  const work = mkdtempSync(join(tmpdir(), "tet4d-export-")), wire = await cable(base);
  try {
    const before = exported(database, work); // Results of earlier tests must stay as they were.
    const driver = v1Driver(base, operator), steps = scenarioSteps(driver);
    const code = await steps.room(await steps.teacher()), password = secret(), pupils = ["pupil-a", "pupil-b"];
    const output = await play(wire.base, {TET4D_E2E: "shared", TET4D_E2E_CODE: code, TET4D_E2E_PASSWORD: password}, undefined, wire.set);
    const played = [...output.matchAll(/PLAYED (.+)/g)].map(([, line]) => JSON.parse(line));
    assert.equal(played.length, 6);
    // The server says who each pupil is, and the key says which code that must be.
    const ids = [];
    for (const username of pupils) ids.push(ok(await driver.signIn({kind: "class", code, username, password})).account.player_id);
    const after = exported(database, work), key = Buffer.from(readFileSync(join(work, "key"), "utf8").trim(), "hex");
    const codes = ids.map(id => createHmac("sha256", key).update("player:" + id).digest("hex").slice(0, 24));
    const expected = Object.fromEntries(pupils.map((name, i) => {
      const own = played.filter(p => p.pupil === name).map(({pupil, ...game}) => game);
      // Games under ten pieces are kept as a daily count and time only.
      return [codes[i], {games: own.filter(g => g.locks >= 10), short: own.filter(g => g.locks < 10).map(g => ({count: 1, active_ms: g.active_ms}))}];
    }));
    for (const {games} of Object.values(expected))
      assert.ok(games.some(g => g.layers > 0 && g.max_level > g.initial_level), "each pupil must clear a layer and gain a level");
    assert.ok(played.some(g => Object.values(g.actions).some(([, rejected]) => rejected > 0)), "the game must refuse an action");
    const now = () => { const all = exported(database, work); for (const id of Object.keys(before)) { assert.deepEqual(all[id], before[id]); delete all[id]; } return all; };
    verify(now(), expected);
    // One wrong figure in one game must be noticed.
    for (const spoil of [g => { g.active_ms += 1000; }, g => { g.initial_level += 1; }, g => { g.max_level += 1; }, g => { g.level_changes += 1; },
      g => { g.layers += 1; }, g => { g.clears = {}; }, g => { g.score += 1; }, g => { g.actions.hard_drop[0] += 1; }, g => { g.actions.hard_drop[1] += 1; }]) {
      const wrong = structuredClone(after);
      for (const id of Object.keys(before)) delete wrong[id];
      spoil(wrong[codes[0]].games.find(g => g.layers > 0));
      assert.throws(() => verify(wrong, expected), {name: "AssertionError"}, String(spoil));
    }
    // It must also notice two complete histories that changed hands.
    const swap = async () => { for (const table of ["history", "short_totals"])
      await operator.row(`update tet4d.${table} set owner=case owner when $1::uuid then $2::uuid else $1::uuid end where owner in ($1::uuid,$2::uuid)`, ...ids); };
    await swap();
    const swapped = now();
    assert.deepEqual([swapped[codes[0]], swapped[codes[1]]], [after[codes[1]], after[codes[0]]]);
    assert.throws(() => verify(swapped, expected), {name: "AssertionError"});
    await swap();
    verify(now(), expected);
  } finally { wire.close(); rmSync(work, {recursive: true, force: true}); }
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
