// The hosted runner's own parts: what it counts, whom it follows, which project its
// commands name, and what the install tool prints. No service outside this computer.
import {test} from "node:test";
import assert from "node:assert/strict";
import {spawn} from "node:child_process";
import {createServer} from "node:http";
import {once} from "node:events";
import {chmodSync, mkdtempSync, readFileSync, rmSync, writeFileSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {fileURLToPath} from "node:url";
import {statement} from "../tools/install.mjs";
import {cohort, count, outcome} from "./cohort.mjs";
import {projectDatabase, projectKeys} from "./supabase_cli.mjs";
import {v1Driver} from "./v1_driver.mjs";

async function serve(answer) {
  const server = createServer(answer).listen(0, "127.0.0.1");
  await once(server, "listening");
  return {base: "http://127.0.0.1:" + server.address().port, close: () => { server.closeAllConnections(); server.close(); }};
}

test("only a confirmed success counts as in", async () => {
  const lost = await serve((request, response) => response.destroy());
  const wrong = await serve((request, response) => response.writeHead(200, {"Content-Type": "application/json"}).end("{}"));
  const page = await serve((request, response) => response.writeHead(200).end("<html>"));
  const login = {kind: "class", code: "ROOM", username: "one", password: "x"};
  const seen = async ({base}) => outcome(v1Driver(base).register(login));
  try {
    assert.deepEqual(await seen(lost), {in: false, seen: "no answer"});
    assert.deepEqual(await seen(wrong), {in: false, seen: "broke the contract"});
    assert.deepEqual(await seen(page), {in: false, seen: "broke the contract"});
  } finally { for (const server of [lost, wrong, page]) server.close(); }
  for (const [status, data, expected] of [[200, {}, true], [204, null, true], [0, {}, false], [199, {}, false], [302, {}, false], [403, {error: "denied"}, false], [502, "Bad gateway", false]])
    assert.equal((await outcome(Promise.resolve({status, data}))).in, expected, String(status));
  assert.equal((await outcome(Promise.resolve({status: 403, data: {error: "denied"}}))).seen, "denied");
  assert.deepEqual(count(["in", "denied", "in"]), {in: 2, denied: 1});
});

test("a smaller or empty group is incomplete, never all in", () => {
  assert.deepEqual(cohort(30, 30, 30), {planned: 30, pupils: 30, complete: true, all_in: true, in: 30});
  for (const [planned, pupils, entered, complete] of [[30, 30, 29, true], [30, 29, 29, false], [1, 0, 0, false], [0, 0, 0, false]]) {
    const result = cohort(planned, pupils, entered);
    assert.equal(result.all_in, false);
    assert.equal(result.complete, complete);
  }
});

test("a call never follows a redirect", async () => {
  const visits = [];
  const elsewhere = await serve((request, response) => { visits.push(request.url); response.writeHead(200).end("{}"); });
  try {
    for (const status of [301, 302, 307, 308]) {
      const moved = await serve((request, response) => response.writeHead(status, {Location: elsewhere.base + request.url}).end());
      const driver = v1Driver(moved.base);
      try {
        await assert.rejects(driver.getAccount("token"), TypeError);
        await assert.rejects(driver.signIn({kind: "email", email: "a@school.test", password: "x"}), TypeError);
      } finally { moved.close(); }
    }
  } finally { elsewhere.close(); }
  assert.deepEqual(visits, []);
});

test("every command names the project for the keys and the database alike", async () => {
  const work = mkdtempSync(join(tmpdir(), "tet4d-cli-")), log = join(work, "calls"), command = join(work, "supabase");
  writeFileSync(command, `#!${process.execPath}
const args = process.argv.slice(2);
require("node:fs").appendFileSync(${JSON.stringify(log)}, JSON.stringify(args) + "\\n");
console.log(JSON.stringify(args[0] === "projects" ? {keys: [{type: "publishable", name: "default", api_key: "p"}, {type: "secret", name: "default", api_key: "s"}]} : {rows: [{n: 1}]}));
`);
  chmodSync(command, 0o700);
  const before = process.env.TET4D_SUPABASE_CLI, at = ["--remote=abcdefghijklmnopqrst"];
  process.env.TET4D_SUPABASE_CLI = command;
  try {
    assert.deepEqual(await projectKeys(at), {key: "p", service: "s"});
    assert.deepEqual((await projectDatabase(at).query("select $1 n", ["it's"])).rows, [{n: 1}]);
    const calls = readFileSync(log, "utf8").trim().split("\n").map(line => JSON.parse(line));
    assert.deepEqual(calls.map(args => args.slice(0, 2).join(" ")), ["projects api-keys", "db query"]);
    for (const args of calls) assert.deepEqual(args.filter(arg => arg.startsWith("--remote")), at);
    assert.ok(calls[1].includes("select 'it''s' n"));
  } finally {
    if (before === undefined) delete process.env.TET4D_SUPABASE_CLI; else process.env.TET4D_SUPABASE_CLI = before;
    rmSync(work, {recursive: true});
  }
});

test("the printed statement reaches a slow reader whole", async () => {
  const work = mkdtempSync(join(tmpdir(), "tet4d-print-")), large = join(work, "provider.sql"), issuer = "https://auth.test/auth/v1";
  writeFileSync(large, `/*${"x".repeat(256 * 1024)}*/ select 1;`);
  try {
    for (const provider of [fileURLToPath(new URL("../../supabase/pilot/adapter.sql", import.meta.url)), large]) {
      const child = spawn(process.execPath, [fileURLToPath(new URL("../tools/install.mjs", import.meta.url)), "--print", "--provider", provider, "--issuer", issuer], {stdio: ["ignore", "pipe", "inherit"]});
      const closed = once(child, "close");
      // Reading starts at once, because Node discards what an ended child left unread.
      const printed = [];
      for await (const chunk of child.stdout) if (printed.push(chunk) === 1) await new Promise(done => setTimeout(done, 1000));
      assert.equal((await closed)[0], 0);
      assert.ok(Buffer.concat(printed).equals(Buffer.from(await statement({provider, issuer}) + "\n")), provider);
    }
  } finally { rmSync(work, {recursive: true}); }
});
