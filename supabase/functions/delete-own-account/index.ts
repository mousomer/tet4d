// Self-service deletion only. Never accept a target user ID from a client.
Deno.serve(async (request) => {
  const reply = (status: number) => Response.json({deleted: status === 200}, {status});
  if (request.method !== "POST") return reply(405);
  const authorization = request.headers.get("Authorization");
  if (!authorization?.startsWith("Bearer ")) return reply(401);
  try {
    const body = await request.json();
    if (body?.confirmation !== "DELETE" || Object.keys(body).length !== 1) return reply(400);
    const auth = Deno.env.get("SUPABASE_URL") + "/auth/v1";
    const user = await fetch(auth + "/user", {
      headers: {authorization, apikey: Deno.env.get("SUPABASE_ANON_KEY")!},
      redirect: "error",
    });
    if (!user.ok) return reply(user.status === 401 || user.status === 403 ? 401 : 503);
    const {id} = await user.json();
    if (typeof id !== "string" || !/^[0-9a-f-]{36}$/.test(id)) return reply(401);
    const admin = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const deleted = await fetch(auth + "/admin/users/" + id, {
      method: "DELETE", redirect: "error",
      headers: {apikey: admin, authorization: "Bearer " + admin},
    });
    await deleted.body?.cancel();
    return reply(deleted.ok ? 200 : 503);
  } catch {
    return reply(400);
  }
});
