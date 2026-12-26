// The identity port for backend/tools/transfer.mjs, from the operator's environment.
import {supabaseAuth} from "../../backend/src/adapters/supabase_auth.js";

export default () => supabaseAuth({url: process.env.SUPABASE_URL,
  key: process.env.SUPABASE_SERVICE_ROLE_KEY, issuer: process.env.TET4D_IDENTITY_ISSUER});
