// Supabase Auth as the identity port. Every Auth path, claim and error is here.
import {Refusal} from "../errors.js";

export function supabaseAuth({url, key, issuer, send = fetch}) {
  async function call(path, {method = "POST", body, token = key, refusals = {}} = {}) {
    let response;
    try {
      response = await send(url + "/auth/v1" + path, {method, redirect: "error", body: body && JSON.stringify(body),
        headers: {apikey: key, Authorization: "Bearer " + token, "Content-Type": "application/json"}});
    } catch { throw new Refusal("unavailable", "identity unreachable"); }
    const text = await response.text();
    if (response.ok) return text ? JSON.parse(text) : {};
    // Auth counts the backend as one caller, so any call may meet its limit.
    throw new Refusal(refusals[response.status] ?? (response.status === 429 ? "rate_limited" : "unavailable"), "identity status " + response.status);
  }
  const user = handle => "/admin/users/" + encodeURIComponent(handle);
  // Only for tokens that Auth has just issued or accepted. This reads, it does not verify.
  function identityOf(token, subject) {
    const claims = JSON.parse(atob(token.split(".")[1].replaceAll("-", "+").replaceAll("_", "/")));
    if (claims.iss !== issuer || claims.sub !== subject || !claims.session_id) throw new Refusal("unauthenticated");
    return {issuer, subject, session: claims.session_id};
  }
  const grant = data => ({identity: identityOf(data.access_token, data.user.id),
    token: data.access_token, renewal: data.refresh_token, expires_in: data.expires_in});
  const refused = code => ({400: code, 401: code, 403: code, 422: code});

  return {
    issuer,
    // The handle becomes the Auth id, so a lost reply can be cleaned up by handle.
    create: async (handle, password) => (await call("/admin/users", {
      body: {id: handle, email: handle + "@accounts.invalid", password, email_confirm: true}, refusals: {422: "invalid_request"}})).id,
    async authenticate(handle, password) {
      const {email} = await call(user(handle), {method: "GET", refusals: {404: "denied"}});
      return grant(await call("/token?grant_type=password", {body: {email, password}, refusals: refused("denied")}));
    },
    verify: async token => identityOf(token, (await call("/user", {method: "GET", token, refusals: refused("unauthenticated")})).id),
    renew: async renewal => grant(await call("/token?grant_type=refresh_token", {body: {refresh_token: renewal}, refusals: refused("unauthenticated")})),
    revoke: token => call("/logout?scope=local", {token}),
    setPassword: (handle, password) => call(user(handle), {method: "PUT", body: {password}, refusals: {422: "invalid_request"}}),
    remove: handle => call(user(handle), {method: "DELETE", refusals: {404: "not_found"}})
      .catch(error => { if (error.code !== "not_found") throw error; }),
  };
}
