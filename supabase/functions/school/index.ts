import { gateway } from "./gateway.js";

Deno.serve(gateway({
  url: Deno.env.get("SUPABASE_URL"),
  key: Deno.env.get("SUPABASE_SERVICE_ROLE_KEY"),
  enabled: Deno.env.get("TET4D_SYNTHETIC_SCHOOL") === "1",
}));
