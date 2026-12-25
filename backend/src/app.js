// The Tet4D backend. It knows the contract, the order of steps between services
// and nothing about any provider. PostgreSQL decides every account transition.
//
// identity: issuer, create(handle, password) -> subject, authenticate(handle, password) -> grant,
//   verify(token) -> {issuer, subject, session}, renew(renewal) -> grant, revoke(token),
//   setPassword(handle, password), remove(handle). A grant is {identity, token, renewal, expires_in}.
// store: command(op, args, identity). mail: deliver({recipient, purpose, proof}) -> sent.
import contract from "../contract/v1.json" with {type: "json"};
import {conforms} from "./schema.js";
import {Refusal, statuses} from "./errors.js";

const all = contract.components.schemas;
const routes = new Map(Object.entries(contract.paths).flatMap(([path, item]) =>
  Object.entries(item).map(([method, operation]) => [method.toUpperCase() + " " + path, operation])));
const maxRequest = 1536 * 1024; // An upload of 512 KiB may grow when quoted.
const maxPasswordBytes = 72;    // Longer input is silently cut by common password hashes.
const bytes = text => new TextEncoder().encode(text);

export function createApp({identity, store, mail, log = entry => console.error(JSON.stringify(entry))}) {
  const {issuer} = identity;
  const command = (op, args = {}, who = null) => store.command(op, args, who);
  const outward = ({token, renewal, expires_in}) => ({token, renewal, expires_in});

  async function limit(operation, name) {
    const digest = await crypto.subtle.digest("SHA-256", bytes(operation + ":" + name.trim().toLowerCase()));
    await command("limit", {bucket: Array.from(new Uint8Array(digest), b => b.toString(16).padStart(2, "0")).join("")});
  }
  // Work that the schedule repeats if it fails here. Never report it as a failed request.
  async function later(step, work) {
    try { await work(); } catch (error) { log({step, fault: error.cause || error.name}); }
  }
  const discard = (step, handle) => later(step, async () => {
    await identity.remove(handle);
    await command("credential_removed", {issuer, handle});
  });
  const send = message => later("mail", async () => {
    if (await mail.deliver(message)) await command("delivered", message);
  });
  async function reset(kind, {password, ...args}) {
    const proof = {kind, ...args};
    const {handle, player} = await command("begin_reset", {...proof, issuer});
    try { await identity.setPassword(handle, password); }
    catch (error) {
      await later("reset", () => command("finish_reset", {...proof, player, changed: false}));
      throw error;
    }
    await command("finish_reset", {...proof, player, changed: true});
    return {changed: true};
  }
  const change = operation => ({body, who}) => command("change_history", {...body, operation}, who);

  const handlers = {
    async sendChallenge({body, who}) {
      if (body.kind === "personal" && !who) throw new Refusal("unauthenticated");
      await limit("challenge", body.email);
      const {deliver} = await command("challenge", body, who);
      if (deliver) await send(deliver);
      return {};
    },
    async register({body, headers}) {
      const {password, ...details} = body;
      const key = headers.get("idempotency-key");
      const handle = crypto.randomUUID();
      await limit("register", body.kind === "class" ? body.code + "/" + body.username : body.email);
      if ((await command("begin_registration", {...details, key, issuer, handle})).done) return {registered: true};
      const abandon = remove => later("registration", () => command("abandon_registration", {key, issuer, handle, remove}));
      let subject;
      try { subject = await identity.create(handle, password); }
      catch (error) { await abandon(false); throw error; } // It may still appear. The sweep looks again.
      try { await command("complete_registration", {key, issuer, handle, subject}); }
      catch (error) {
        // Without a definite answer the registration may have committed. Leave it to the sweep.
        if (error.code && error.code !== "unavailable") { await abandon(true); await discard("registration", handle); }
        throw error;
      }
      return {registered: true};
    },
    async signIn({body}) {
      const {password, ...login} = body;
      await limit("login", body.kind === "class" ? body.code + "/" + body.username : body.email);
      const {handle} = await command("lookup", {...login, issuer});
      const grant = await identity.authenticate(handle, password);
      try { return {account: await command("open_session", {kind: body.kind, handle}, grant.identity), session: outward(grant)}; }
      catch (error) { await later("revoke", () => identity.revoke(grant.token)); throw error; }
    },
    async renewSession({body}) {
      const grant = await identity.renew(body.renewal);
      try { return {account: await command("account", {}, grant.identity), session: outward(grant)}; }
      catch (error) { if (error.code !== "unavailable") await later("revoke", () => identity.revoke(grant.token)); throw error; }
    },
    async signOut({who, token}) {
      await command("sign_out", {}, who);
      await later("revoke", () => identity.revoke(token));
      return {};
    },
    async recoverByEmail({body}) { await limit("recover", body.email); return reset("mailbox", body); },
    async redeemTicket({body}) { await limit("redeem", body.proof); return reset("ticket", body); },
    getAccount: ({who}) => command("account", {}, who),
    setUploads: ({body, who}) => command("uploads", body, who),
    async convertAccount({body: {password, ...body}, who}) {
      const {handle} = await command("handle", {}, who);
      await limit("convert", who.subject);
      const check = await identity.authenticate(handle, password);
      await later("revoke", () => identity.revoke(check.token));
      if (check.identity.subject !== who.subject) throw new Refusal("denied");
      return command("convert", body, who);
    },
    async deleteAccount({who}) {
      const {handle} = await command("handle", {}, who);
      const result = await command("delete_account", {}, who);
      await discard("deletion", handle);
      return result;
    },
    createClass: ({body, who}) => command("create_class", body, who),
    closeClass: ({body, who}) => command("close_class", body, who),
    issueTicket: ({body, who}) => command("ticket", body, who),
    listHistory: ({query, who}) => command("list_history", query, who),
    listTotals: ({who}) => command("list_totals", {}, who),
    uploadRecord: change("upload"),
    deleteRecord: change("delete_record"),
    deleteProfile: change("delete_profile"),
    putTotals: change("totals"),
  };

  function parameters(operation, request, url) {
    const query = Object.fromEntries(url.searchParams);
    const known = (operation.parameters ?? []).filter(p => p.in === "query");
    for (const [name, value] of Object.entries(query)) {
      const rule = known.find(p => p.name === name);
      if (rule?.schema.type === "integer") query[name] = Number(value);
      if (!rule || !conforms(query[name], rule.schema, all)) throw new Refusal("invalid_request");
    }
    for (const rule of operation.parameters ?? []) if (rule.in === "header"
      && !conforms(request.headers.get(rule.name), rule.schema, all)) throw new Refusal("invalid_request");
    return query;
  }
  async function body(operation, request) {
    const schema = operation.requestBody?.content["application/json"].schema;
    if (!schema) return undefined;
    if (Number(request.headers.get("content-length")) > maxRequest) throw new Refusal("invalid_request");
    const text = await request.text();
    let value;
    try { value = text.length <= maxRequest && JSON.parse(text); } catch { throw new Refusal("invalid_request"); }
    if (!conforms(value, schema, all) || (value.password && bytes(value.password).length > maxPasswordBytes)) throw new Refusal("invalid_request");
    return value;
  }

  async function handle(request) {
    const url = new URL(request.url);
    // A host may serve the API below a prefix of its own.
    const [, path] = url.pathname.match(/\/v1(\/.*)$/) ?? [];
    const operation = routes.get(request.method + " " + path);
    try {
      if (!operation) throw new Refusal("not_found");
      const input = {headers: request.headers, query: parameters(operation, request, url), body: await body(operation, request)};
      const token = request.headers.get("authorization")?.match(/^Bearer (\S+)$/i)?.[1];
      const required = operation.security.length > 0 && !operation.security.some(rule => !Object.keys(rule).length);
      if (required && !token) throw new Refusal("unauthenticated");
      if (operation.security.length && token) Object.assign(input, {token, who: await identity.verify(token)});
      return reply(await handlers[operation.operationId](input));
    } catch (error) {
      const code = Object.hasOwn(statuses, error.code) ? error.code : "unavailable";
      // Never a body, token, code, address or provider message.
      if (code === "unavailable") log({operation: operation?.operationId, fault: error.cause || error.name});
      return reply({error: code}, statuses[code], code === "rate_limited" && {"Retry-After": "60"});
    }
  }

  // Call from any scheduler. Overlapping and repeated runs are harmless.
  async function maintain() {
    const {removed, credentials, mail: waiting} = await command("maintain", {issuer});
    for (const login of credentials) await discard("sweep", login);
    for (const message of waiting) await send(message);
    return {removed, credentials: credentials.length, mail: waiting.length};
  }
  return {fetch: handle, maintain};
}

const reply = (data, status = 200, extra) =>
  Response.json(data, {status, headers: {"Cache-Control": "no-store", ...extra}});
