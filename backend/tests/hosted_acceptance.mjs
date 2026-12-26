// The direct-access checks against one approved, synthetic hosted project. No other
// command runs this file. target.mjs decides what it may touch, before anything is
// sent. It signs in fewer than ten times, so it measures no limits.
import {after} from "node:test";
import {accessChecks, answer} from "./supabase_access.mjs";
import {connect} from "./supabase_stack.mjs";
import {projectDatabase, projectKeys} from "./supabase_cli.mjs";
import {hostedTarget} from "./target.mjs";

const target = hostedTarget(process.env), at = ["--remote=" + target.project];
const stack = await connect({...target, ...await projectKeys(at), db: projectDatabase(at)});
after(stack.record);
accessChecks({...stack, ownEmail: answer.address});
