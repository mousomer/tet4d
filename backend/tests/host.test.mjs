// Host behaviour that needs no database: who is admitted, a client that leaves,
// and a provider that asks for patience.
import {test} from "node:test";
import assert from "node:assert/strict";
import {connect} from "node:net";
import {once} from "node:events";
import {admission} from "../../supabase/functions/tet4d/admission.js";
import {createApp} from "../src/app.js";
import {supabaseAuth} from "../src/adapters/supabase_auth.js";
import {serve} from "../src/node_host.js";
import {v1Driver} from "./v1_driver.mjs";
import contract from "../contract/v1.json" with {type: "json"};

const prefix = "p".repeat(32), hosted = "https://demo.example.org";
const demo = {synthetic: "1", url: hosted, hosted, prefix};
const inside = "/tet4d/" + prefix + "/v1/sessions";

test("a local stack answers without further settings", () => {
  for (const url of ["http://kong:8000", "http://127.0.0.1:54321", "http://localhost"]) {
    const admit = admission({synthetic: "1", url});
    assert.equal(admit("/tet4d/v1/sessions"), "/v1/sessions");
    assert.equal(admit("/tet4d/maintenance"), "/maintenance");
    assert.equal(admit("/other/v1/sessions"), null);
    assert.equal(admission({url})("/tet4d/v1/sessions"), null);
  }
});

test("a hosted project answers only as configured", () => {
  assert.equal(admission(demo)(inside), "/v1/sessions");
  assert.equal(admission(demo)("/tet4d/" + prefix + "/maintenance"), "/maintenance");
  for (const change of [{synthetic: undefined}, {synthetic: "0"}, {synthetic: "true"}, {hosted: undefined}, {hosted: hosted + "/"},
    {hosted: "https://other.example.org"}, {url: "https://demo.example.org.evil.test"}, {url: undefined, hosted: undefined},
    {url: "http://demo.example.org", hosted: "http://demo.example.org"}, {prefix: undefined}, {prefix: ""}, {prefix: "short"},
    {prefix: "p".repeat(31) + "/"}]) assert.equal(admission({...demo, ...change})(inside), null, JSON.stringify(change));
});

test("a wrong prefix opens nothing, maintenance included", () => {
  const admit = admission(demo);
  for (const path of ["/tet4d/v1/sessions", "/tet4d/maintenance", "/tet4d/" + "q".repeat(32) + "/v1/sessions",
    "/tet4d/" + prefix, "/tet4d/" + prefix + "x/v1/sessions", "/tet4d//" + prefix + "/v1/sessions", "/x" + inside]) assert.equal(admit(path), null, path);
  // A short prefix is a mistake on a local stack too, so it closes the service.
  assert.equal(admission({synthetic: "1", url: "http://kong:8000", prefix: "short"})("/tet4d/short/v1/sessions"), null);
});

async function hosting(app, work) {
  const server = await serve(app, 0);
  try { await work("http://127.0.0.1:" + server.address().port, server.address().port); }
  finally { server.closeAllConnections(); server.close(); }
}

test("a client that leaves during an upload does not stop the host", {timeout: 10000}, async () => {
  await hosting({fetch: async () => Response.json({alive: true})}, async (base, port) => {
    for (let i = 0; i < 3; i++) {
      const socket = connect(port, "127.0.0.1");
      await once(socket, "connect");
      socket.write("POST /v1/history/uploads HTTP/1.1\r\nHost: x\r\nContent-Length: 1000\r\n\r\npartial");
      await new Promise(done => setTimeout(done, 50));
      socket.destroy();
      await once(socket, "close");
    }
    await new Promise(done => setTimeout(done, 50));
    assert.deepEqual(await (await fetch(base)).json(), {alive: true});
  });
});

test("an unexpected fault answers 503 and the next request succeeds", {timeout: 10000}, async t => {
  const logged = t.mock.method(console, "error", () => {});
  let broken = true;
  await hosting({fetch: async () => { if (broken) throw Error("a private detail"); return Response.json({}); }}, async base => {
    const reply = await fetch(base);
    assert.equal(reply.status, 503);
    assert.deepEqual(await reply.json(), {error: "unavailable"});
    broken = false;
    assert.equal((await fetch(base)).status, 200);
  });
  assert.ok(!JSON.stringify(logged.mock.calls.map(c => c.arguments)).includes("private"));
});

test("a throttled provider is reported as rate_limited on every operation", {timeout: 10000}, async () => {
  const send = async () => new Response("{}", {status: 429});
  const app = createApp({identity: supabaseAuth({url: "http://x", key: "k", issuer: "i", send}), mail: {},
    store: {command: async () => ({handle: "h"})}, log: () => {}});
  const code = "ABCDEFGH", password = "Pw-12345678", id = "00000000-0000-4000-8000-000000000000";
  const inputs = {renewSession: {renewal: "r"}, setUploads: {enabled: true}, deleteAccount: {confirmation: "DELETE"},
    createClass: {capacity: 5, ends: "2099-01-01"}, closeClass: {code}, issueTicket: {code, username: "pupil"}, listHistory: {},
    signIn: {kind: "class", code, username: "pupil", password}, register: {kind: "class", code, username: "pupil", password},
    deleteRecord: {profile_id: id, record_id: id}};
  await hosting(app, async base => {
    const driver = v1Driver(base, {});
    const open = new Set(Object.values(contract.paths).flatMap(item => Object.values(item)).filter(o => !o.security.length).map(o => o.operationId));
    for (const name of ["signOut", "getAccount", "listTotals", ...Object.keys(inputs)]) {
      const reply = await (inputs[name] ? driver[name](inputs[name], open.has(name) ? undefined : "t") : driver[name]("t"));
      assert.deepEqual([name, reply.status, reply.data], [name, 429, {error: "rate_limited"}]);
    }
    const reply = await fetch(base + "/v1/account", {headers: {Authorization: "Bearer t"}});
    assert.equal(reply.headers.get("retry-after"), "60");
  });
});
