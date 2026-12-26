// A complete backend on plain PostgreSQL with the test issuer. The application
// signs in to the database as a member of tet4d_backend and never as the owner.
import pg from "pg";
import {createApp} from "../src/app.js";
import {postgresStore} from "../src/adapters/postgres_store.js";
import {serve} from "../src/node_host.js";
import {install} from "../tools/install.mjs";
import {testIdentity} from "./test_identity.mjs";

export async function database(server, name) {
  const at = (path, user) => { const url = new URL(server); url.pathname = path; if (user) url.username = user; return url.href; };
  const admin = new pg.Client({connectionString: server});
  await admin.connect();
  await admin.query(`drop database if exists ${name} with (force)`);
  await admin.query(`create database ${name}`);
  await admin.query("do $$ begin if not exists(select from pg_roles where rolname='tet4d_test_login') then create role tet4d_test_login login; end if; end $$");
  await admin.end();
  const owner = new pg.Pool({connectionString: at(name), max: 6, allowExitOnIdle: true});
  const client = await owner.connect();
  await install(client);
  await client.query("grant tet4d_backend to tet4d_test_login");
  client.release();
  const login = new pg.Pool({connectionString: at(name, "tet4d_test_login"), max: 10, allowExitOnIdle: true});
  return {owner, login, url: at(name), close: () => Promise.all([owner.end(), login.end()])};
}

export async function stack(server, name, {identity = testIdentity(), port = 0, domain = "school.test", log = () => {}} = {}) {
  const db = await database(server, name);
  if (domain) await db.owner.query("insert into tet4d.domains values($1)", [domain]);
  const outbox = [];
  const mail = {outbox, down: false, async deliver(message) { if (mail.down) throw Error("mail down"); outbox.push(message); return true; }};
  const app = createApp({identity, store: postgresStore(db.login), mail, log});
  const server_ = await serve(app, port);
  return {db, app, identity, mail, base: "http://127.0.0.1:" + server_.address().port,
    async close() { server_.closeAllConnections(); server_.close(); await db.close(); }};
}
