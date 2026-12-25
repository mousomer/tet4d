// Runs the shared behaviour against the first gateway, before any refactoring.
// Needs a disposable Supabase stack with supabase/pilot/school.sql applied.
import pg from "pg";
import {scenarios} from "./suite.mjs";

const {TET4D_TEST_URL: base, TET4D_TEST_KEY: key, TET4D_TEST_DB: database} = process.env;
if (!/^http:\/\/127\.0\.0\.1:/.test(base)) throw Error("disposable local stack only");
const db = new pg.Pool({connectionString: database, max: 4, allowExitOnIdle: true});
const row = (text, ...values) => db.query(text, values).then(r => r.rows[0]);
await db.query("insert into school.domains values('school.test') on conflict do nothing");

async function call(path, body, token, method = "POST") {
  const response = await fetch(base + path, {method, headers: {apikey: key, "Content-Type": "application/json",
    ...(token && {Authorization: "Bearer " + token})}, body: body && JSON.stringify(body)});
  const text = await response.text();
  return {status: response.status === 204 ? 200 : response.status, data: text ? JSON.parse(text) : {}};
}
const pick = (result, change) => result.status === 200 ? {status: 200, data: change(result.data)} : result;
const school = op => (args, token) => call("/functions/v1/school", {op, ...args}, token);
const session = s => ({token: s.access_token, renewal: s.refresh_token, expires_in: s.expires_in});
const account = (a, id) => ({player_id: id, state: a.state, recovery: a.recovery, uploads: a.sync, progress: a.progress});
const history = (operation, change, args = x => x) => async (input, token) => pick(
  await call("/rest/v1/rpc/history_sync", {operation, ...args(input)}, token), change);
const record = ({record_id, ...rest}) => ({item_id: record_id, ...rest});

scenarios({
  codes: false,
  sendChallenge: school("challenge"),
  register: school("register"),
  signIn: async args => pick(await school("login")(args), d => ({account: account(d.account, d.session.user.id), session: session(d.session)})),
  renewSession: async ({renewal}) => {
    const reply = await call("/auth/v1/token?grant_type=refresh_token", {refresh_token: renewal});
    if (reply.status !== 200) return reply;
    return pick(await school("status")({}, reply.data.access_token), a => ({account: account(a, reply.data.user.id), session: session(reply.data)}));
  },
  signOut: token => call("/auth/v1/logout?scope=local", {}, token),
  recoverByEmail: school("recover"),
  redeemTicket: school("redeem"),
  getAccount: token => school("status")({}, token),
  setUploads: async ({enabled}, token) => pick(await school("sync")({enabled}, token), a => account(a)),
  convertAccount: school("convert"),
  deleteAccount: (args, token) => call("/functions/v1/delete-own-account", args, token),
  createClass: ({capacity, ends}, token) => school("create_class")({capacity: String(capacity), ends}, token),
  closeClass: school("close_class"),
  issueTicket: school("ticket"),
  listHistory: async (_, token) => {
    const reply = await call("/rest/v1/history?order=record_id", undefined, token || key, "GET");
    return pick(reply, rows => ({records: rows.map(r => ({record_id: r.record_id, profile_id: r.source_profile, kind: r.kind, receipt: r.digest, payload: r.payload}))}));
  },
  uploadRecord: history("upload", receipt => ({receipt}), record),
  deleteRecord: history("delete_record", () => ({deleted: true}), record),
  deleteProfile: history("delete_profile", () => ({deleted: true})),
  putTotals: history("totals", revision => ({revision: Number(revision)}),
    t => ({profile_id: t.profile_id, day_utc: t.day, version_no: t.revision, games: t.games, duration_ms: t.active_ms})),
  listTotals: async token => pick(await call("/rest/v1/short_totals", undefined, token, "GET"), rows => ({totals: rows.map(r => (
    {profile_id: r.source_profile, day: r.utc_day, revision: r.revision, games: r.game_count, active_ms: r.active_ms}))})),
  operator: {
    proof: async email => (await row("select proof from school.inbox where recipient=$1", email))?.proof ?? null,
    approve: email => row("update school.people set approved=true where origin='teacher' and email=$1", email),
    members: async code => Number((await row("select count(*) n from school.members where code=$1", code)).n),
    endClass: (code, ago) => row("update school.classes set ends=now()-$2::interval where code=$1", code, ago),
    maintain: () => row("select school.maintain()"),
    expireSessions: id => row("update school.sessions set expires=now() where player=$1", id),
    playerExists: async id => (await row("select exists(select from school.people where id=$1) e", id)).e,
    historyRows: async id => Number((await row("select count(*) n from public.history where owner=$1", id)).n),
  },
});
