// What a test run may touch, and what counts as a refusal. No network.
import {test} from "node:test";
import assert from "node:assert/strict";
import {answer, answers} from "./supabase_access.mjs";
import {hostedTarget, localTarget} from "./target.mjs";

const project = "abcdefghijklmnopqrst", prefix = "p".repeat(48);
const database = (host, user = "postgres", options = "") => `postgresql://${user}:x@${host}:5432/postgres${options}`;
const hosted = {TET4D_HOSTED_PROJECT: project, TET4D_PATH_PREFIX: prefix};
const local = {TET4D_TEST_URL: "http://127.0.0.1:54321", TET4D_TEST_DB: database("127.0.0.1", "postgres", ""), TET4D_TEST_PREFIX: prefix};

test("a hosted run reaches only the project it names", () => {
  assert.deepEqual(hostedTarget(hosted), {project, url: `https://${project}.supabase.co`, prefix});
  for (const change of [{TET4D_HOSTED_PROJECT: undefined}, {TET4D_HOSTED_PROJECT: project + "x"}, {TET4D_HOSTED_PROJECT: "abcdefghij.evil.test"},
    {TET4D_HOSTED_PROJECT: project + "\n"}, {TET4D_HOSTED_PROJECT: "--yes"}, {TET4D_PATH_PREFIX: undefined}, {TET4D_PATH_PREFIX: "short"}])
    assert.throws(() => hostedTarget({...hosted, ...change}), Error, JSON.stringify(change));
});

test("a local suite never reaches a hosted project", () => {
  assert.ok(localTarget(local));
  assert.throws(() => localTarget({...local, ...hosted, TET4D_TEST_URL: `https://${project}.supabase.co`}));
  for (const change of [{TET4D_TEST_URL: undefined}, {TET4D_TEST_URL: "http://127.0.0.1:1@db.example.org"}, {TET4D_TEST_DB: database(`db.${project}.supabase.co`)},
    {TET4D_TEST_DB: local.TET4D_TEST_DB + "?host=db.example.org"}, {TET4D_TEST_PREFIX: undefined}])
    assert.throws(() => localTarget({...local, ...change}), Error, JSON.stringify(change));
  assert.throws(() => hostedTarget(local));
});

test("an outage never counts as a refusal", () => {
  const rename = answer.guard("login names never change");
  answers("guard", {status: 500, data: {code: "P0001", message: "login names never change"}}, rename);
  answers("rule", {status: 403, data: {code: "42501", message: "permission denied for table history"}}, answer.learner);
  // The first is what Auth said on 2026-12-26 with its mail service stopped.
  for (const [status, data] of [[500, {code: 500, error_code: "unexpected_failure", msg: "Error sending email change email"}],
    [500, {code: "P0001", message: "another rule"}], [503, {error: "unavailable"}], [502, "Bad gateway"], [429, {error: "rate_limited"}], [404, {error: "not_found"}], [200, {}]])
    assert.throws(() => answers("outage", {status, data}, rename), assert.AssertionError, JSON.stringify(data));
  for (const [status, data] of [[404, {code: "NOT_FOUND", message: "Requested function was not found"}], [404, ""], [401, {error: "not_found"}], [503, {error: "unavailable"}]])
    assert.throws(() => answers("gateway", {status, data}, answer.closed), assert.AssertionError, JSON.stringify(data));
});
