// Supabase host. Only this file reads the platform's environment.
import {createApp} from "../../../backend/src/app.js";
import {supabaseAuth} from "../../../backend/src/adapters/supabase_auth.js";
import {postgrestStore} from "../../../backend/src/adapters/postgrest_store.js";
import {heldMail} from "../../../backend/src/adapters/held_mail.js";

const url = Deno.env.get("SUPABASE_URL")!;
const key = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
const issuer = Deno.env.get("TET4D_IDENTITY_ISSUER")!;
// Synthetic pilot: refuse to exist anywhere but on a local stack that asks for it.
const enabled = Deno.env.get("TET4D_SYNTHETIC_SCHOOL") === "1" && Boolean(key && issuer)
  && /^http:\/\/(kong|127\.0\.0\.1|localhost)(:\d+)?$/.test(url);
const app = createApp({identity: supabaseAuth({url, key, issuer}), store: postgrestStore({url, key}), mail: heldMail});

Deno.serve(async request => {
  if (!enabled) return Response.json({error: "not_found"}, {status: 404});
  // The schedule calls this with the service key. It is not part of the contract.
  if (new URL(request.url).pathname.endsWith("/tet4d/maintenance")) {
    if (request.method !== "POST" || request.headers.get("authorization") !== "Bearer " + key)
      return Response.json({error: "not_found"}, {status: 404});
    try { return Response.json(await app.maintain()); } catch { return Response.json({error: "unavailable"}, {status: 503}); }
  }
  return app.fetch(request);
});
