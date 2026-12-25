// Behaviour every Tet4D backend must show. Black box: a driver performs the
// operations of contract/v1.json and an operator performs what a client cannot.
import {test} from "node:test";
import assert from "node:assert/strict";
import {aggregate, mailbox, ok, play, refused, secret, sha, uuid} from "./values.mjs";
import {scenarioSteps} from "./steps.mjs";

export * from "./values.mjs";

export function scenarios(driver) {
  const {operator} = driver;
  const steps = scenarioSteps(driver);
  const {proof, enrol, teacher, room, join, store, convert} = steps;
  const no = refused;

  test("registration enforces eligibility and mailbox proof", async () => {
    const email = mailbox();
    no(await driver.sendChallenge({kind: "school", email: mailbox("elsewhere.test")}), "denied");
    no(await driver.sendChallenge({kind: "school", email: "real@example.com"}), "denied");
    no(await driver.register({kind: "school", email, proof: uuid(), password: secret()}), "denied");
    no(await driver.register({kind: "personal", email, proof: uuid(), password: secret()}), "invalid_request");
    no(await driver.register({kind: "school", email, proof: uuid(), password: "short"}), "invalid_request");
    const code = await proof("school", email);
    ok(await driver.register({kind: "school", email, proof: code, password: secret()}));
    no(await driver.register({kind: "school", email, proof: code, password: secret()}), "denied");
    // Known and unknown mailboxes are indistinguishable.
    assert.deepEqual(await driver.sendChallenge({kind: "recover", email: mailbox()}), await driver.sendChallenge({kind: "recover", email}));
  });

  test("teachers need approval before any access", async () => {
    const login = await enrol("teacher");
    no(await driver.signIn(login), "denied");
    await operator.approve(login.email);
    const signed = ok(await driver.signIn(login));
    assert.equal(signed.account.state, "teacher");
    no(await driver.uploadRecord({profile_id: uuid(), record_id: uuid(), body: "{}"}, signed.session.token), "denied");
  });

  test("class usernames are unique without case and passwords are checked", async () => {
    const owner = await teacher();
    const code = await room(owner);
    const student = await join(code, "Student");
    assert.equal(student.account.state, "active");
    assert.equal(student.account.recovery, "teacher");
    assert.equal(student.account.uploads, true);
    no(await driver.register({...student.login, username: "STUDENT", password: secret()}), "denied");
    no(await driver.signIn({...student.login, password: secret()}), "denied");
    no(await driver.signIn({...student.login, username: "nobody"}), "denied");
    assert.equal(ok(await driver.signIn({...student.login, username: "sTuDeNt"})).account.player_id, student.account.player_id);
    no(await driver.createClass({capacity: 5, ends: "2099-01-01"}, student.session.token), "denied");
    no(await driver.createClass({capacity: 5, ends: "2001-01-01"}, owner.session.token), "invalid_request");
  });

  test("thirty learners fill thirty seats once under concurrency", async () => {
    const owner = await teacher();
    const code = await room(owner, 30);
    const replies = await Promise.all(Array.from({length: 34}, (_, i) =>
      driver.register({kind: "class", code, username: "pupil" + i, password: "Shared-password-1"})));
    assert.equal(replies.filter(r => r.status === 200).length, 30);
    assert.equal(await operator.members(code), 30);
    for (const reply of replies) if (reply.status !== 200) no(reply, "denied");
  });

  test("closing a class stops newcomers only", async () => {
    const owner = await teacher(), other = await teacher();
    const code = await room(owner);
    const student = await join(code);
    no(await driver.closeClass({code}, other.session.token), "denied");
    ok(await driver.closeClass({code}, owner.session.token));
    no(await driver.register({kind: "class", code, username: "late", password: secret()}), "denied");
    ok(await driver.signIn(student.login));
  });

  test("teacher tickets are single use, end sessions and belong to one class", async () => {
    const owner = await teacher(), other = await teacher();
    const code = await room(owner);
    const student = await join(code);
    no(await driver.issueTicket({code, username: "student"}, other.session.token), "denied");
    no(await driver.issueTicket({code, username: "student"}, student.session.token), "denied");
    const {ticket} = ok(await driver.issueTicket({code, username: "STUDENT"}, owner.session.token));
    const password = secret();
    ok(await driver.redeemTicket({proof: ticket, password}));
    no(await driver.redeemTicket({proof: ticket, password: secret()}), "denied");
    no(await driver.getAccount(student.session.token), "unauthenticated");
    no(await driver.signIn(student.login), "denied");
    assert.equal(ok(await driver.signIn({...student.login, password})).account.player_id, student.account.player_id);
  });

  test("mailbox recovery replaces the password and ends sessions", async () => {
    const login = await enrol("school");
    const before = ok(await driver.signIn(login));
    const password = secret();
    const code = await proof("recover", login.email);
    ok(await driver.recoverByEmail({email: login.email, proof: code, password}));
    no(await driver.recoverByEmail({email: login.email, proof: code, password}), "denied");
    no(await driver.getAccount(before.session.token), "unauthenticated");
    no(await driver.signIn(login), "denied");
    assert.equal(ok(await driver.signIn({...login, password})).account.player_id, before.account.player_id);
  });

  test("classroom conversion keeps the player and removes teacher control", async () => {
    const owner = await teacher();
    const code = await room(owner);
    const student = await join(code);
    const saved = await store(student.session);
    const {ticket} = ok(await driver.issueTicket({code, username: "student"}, owner.session.token));
    const email = mailbox("personal.test");
    const mailed = await proof("personal", email, student.session.token);
    no(await driver.convertAccount({email, proof: mailed, password: secret()}, student.session.token), "denied");
    no(await driver.convertAccount({email, proof: uuid(), password: student.login.password}, student.session.token), "denied");
    ok(await driver.convertAccount({email, proof: mailed, password: student.login.password}, student.session.token));
    no(await driver.getAccount(student.session.token), "unauthenticated");
    no(await driver.redeemTicket({proof: ticket, password: secret()}), "denied");
    no(await driver.issueTicket({code, username: "student"}, owner.session.token), "denied");
    const personal = {kind: "email", email, password: student.login.password};
    for (const login of [personal, student.login]) {
      const again = ok(await driver.signIn(login), "after conversion");
      assert.equal(again.account.player_id, student.account.player_id);
      assert.equal(again.account.recovery, "personal");
      assert.deepEqual(again.account.progress, {games: 1, level: play.max_level});
    }
    await operator.endClass(code, "1 day");
    no(await driver.signIn(student.login), "denied");
    const after = ok(await driver.signIn(personal));
    assert.equal(after.account.state, "active");
    const {records} = ok(await driver.listHistory({}, after.session.token));
    assert.deepEqual(records.map(r => [r.record_id, r.receipt]), [[saved.record, saved.receipt]]);
  });

  test("educational conversion retires the school mailbox", async () => {
    const login = await enrol("school");
    const student = {login, ...ok(await driver.signIn(login))};
    assert.equal(student.account.recovery, "school");
    await store(student.session);
    const personal = await convert(student);
    no(await driver.signIn(login), "denied");
    const after = ok(await driver.signIn(personal));
    assert.equal(after.account.player_id, student.account.player_id);
    assert.equal(after.account.progress.games, 1);
    ok(await driver.sendChallenge({kind: "recover", email: login.email}));
    assert.equal(await operator.proof(login.email), null);
  });

  test("an ended class allows conversion for ninety days, then erases", async () => {
    const owner = await teacher();
    const code = await room(owner);
    const converting = await join(code, "converting"), leaving = await join(code, "leaving");
    await store(converting.session);
    await store(leaving.session);
    await operator.endClass(code, "1 day");
    no(await driver.listHistory({}, converting.session.token), "denied");
    no(await driver.uploadRecord({profile_id: uuid(), record_id: uuid(), body: "{}"}, converting.session.token), "denied");
    const grace = {login: converting.login, ...ok(await driver.signIn(converting.login), "grace sign-in")};
    assert.equal(grace.account.state, "grace");
    assert.equal(grace.account.progress, null);
    const personal = await convert(grace);
    await operator.endClass(code, "91 days");
    no(await driver.signIn(leaving.login), "denied");
    await operator.maintain();
    assert.equal(await operator.historyRows(leaving.account.player_id), 0);
    assert.equal(await operator.playerExists(leaving.account.player_id), false);
    const kept = ok(await driver.signIn(personal));
    assert.equal(kept.account.player_id, converting.account.player_id);
    assert.equal(kept.account.progress.games, 1);
  });

  test("history receipts are exact, immutable and private to the player", async () => {
    const first = ok(await driver.signIn(await enrol("school"))), second = ok(await driver.signIn(await enrol("school")));
    const token = first.session.token;
    const saved = await store(first.session);
    const item = {profile_id: saved.profile, record_id: saved.record};
    assert.equal(ok(await driver.uploadRecord({...item, body: saved.body}, token)).receipt, saved.receipt);
    no(await driver.uploadRecord({...item, body: saved.body + " "}, token), "conflict");
    // Equal JSON with another spelling has its own receipt.
    const spaced = uuid(), text = JSON.stringify(JSON.parse(aggregate(saved.profile, spaced)), null, 1).replace('"dimension": 2', '"dimension": 2.0');
    assert.equal(ok(await driver.uploadRecord({profile_id: saved.profile, record_id: spaced, body: text}, token)).receipt, sha(text));
    for (const changes of [{score: 61}, {schema: 7}, {clears: {2: 1}}, {alias: "guest"}, {player_id: uuid()}, {windows: []}]) {
      const record = uuid();
      no(await driver.uploadRecord({profile_id: saved.profile, record_id: record, body: aggregate(saved.profile, record, changes)}, token), "invalid_request");
    }
    assert.equal(ok(await driver.listHistory({}, token)).records.length, 2);
    assert.deepEqual(ok(await driver.listHistory({}, second.session.token)).records, []);
    ok(await driver.deleteProfile({profile_id: saved.profile}, second.session.token));
    ok(await driver.deleteRecord({profile_id: saved.profile, record_id: saved.record}, second.session.token));
    assert.equal(ok(await driver.listHistory({}, token)).records.length, 2);
    no(await driver.deleteRecord({profile_id: uuid(), record_id: saved.record}, token), "conflict");
    ok(await driver.deleteRecord(item, token));
    ok(await driver.deleteRecord(item, token));
    no(await driver.uploadRecord({...item, body: saved.body}, token), "conflict");
    ok(await driver.deleteProfile({profile_id: saved.profile}, token));
    const late = uuid();
    no(await driver.uploadRecord({profile_id: saved.profile, record_id: late, body: aggregate(saved.profile, late)}, token), "conflict");
    assert.deepEqual(ok(await driver.listHistory({}, token)).records, []);
  });

  test("daily totals follow revisions", async () => {
    const {session: {token}} = ok(await driver.signIn(await enrol("school")));
    const other = ok(await driver.signIn(await enrol("school")));
    const day = {profile_id: uuid(), day: "2026-01-02", revision: 2, games: 2, active_ms: 500};
    assert.equal(ok(await driver.putTotals(day, token)).revision, 2);
    assert.equal(ok(await driver.putTotals(day, token)).revision, 2);
    no(await driver.putTotals({...day, games: 3}, token), "conflict");
    no(await driver.putTotals({...day, revision: 1}, token), "conflict");
    no(await driver.putTotals({...day, day: "2999-01-01"}, token), "invalid_request");
    ok(await driver.putTotals({...day, revision: 5, games: 4}, token));
    assert.deepEqual(ok(await driver.listTotals(token)).totals, [{...day, revision: 5, games: 4}]);
    assert.deepEqual(ok(await driver.listTotals(other.session.token)).totals, []);
    ok(await driver.deleteProfile({profile_id: day.profile_id}, token));
    assert.deepEqual(ok(await driver.listTotals(token)).totals, []);
    no(await driver.putTotals({...day, revision: 9}, token), "conflict");
  });

  test("the upload preference follows the account and never blocks deletion", async () => {
    const login = await enrol("school");
    const {session} = ok(await driver.signIn(login));
    const saved = await store(session);
    assert.equal(ok(await driver.setUploads({enabled: false}, session.token)).uploads, false);
    const second = ok(await driver.signIn(login));
    assert.equal(second.account.uploads, false);
    const record = uuid();
    no(await driver.uploadRecord({profile_id: saved.profile, record_id: record, body: aggregate(saved.profile, record)}, second.session.token), "denied");
    no(await driver.putTotals({profile_id: saved.profile, day: "2026-01-02", revision: 1, games: 1, active_ms: 1}, second.session.token), "denied");
    ok(await driver.deleteRecord({profile_id: saved.profile, record_id: saved.record}, second.session.token));
    assert.equal(ok(await driver.setUploads({enabled: true}, second.session.token)).uploads, true);
    await store(second.session, saved.profile);
  });

  test("sessions renew, end on sign-out and refuse foreign tokens", async () => {
    const signed = ok(await driver.signIn(await enrol("school")));
    const renewed = ok(await driver.renewSession({renewal: signed.session.renewal}));
    assert.equal(renewed.account.player_id, signed.account.player_id);
    ok(await driver.getAccount(renewed.session.token));
    ok(await driver.signOut(renewed.session.token));
    no(await driver.getAccount(renewed.session.token), "unauthenticated");
    no(await driver.renewSession({renewal: renewed.session.renewal}), "unauthenticated");
    no(await driver.getAccount("not.a.token"), "unauthenticated");
    no(await driver.getAccount(), "unauthenticated");
    no(await driver.listHistory({}), "unauthenticated");
  });

  test("sessions stop at the account limit", async () => {
    const signed = ok(await driver.signIn(await enrol("school")));
    await operator.expireSessions(signed.account.player_id);
    no(await driver.getAccount(signed.session.token), "unauthenticated");
    no(await driver.listHistory({}, signed.session.token), "unauthenticated");
  });

  test("account deletion erases the caller only", async () => {
    const login = await enrol("school"), other = ok(await driver.signIn(await enrol("school")));
    const signed = ok(await driver.signIn(login));
    const saved = await store(signed.session), kept = await store(other.session);
    no(await driver.deleteAccount({confirmation: "yes"}, signed.session.token), "invalid_request");
    ok(await driver.deleteAccount({confirmation: "DELETE"}, signed.session.token));
    assert.equal(await operator.playerExists(signed.account.player_id), false);
    assert.equal(await operator.historyRows(signed.account.player_id), 0);
    no(await driver.signIn(login), "denied");
    no(await driver.uploadRecord({profile_id: saved.profile, record_id: saved.record, body: saved.body}, signed.session.token), "unauthenticated");
    assert.equal(ok(await driver.listHistory({}, other.session.token)).records[0].receipt, kept.receipt);
  });

  test("repeated guesses are limited", async () => {
    const login = {kind: "email", email: mailbox(), password: secret()};
    const replies = [];
    for (let i = 0; i < 10; i++) replies.push(await driver.signIn(login));
    for (const reply of replies.slice(0, 8)) no(reply, "denied");
    for (const reply of replies.slice(8)) no(reply, "rate_limited");
  });

  return steps;
}
