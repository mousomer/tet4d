// The owner's approval of one hosted project for tests. Without --digest it changes nothing
// and prints every account with the digest of that set. With the digest it records exactly
// those accounts as fixtures. Never approve a project that a real person has used.
import {parseArgs} from "node:util";
import {projectDatabase} from "./supabase_cli.mjs";
import {approve, census} from "./synthetic.mjs";
import {hostedProject} from "./target.mjs";

const {values} = parseArgs({options: {digest: {type: "string"}}});
const project = hostedProject(process.env), db = projectDatabase(["--remote=" + project]);
if (values.digest === undefined) {
  const {accounts, digest} = await census(db);
  for (const {kind, id} of accounts) console.log(kind, id);
  console.log(`${project} holds these ${accounts.length} entries. Nothing was approved.\nDigest: ${digest}`);
} else {
  await approve(db, project, values.digest);
  console.log(`${project} is approved for tests with the accounts of that digest.`);
}
