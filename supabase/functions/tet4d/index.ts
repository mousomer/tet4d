// Supabase host. Only this file reads the platform's environment.
import {createApp} from "../../../backend/src/app.js";
import {supabaseAuth} from "../../../backend/src/adapters/supabase_auth.js";
import {postgrestStore} from "../../../backend/src/adapters/postgrest_store.js";
import {heldMail} from "../../../backend/src/adapters/held_mail.js";
import {admission} from "./admission.js";

const url = Deno.env.get("SUPABASE_URL")!;
const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const issuer = Deno.env.get("TET4D_IDENTITY_ISSUER")!;
// Synthetic pilot: refuse to exist except on a local stack, or on the one hosted project it names.
const admit = admission({synthetic: Deno.env.get("TET4D_SYNTHETIC_SCHOOL"), url,
  hosted: Deno.env.get("TET4D_HOSTED_URL"), prefix: Deno.env.get("TET4D_PATH_PREFIX")});
const closed = () => Response.json({error: "not_found"}, {status: 404, headers: {"Cache-Control": "no-store"}});
const app = createApp({identity: supabaseAuth({url, key, issuer}), store: postgrestStore({url, key}), mail: heldMail});

Deno.serve(async request => {
  const path = key && issuer ? admit(new URL(request.url).pathname) : null;
  if (path === null) return closed();
  // The schedule calls this with the service key. It is not part of the contract.
  if (path === "/maintenance") {
    if (request.method !== "POST" || request.headers.get("authorization") !== "Bearer " + key) return closed();
    try { return Response.json(await app.maintain()); } catch { return Response.json({error: "unavailable"}, {status: 503}); }
  }
  return app.fetch(request);
});
