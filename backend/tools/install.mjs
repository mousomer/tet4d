// Creates the tet4d schema in one transaction. Usage, with TET4D_OWNER_DB set:
//   node tools/install.mjs [--provider FILE.sql --issuer ISSUER]
// With --print it connects to nothing and prints one statement that does the same,
// for a database that is reached only through its provider's own query command.
import {readFileSync, readdirSync} from "node:fs";
import {parseArgs} from "node:util";
import {pathToFileURL} from "node:url";
import pg from "pg";

const here = new URL("../sql/", import.meta.url);
const payloadSchema = new URL("../../config/schema/game_history_v6.schema.json", import.meta.url);
const supported = new Set(["type", "enum", "anyOf", "oneOf", "properties", "patternProperties", "required",
  "additionalProperties", "items", "minItems", "maxItems", "minimum", "maximum", "pattern", "description", "$schema"]);

// tet4d.matches ignores what it does not know, so an unknown rule must stop here.
export function checkKeywords(schema) {
  for (const [key, value] of Object.entries(schema)) {
    if (!supported.has(key)) throw Error("payload schema uses unsupported keyword " + key);
    if (key === "properties" || key === "patternProperties") Object.values(value).forEach(checkKeywords);
    if (key === "anyOf" || key === "oneOf") value.forEach(checkKeywords);
    if (key === "items") [value].flat().forEach(checkKeywords);
    if (key === "additionalProperties" && value !== false) throw Error("only additionalProperties false is supported");
  }
}

export async function install(client, {provider, issuer} = {}) {
  const document = JSON.parse(readFileSync(payloadSchema, "utf8"));
  checkKeywords(document);
  await client.query("begin");
  try {
    for (const name of readdirSync(here).filter(n => n.endsWith(".sql")).sort())
      await client.query(readFileSync(new URL(name, here), "utf8"));
    await client.query("insert into tet4d.payload_schemas values(6,$1)", [document]);
    if (provider) {
      if (!issuer) throw Error("a provider needs its issuer");
      await client.query("select set_config('tet4d.issuer',$1,true)", [issuer]);
      await client.query(readFileSync(provider, "utf8"));
    }
    await client.query("commit");
  } catch (error) { await client.query("rollback"); throw error; }
}

export async function statement(options) {
  const parts = [], literal = v => pg.escapeLiteral(typeof v === "string" ? v : JSON.stringify(v));
  await install({async query(text, values) {
    parts.push(values ? text.replace(/\$(\d+)/g, (_, n) => literal(values[n - 1])) : text);
  }}, options);
  // One block succeeds or fails as a whole, so begin and commit are left out.
  const body = parts.slice(1, -1).map(part => `execute ${pg.escapeLiteral(part)};`).join("\n");
  if (body.includes("$tet4d_install$")) throw Error("the SQL contains the quote of its own block");
  return `do $tet4d_install$ begin\n${body}\nend $tet4d_install$;`;
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const {values} = parseArgs({options: {provider: {type: "string"}, issuer: {type: "string"}, print: {type: "boolean"}}});
  // Exiting here by force would cut off what a slow reader has not taken yet.
  if (values.print) console.log(await statement(values));
  else {
    const client = new pg.Client({connectionString: process.env.TET4D_OWNER_DB});
    await client.connect();
    try { await install(client, values); console.log("Installed tet4d schema version 1"); }
    finally { await client.end(); }
  }
}
