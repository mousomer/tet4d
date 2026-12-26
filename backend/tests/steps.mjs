// Prepares accounts, classes and records for the suites.
import assert from "node:assert/strict";
import {aggregate, mailbox, ok, secret, sha, uuid} from "./values.mjs";

export function scenarioSteps(driver) {
  const {operator} = driver;
  async function proof(kind, email, token) {
    ok(await driver.sendChallenge({kind, email}, token), "challenge");
    return operator.proof(email);
  }
  async function enrol(kind, email = mailbox()) {
    const password = secret();
    ok(await driver.register({kind, email, password, proof: await proof(kind, email)}), "register " + kind);
    return {kind: "email", email, password};
  }
  async function teacher() {
    const login = await enrol("teacher");
    await operator.approve(login.email);
    return {login, ...ok(await driver.signIn(login), "teacher sign-in")};
  }
  async function room(owner, capacity = 30) {
    return ok(await driver.createClass({capacity, ends: "2099-01-01"}, owner.session.token), "class").code;
  }
  async function join(code, username = "student") {
    const login = {kind: "class", code, username, password: secret()};
    ok(await driver.register(login), "join");
    return {login, ...ok(await driver.signIn(login), "class sign-in")};
  }
  async function store(session, profile = uuid(), record = uuid(), changes = {}) {
    const body = aggregate(profile, record, changes);
    const result = ok(await driver.uploadRecord({profile_id: profile, record_id: record, body}, session.token), "upload");
    assert.equal(result.receipt, sha(body));
    return {profile, record, body, receipt: result.receipt};
  }
  async function convert(player, email = mailbox("personal.test")) {
    const code = await proof("personal", email, player.session.token);
    ok(await driver.convertAccount({email, proof: code, password: player.login.password}, player.session.token), "convert");
    return {kind: "email", email, password: player.login.password};
  }
  return {proof, enrol, teacher, room, join, store, convert};
}
