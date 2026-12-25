// Moves Tet4D data between databases and players between issuers. See
// docs/architecture/portable_backend.md for the order of steps. With TET4D_OWNER_DB set:
//   node tools/transfer.mjs freeze | release
//   node tools/transfer.mjs export|verify --dir DIR [--identities FILE]
//   node tools/transfer.mjs import --dir DIR [--identities FILE | --replace]
//   node tools/transfer.mjs provision --identity MODULE [--all]
// MODULE has a default export that returns an identity port. PostgreSQL writes
// and reads every row, so no number or timestamp passes through JavaScript.
import {createHash, randomBytes, randomUUID} from "node:crypto";
import {createReadStream} from "node:fs";
import {mkdir, open, readFile, writeFile} from "node:fs/promises";
import {join, resolve} from "node:path";
import {parseArgs} from "node:util";
import {pathToFileURL} from "node:url";
import pg from "pg";

const FORMAT = "tet4d-transfer";
const VERSION = 1;
const PAGE = 500;
// In load order, with their keys. Everything else in the schema is short-lived
// or secret: sessions, codes, tickets, counters, open registrations and cleanup.
export const tables = {
  domains: ["domain"], players: ["id"], people: ["id"], classes: ["code"], members: ["code", "username"],
  history: ["owner", "record_id"], short_totals: ["owner", "source_profile", "utc_day"],
};
const logins = ["issuer", "subject"];

const one = async (client, text, values) => (await client.query(text, values)).rows[0];

async function* rows(client, table, keys) {
  const order = keys.map(key => `t.${key}::text collate "C"`).join();
  // A password change in progress ends by itself and is not carried over.
  await client.query(`declare page no scroll cursor for select (to_jsonb(t)-'resetting')::text line from tet4d.${table} t order by ${order}`);
  for (;;) {
    const {rows: found} = await client.query(`fetch ${PAGE} from page`);
    if (!found.length) break;
    yield found.map(row => row.line + "\n").join("");
  }
  await client.query("close page");
}

async function summarise(client, table, keys, write = () => {}) {
  const hash = createHash("sha256");
  let count = 0;
  for await (const text of rows(client, table, keys)) {
    hash.update(text);
    count += text.split("\n").length - 1;
    await write(text);
  }
  return {rows: count, sha256: hash.digest("hex")};
}

async function describe(client) {
  const {rows: documents} = await client.query("select version, document::text as text from tet4d.payload_schemas order by version");
  return {schema: (await one(client, "select version from tet4d.installation")).version,
    payload_schemas: documents.map(d => ({version: d.version, sha256: createHash("sha256").update(d.text).digest("hex")}))};
}

async function transaction(client, mode, work) {
  await client.query("begin " + mode);
  try {
    await client.query("set local timezone='UTC'");
    const result = await work();
    await client.query("commit");
    return result;
  } catch (error) { await client.query("rollback"); throw error; }
}

async function create(path, work) {
  const file = await open(path, "wx", 0o600);
  try { return await work(text => file.write(text)); } finally { await file.close(); }
}

export const freeze = (client, stop) => client.query("select tet4d.freeze($1)", [stop]);

export async function release(client) {
  const {n} = await one(client, "select count(*)::int n from tet4d.people p where not exists(select from tet4d.identities i where i.player=p.id and i.revoked is null)");
  if (n) throw Error(`${n} accounts have no login here. Run provision first`);
  await freeze(client, false);
}

// The manifest is written last, so an interrupted export is never accepted.
export async function exportData(client, dir, {identities} = {}) {
  await mkdir(dir, {mode: 0o700});
  return transaction(client, "isolation level repeatable read read only", async () => {
    if (!(await one(client, "select frozen from tet4d.installation")).frozen) throw Error("freeze the source first");
    const manifest = {format: FORMAT, version: VERSION, created: new Date().toISOString(), ...await describe(client), tables: {}, identities: null};
    for (const [table, keys] of Object.entries(tables))
      manifest.tables[table] = await create(join(dir, table + ".jsonl"), write => summarise(client, table, keys, write));
    if (identities) manifest.identities = await create(identities, write => summarise(client, "identities", logins, write));
    // Their receipts were issued before the exact text was kept.
    manifest.records_without_text = (await one(client, "select count(*)::int n from tet4d.history where payload is not null and submitted is null")).n;
    await writeFile(join(dir, "manifest.json"), JSON.stringify(manifest, null, 2) + "\n", {flag: "wx", mode: 0o600});
    return manifest;
  });
}

async function readManifest(dir) {
  const manifest = JSON.parse(await readFile(join(dir, "manifest.json"), "utf8"));
  if (manifest.format !== FORMAT || manifest.version !== VERSION) throw Error("unknown transfer format");
  if (Object.keys(manifest.tables).sort().join() !== Object.keys(tables).sort().join()) throw Error("unexpected tables");
  return manifest;
}

async function* lines(path, expected) {
  const hash = createHash("sha256");
  let rest = "", batch = [], count = 0;
  for await (const chunk of createReadStream(path, "utf8")) {
    hash.update(chunk);
    const parts = (rest + chunk).split("\n");
    rest = parts.pop();
    for (const line of parts) {
      count += 1;
      if (batch.push(line) === PAGE) { yield batch; batch = []; }
    }
  }
  if (batch.length) yield batch;
  if (rest || count !== expected.rows || hash.digest("hex") !== expected.sha256) throw Error("damaged file " + path);
}

async function load(client, table, path, expected) {
  for await (const batch of lines(path, expected))
    await client.query(`insert into tet4d.${table} select (jsonb_populate_record(null::tet4d.${table},x::jsonb)).* from unnest($1::text[]) x`, [batch]);
}

async function compare(client, manifest) {
  const here = await describe(client);
  if (here.schema !== manifest.schema || JSON.stringify(here.payload_schemas) !== JSON.stringify(manifest.payload_schemas))
    throw Error("the two installations have different schema versions");
}

async function check(client, manifest, withLogins) {
  await compare(client, manifest);
  const wanted = {...manifest.tables, ...(withLogins && {identities: manifest.identities})};
  for (const [table, expected] of Object.entries(wanted)) {
    const found = await summarise(client, table, tables[table] ?? logins);
    if (found.rows !== expected.rows || found.sha256 !== expected.sha256) throw Error("content differs in " + table);
  }
  // Constraints cover owners and receipts. This repeats the rules of an upload.
  const {n} = await one(client, "select count(*)::int n from tet4d.history where submitted is not null and tet4d.valid_aggregate(payload,source_profile,record_id) is not true");
  if (n) throw Error(`${n} records break the upload rules`);
}

export async function verify(client, dir, {identities} = {}) {
  const manifest = await readManifest(dir);
  await transaction(client, "isolation level repeatable read read only", () => check(client, manifest, Boolean(identities)));
  return manifest;
}

// One transaction. The target stays frozen until release, whatever it was before.
// replace is the way back: it takes the content but keeps this installation's logins.
export async function importData(client, dir, {identities, replace = false} = {}) {
  const manifest = await readManifest(dir);
  if (identities && replace) throw Error("replace keeps the logins that are here");
  if (identities && !manifest.identities) throw Error("this export has no logins");
  await transaction(client, "", async () => {
    await freeze(client, true);
    await compare(client, manifest);
    if (replace) {
      await client.query("create temp table kept on commit drop as select * from tet4d.identities");
      for (const table of ["members", "classes", "proofs", "registrations", "players", "domains"]) await client.query("delete from tet4d." + table);
    } else if ((await one(client, "select exists(select from tet4d.players) or exists(select from tet4d.domains) used")).used) {
      throw Error("the target is not empty");
    }
    for (const [table, expected] of Object.entries(manifest.tables)) await load(client, table, join(dir, table + ".jsonl"), expected);
    if (identities) await load(client, "identities", identities, manifest.identities);
    if (replace) {
      await client.query("insert into tet4d.identities select k.* from kept k join tet4d.players p on p.id=k.player");
      // Whoever was erased meanwhile must not keep a credential here.
      await client.query(`insert into tet4d.credential_work select k.issuer,k.handle,now() from kept k
        where not exists(select from tet4d.players p where p.id=k.player) on conflict(issuer,handle) do update set due=excluded.due`);
    }
    await check(client, manifest, Boolean(identities));
  });
  return manifest;
}

// Gives every account a login at this issuer with a password nobody knows. The
// owner then recovers by mailbox or teacher ticket. It can be repeated after a failure.
export async function provision(client, identity, {all = false} = {}) {
  const {rows: waiting} = await client.query(`select p.id,i.handle from tet4d.people p
    left join tet4d.identities i on i.player=p.id and i.issuer=$1 and i.revoked is null where $2 or i.player is null order by p.id`, [identity.issuer, all]);
  for (const {id, handle: old} of waiting) {
    const handle = randomUUID();
    await client.query("insert into tet4d.credential_work values($1,$2,now()+interval '10 minutes')", [identity.issuer, handle]);
    const subject = await identity.create(handle, "Aa1-" + randomBytes(32).toString("base64url"));
    await client.query("select tet4d.rebind($1,$2,$3,$4)", [id, identity.issuer, handle, subject]);
    if (old) await client.query("insert into tet4d.credential_work values($1,$2,now()) on conflict(issuer,handle) do update set due=excluded.due", [identity.issuer, old]);
  }
  return waiting.length;
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const {values: {dir, identity, ...options}, positionals: [action]} = parseArgs({allowPositionals: true, options: {
    dir: {type: "string"}, identities: {type: "string"}, identity: {type: "string"}, replace: {type: "boolean"}, all: {type: "boolean"}}});
  const actions = {
    freeze: client => freeze(client, true),
    release,
    export: client => exportData(client, dir, options),
    verify: client => verify(client, dir, options),
    import: client => importData(client, dir, options),
    provision: async client => provision(client, await (await import(pathToFileURL(resolve(identity)))).default(), options),
  };
  if (!Object.hasOwn(actions, action)) throw Error("unknown action");
  const client = new pg.Client({connectionString: process.env.TET4D_OWNER_DB});
  await client.connect();
  try {
    const result = await actions[action](client);
    const rows = result?.tables && Object.entries(result.tables).map(([name, t]) => `${name} ${t.rows}`).join(", ");
    console.log(action + " done" + (rows ? ": " + rows : typeof result === "number" ? ": " + result : ""));
  } finally { await client.end(); }
}
