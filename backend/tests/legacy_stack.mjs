// The ordinary Supabase schema on plain PostgreSQL, with a stub in place of Auth.
import {readFileSync, readdirSync} from "node:fs";
import pg from "pg";

const server = process.env.TET4D_PG;
const read = path => readFileSync(new URL(path, import.meta.url), "utf8");
const migrations = new URL("../../supabase/migrations/", import.meta.url);

export async function legacy(name, pilot) {
  const url = new URL(server);
  const admin = new pg.Client({connectionString: url.href});
  await admin.connect();
  await admin.query(`drop database if exists ${name} with (force)`);
  await admin.query(`create database ${name}`);
  await admin.end();
  url.pathname = name;
  const db = new pg.Client({connectionString: url.href});
  await db.connect();
  await db.query(read("auth_stub.sql"));
  for (const file of readdirSync(migrations).filter(f => f.endsWith(".sql")).sort())
    await db.query(readFileSync(new URL(file, migrations), "utf8").replace(/create extension[^;]*;/, ""));
  if (pilot) await db.query(read("first_pilot.sql"));
  return db;
}
