// Reads every player's statistics for analysis and changes nothing.
//   TET4D_OWNER_DB=<owner connection> node tools/statistics.mjs | python tools/history/export_server.py ...
//   node tools/statistics.mjs --print    the same as one statement for a provider's query command
// The output names players by their Tet4D id. tools/history/export_server.py replaces
// it with a code, so pipe the output and do not keep it. No name, email or class is read.
import {parseArgs} from "node:util";
import {pathToFileURL} from "node:url";
import pg from "pg";

// The last line counts the others, so that a cut output is never taken for a whole one.
export const statement = `with lines as (
 select owner,source_profile,record_id::text item,coalesce(submitted,payload::text) body from tet4d.history where payload is not null
 union all
 select owner,source_profile,utc_day::text,json_build_object('day',utc_day,'revision',revision,'count',game_count,'active_ms',active_ms)::text
  from tet4d.short_totals where utc_day>date '0001-01-01')
select line from (
 select 0 part,owner::text,source_profile::text,item,json_build_object('player',owner,'profile',source_profile,'body',body)::text line from lines
 union all select 1,'','','',json_build_object('end',count(*))::text from lines) x order by part,owner,source_profile,item`;

export async function statistics(client) {
  await client.query("begin isolation level repeatable read read only");
  try { return (await client.query(statement)).rows.map(row => row.line); }
  finally { await client.query("rollback"); }
}

if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const {values} = parseArgs({options: {print: {type: "boolean"}}});
  if (values.print) console.log(statement);
  else {
    const client = new pg.Client({connectionString: process.env.TET4D_OWNER_DB});
    await client.connect();
    try { console.log((await statistics(client)).join("\n")); } finally { await client.end(); }
  }
}
