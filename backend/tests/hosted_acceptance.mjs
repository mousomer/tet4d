// The direct-access checks against one approved, empty, synthetic hosted project.
// No other command runs this file. target.mjs decides what it may touch, before
// anything is sent. It signs in fewer than ten times, so it measures no limits.
import {accessChecks} from "./supabase_access.mjs";
import {connect} from "./supabase_stack.mjs";
import {hostedTarget} from "./target.mjs";

accessChecks(await connect(hostedTarget(process.env)));
