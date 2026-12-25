// Moves a populated installation to another database and issuer, tries both ways
// back, and compares what players see. A side is {db, driver, operator, app, identity}.
import {test} from "node:test";
import assert from "node:assert/strict";
import {mkdtempSync, readFileSync, readdirSync, rmSync, statSync} from "node:fs";
import {tmpdir} from "node:os";
import {join} from "node:path";
import {exportData, freeze, importData, provision, release, verify} from "../tools/transfer.mjs";
import {mailbox, ok, refused, secret, sha, uuid} from "./values.mjs";
import {scenarioSteps} from "./steps.mjs";

const totals = {day: "2026-01-02", revision: 3, games: 2, active_ms: 500};

async function borrow(side, work) {
  const client = await side.db.connect();
  try { return await work(client); } finally { client.release(); }
}
// Everything that a signed-in player can read about the account.
async function view({driver}, {account, session}) {
  return {account, records: ok(await driver.listHistory({}, session.token)), totals: ok(await driver.listTotals(session.token))};
}
async function recover({driver, operator}, login) {
  const password = secret();
  ok(await driver.sendChallenge({kind: "recover", email: login.email}));
  ok(await driver.recoverByEmail({email: login.email, proof: await operator.proof(login.email), password}));
  return {login: {...login, password}, ...ok(await driver.signIn({...login, password}))};
}
async function ticket({driver}, owner, login) {
  const password = secret();
  const {ticket: proof} = ok(await driver.issueTicket({code: login.code, username: login.username}, owner.session.token));
  ok(await driver.redeemTicket({proof, password}));
  return {login: {...login, password}, ...ok(await driver.signIn({...login, password}))};
}
const erased = async (side, id) => assert.equal(await side.operator.playerExists(id), false);

export function rehearsal(source, target) {
  const work = mkdtempSync(join(tmpdir(), "tet4d-transfer-"));
  const first = join(work, "first"), back = join(work, "back"), logins = join(work, "logins.jsonl");
  const here = scenarioSteps(source.driver), there = scenarioSteps(target.driver);
  const world = {}, secrets = [];

  async function populate() {
    const owner = await here.teacher(), code = await here.room(owner);
    const pupil = await here.join(code, "pupil"), quiet = await here.join(code, "quiet"), leaver = await here.join(code, "leaver");
    const mover = await here.join(code, "mover");
    const lateRoom = await here.room(owner), late = await here.join(lateRoom, "late");
    const kept = await here.store(pupil.session), gone = await here.store(pupil.session, kept.profile);
    ok(await source.driver.deleteRecord({profile_id: gone.profile, record_id: gone.record}, pupil.session.token));
    const dropped = await here.store(pupil.session);
    ok(await source.driver.deleteProfile({profile_id: dropped.profile}, pupil.session.token));
    ok(await source.driver.putTotals({profile_id: kept.profile, ...totals}, pupil.session.token));
    ok(await source.driver.setUploads({enabled: false}, quiet.session.token));
    await here.store(leaver.session);
    await here.store(mover.session);
    const moved = await here.convert(mover);
    const personal = {login: moved, ...ok(await source.driver.signIn(moved))};
    await source.operator.endClass(lateRoom, "10 days");
    // Pending work and live codes must stay behind.
    ok(await source.driver.sendChallenge({kind: "recover", email: owner.login.email}));
    const {ticket: open} = ok(await source.driver.issueTicket({code, username: "leaver"}, owner.session.token));
    Object.assign(world, {owner, code, pupil, quiet, leaver, personal, late, kept, gone, dropped,
      before: {pupil: await view(source, {...pupil, account: ok(await source.driver.getAccount(pupil.session.token))}),
        personal: await view(source, personal), quiet: ok(await source.driver.getAccount(quiet.session.token))}});
    secrets.push(open, await source.operator.proof(owner.login.email));
    for (const one of [owner, pupil, quiet, leaver, personal, late]) secrets.push(one.login.password, one.session.token, one.session.renewal);
  }

  test("an export needs a frozen source and holds no secret", async () => {
    await populate();
    await borrow(source, async client => {
      await assert.rejects(exportData(client, join(work, "early")), /freeze the source/);
      await freeze(client, true);
      assert.equal((await source.driver.getAccount(world.pupil.session.token)).status, 503);
      const {profile, record, body} = world.kept;
      assert.equal((await source.driver.uploadRecord({profile_id: profile, record_id: record, body}, world.pupil.session.token)).status, 503);
      const manifest = await exportData(client, first, {identities: logins});
      assert.ok(manifest.tables.history.rows >= 5 && manifest.tables.members.rows >= 5);
      await verify(client, first, {identities: logins});
    });
    const files = [...readdirSync(first).map(name => join(first, name)), logins];
    const text = files.map(name => readFileSync(name, "utf8")).join("");
    for (const value of secrets) assert.ok(value && !text.includes(value), "a secret was exported");
    for (const name of files) assert.equal(statSync(name).mode & 0o077, 0, name);
    // The data alone does not say who a player is at the provider.
    const bound = await source.operator.row("select subject,handle from tet4d.identities where player<>handle::uuid and player=$1", world.pupil.account.player_id);
    const data = files.slice(0, -1).map(name => readFileSync(name, "utf8")).join("");
    assert.ok(bound && !data.includes(bound.handle) && !data.includes(bound.subject));
  });

  test("an import is verified before anybody may enter", async () => {
    await borrow(target, async client => {
      await importData(client, first);
      await verify(client, first);
      await assert.rejects(importData(client, first), /not empty/);
      await assert.rejects(release(client), /no login/);
    });
    assert.equal((await target.driver.signIn(world.pupil.login)).status, 503);
  });

  test("going back before any write costs nothing", async () => {
    await borrow(source, release);
    // Sessions, passwords and content of the source were never touched.
    const pupil = {...world.pupil, account: ok(await source.driver.getAccount(world.pupil.session.token))};
    assert.deepEqual(await view(source, pupil), world.before.pupil);
    ok(await source.driver.signIn(world.quiet.login));
    await borrow(source, async client => { await freeze(client, true); await verify(client, first, {identities: logins}); });
  });

  test("players keep identity, history and state under another issuer", async () => {
    await borrow(target, async client => {
      const made = await provision(client, target.identity);
      assert.ok(made >= 6);
      assert.equal(await provision(client, target.identity), 0);
      await verify(client, first);
      await release(client);
    });
    const {pupil, quiet, personal, late, before} = world;
    // Nothing that opened the source opens the target.
    refused(await target.driver.signIn(pupil.login), "denied");
    refused(await target.driver.signIn(personal.login), "denied");
    refused(await target.driver.getAccount(pupil.session.token), "unauthenticated");
    refused(await target.driver.redeemTicket({proof: secrets[0], password: secret()}), "denied");

    const owner = world.newOwner = await recover(target, world.owner.login);
    assert.equal(owner.account.player_id, world.owner.account.player_id);
    assert.equal(owner.account.state, "teacher");
    const again = world.newPupil = await ticket(target, owner, pupil.login);
    assert.deepEqual(await view(target, again), before.pupil);
    assert.deepEqual((await ticket(target, owner, quiet.login)).account, before.quiet);
    assert.equal(before.quiet.uploads, false);
    // A converted player recovers alone. The former teacher has no say.
    refused(await target.driver.issueTicket({code: world.code, username: "mover"}, owner.session.token), "denied");
    world.newPersonal = await recover(target, personal.login);
    assert.deepEqual(await view(target, world.newPersonal), before.personal);
    // Ninety days run from the end of the class, not from the move.
    assert.equal((await ticket(target, owner, late.login)).account.state, "grace");
  });

  test("queued work repeats safely and deletions stay deleted", async () => {
    const {kept, gone, dropped, newPupil: {session: {token}}} = world;
    const send = ({profile, record, body}) => target.driver.uploadRecord({profile_id: profile, record_id: record, body}, token);
    assert.equal(ok(await send(kept)).receipt, kept.receipt);
    refused(await send(gone), "conflict");
    refused(await send(dropped), "conflict");
    ok(await target.driver.putTotals({profile_id: kept.profile, ...totals}, token));
    refused(await target.driver.putTotals({profile_id: kept.profile, ...totals, revision: 2}, token), "conflict");
    refused(await target.driver.putTotals({profile_id: dropped.profile, ...totals}, token), "conflict");
    const {records} = ok(await target.driver.listHistory({}, world.newPersonal.session.token));
    assert.ok(records.length && !records.some(r => r.record_id === kept.record));
  });

  test("going back after writes keeps them and revives no one", async () => {
    const {newOwner, newPupil, leaver, code, kept} = world;
    const added = await there.store(newPupil.session, kept.profile);
    ok(await target.driver.deleteRecord({profile_id: kept.profile, record_id: kept.record}, newPupil.session.token));
    const newcomer = await there.join(code, "newcomer");
    await there.store(newcomer.session);
    const leaving = await ticket(target, newOwner, leaver.login);
    ok(await target.driver.deleteAccount({confirmation: "DELETE"}, leaving.session.token));
    const turned = await there.convert(newPupil, mailbox("personal.test"));
    const now = await view(target, {...ok(await target.driver.signIn(turned))});

    await borrow(target, async client => { await freeze(client, true); await exportData(client, back); });
    await borrow(source, async client => {
      await assert.rejects(importData(client, back), /not empty/);
      await importData(client, back, {replace: true});
      await verify(client, back);
      assert.equal(await provision(client, source.identity), 1);
      await release(client);
    });
    await source.app.maintain();
    await erased(source, leaver.account.player_id);
    refused(await source.driver.signIn(leaver.login), "denied");
    assert.equal(Number((await source.operator.row("select count(*) n from tet4d.credential_work where due<=now()")).n), 0);

    // Known players use the credential they had here, with their newest data.
    const signed = ok(await source.driver.signIn({...turned, password: world.pupil.login.password}));
    assert.equal(signed.account.player_id, world.pupil.account.player_id);
    assert.deepEqual(await view(source, signed), now);
    assert.deepEqual(now.records.records.map(r => [r.record_id, r.receipt]), [[added.record, sha(added.body)]]);
    // Class sign-in lasts as long as the class, also for a converted player.
    assert.equal(ok(await source.driver.signIn(world.pupil.login)).account.recovery, "personal");
    refused(await source.driver.uploadRecord({profile_id: kept.profile, record_id: kept.record, body: kept.body}, signed.session.token), "conflict");
    const owner = ok(await source.driver.signIn(world.owner.login));
    refused(await source.driver.issueTicket({code, username: "pupil"}, owner.session.token), "denied");
    assert.deepEqual((await ticket(source, owner, newcomer.login)).account.player_id, newcomer.account.player_id);
    // The target stays closed, so there are never two live copies.
    assert.equal((await target.driver.signIn(turned)).status, 503);
  });

  test("the working files are removed", () => rmSync(work, {recursive: true}));
}
