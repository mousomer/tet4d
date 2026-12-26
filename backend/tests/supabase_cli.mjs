// One project's database and keys through the signed-in Supabase CLI, so that a hosted
// run needs no database password and no key in anybody's shell. TET4D_SUPABASE_CLI
// names the CLI. Without a target the CLI uses the local stack.
import {execFile} from "node:child_process";
import {promisify} from "node:util";
import pg from "pg";

async function cli(...args) {
  const command = process.env.TET4D_SUPABASE_CLI;
  if (!command) throw Error("set TET4D_SUPABASE_CLI to the signed-in Supabase CLI");
  const {stdout} = await promisify(execFile)(command, [...args, "--output-format", "json"], {timeout: 60000, maxBuffer: 1e8})
    // The command line may hold values that belong in no log, so report only the CLI's own reason.
    .catch(error => {
      let reason; try { reason = JSON.parse(error.stdout).error.message; } catch { reason = error.code ?? error.signal; }
      throw Error(`supabase ${args[0]} ${args[1]} failed: ${reason}`);
    });
  // A statement without a result prints only its tag, such as INSERT 0 1.
  return /^[A-Z]+( \d+)*\s*$/.test(stdout) ? {} : JSON.parse(stdout);
}

// Takes the same calls as a pg client, one statement each.
export function projectDatabase(target = []) {
  return {async query(text, values = []) {
    const sql = text.replace(/\$(\d+)/g, (_, n) => values[n - 1] == null ? "null" : pg.escapeLiteral(String(values[n - 1])));
    const {rows} = await cli("db", "query", ...target, "--yes", sql);
    return {rows: rows ?? [], rowCount: rows?.length ?? 0};
  }};
}

export async function projectKeys(target) {
  const {keys} = await cli("projects", "api-keys", ...target, "--reveal");
  const one = (type, name) => keys.find(k => k.type === type && k.name === name)?.api_key;
  // Hosted functions receive the secret key as SUPABASE_SERVICE_ROLE_KEY, not the legacy one.
  const found = {key: one("publishable", "default"), service: one("secret", "default")};
  if (!found.key || !found.service) throw Error("the project lacks a publishable or secret key");
  return found;
}
