// Real local Auth and PostgREST to plain PostgreSQL with the test issuer, and back.
import {after} from "node:test";
import {connect} from "./supabase_stack.mjs";
import {localTarget} from "./target.mjs";
import {stack} from "./portable_stack.mjs";
import {sqlOperator, v1Driver} from "./v1_driver.mjs";
import {rehearsal} from "./rehearsal.mjs";

const {app, db, driver, identity, operator} = await connect(localTarget(process.env));
const other = await stack(process.env.TET4D_PG, "tet4d_from_supabase", {domain: null});
after(() => other.close());
const at = sqlOperator(other.db.owner, other.app);
rehearsal({db, driver, operator, app, identity},
  {db: other.db.owner, driver: v1Driver(other.base, at), operator: at, app: other.app, identity: other.identity});
