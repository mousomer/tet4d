// Creates the tet4d schema in one transaction. Usage, with TET4D_OWNER_DB set:
//   node tools/install.mjs [--provider FILE.sql --issuer ISSUER]
//   node tools/install.mjs --update
// --update gives an existing installation the current schema 6 document. It stops,
// changing nothing, if a stored record would no longer be accepted.
// With --print either one connects to nothing and prints one statement that does the same,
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

function currentDocument() {
  const document = JSON.parse(readFileSync(payloadSchema, "utf8"));
  checkKeywords(document);
  return document;
}

export async function install(client, {provider, issuer} = {}) {
  const document = currentDocument();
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

// Writes wait while the stored records are checked against both documents.
const replaceDocument = `do $$ declare
 old jsonb; expanded jsonb; path text[]; new jsonb := current_setting('tet4d.document')::jsonb;
begin
 lock table tet4d.history in share mode;
 select document into strict old from tet4d.payload_schemas where version=6 for update;
 if exists(select from tet4d.history where payload is not null
  and tet4d.matches(payload,old) and tet4d.matches(payload,new) is not true) then
  raise exception 'the new document would refuse a stored record'; end if;
 -- A client may still hold records we cannot inspect. Allow only additions
 -- to the two piece-set lists. Both alternatives retain their distinct kinds.
 expanded := old;
 for i in 0..1 loop
  path := array['oneOf',i::text,'properties','config','properties','set','enum'];
  if jsonb_typeof(old #> path) is distinct from 'array'
   or jsonb_typeof(new #> path) is distinct from 'array'
   or ((new #> path) @> (old #> path)) is not true then
   raise exception 'cannot remove piece sets used by queued games'; end if;
  expanded := jsonb_set(expanded,path,new #> path,false);
 end loop;
 if expanded is distinct from new then
  raise exception 'only piece-set list extensions are supported'; end if;
 update tet4d.payload_schemas set document=new where version=6;
end $$`;

export async function update(client, {document = currentDocument()} = {}) {
  checkKeywords(document);
  await client.query("begin");
  try {
    await client.query("select set_config('tet4d.document',$1,true)", [JSON.stringify(document)]);
    await client.query(replaceDocument);
    await client.query("commit");
  } catch (error) { await client.query("rollback"); throw error; }
}

export async function statement(options, work = install) {
  const parts = [], literal = v => pg.escapeLiteral(typeof v === "string" ? v : JSON.stringify(v));
  await work({async query(text, values) {
    parts.push(values ? text.replace(/\$(\d+)/g, (_, n) => literal(values[n - 1])) : text);
  }}, options);
  // One block succeeds or fails as a whole, so begin and commit are left out.
  const body = parts.slice(1, -1).map(part => `execute ${pg.escapeLiteral(part)};`).join("\n");
  if (body.includes("$tet4d_install$")) throw Error("the SQL contains the quote of its own block");
  return `do $tet4d_install$ begin\n${body}\nend $tet4d_install$;`;
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const {values} = parseArgs({options: {provider: {type: "string"}, issuer: {type: "string"},
    print: {type: "boolean"}, update: {type: "boolean"}}});
  if (values.update && (values.provider || values.issuer)) throw Error("--update takes no provider or issuer");
  const work = values.update ? update : install;
  // Exiting here by force would cut off what a slow reader has not taken yet.
  if (values.print) console.log(await statement(values, work));
  else {
    const client = new pg.Client({connectionString: process.env.TET4D_OWNER_DB});
    await client.connect();
    try { await work(client, values); console.log(values.update ? "Updated the schema 6 document" : "Installed tet4d schema version 1"); }
    finally { await client.end(); }
  }
}
