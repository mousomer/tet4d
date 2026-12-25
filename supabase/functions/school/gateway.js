// Disposable local stack only. Never return admin responses, errors or mailbox proofs.
const fields = {
  challenge: "kind email", register: "kind code username password email proof",
  login: "kind code username email password", convert: "email proof password",
  recover: "proof email password", redeem: "proof password",
  create_class: "capacity ends", close_class: "code", ticket: "code username",
  sync: "enabled", status: "",
};
const reply = (data, status = 200) =>
  Response.json(data, {status, headers: {"Cache-Control":"no-store"}});
const refuse = () => { throw Error("unavailable"); };

export function gateway({url, key, enabled}, send = fetch) {
  async function call(path, body, method = "POST", token = key) {
    const response = await send(url + path, {
      method, redirect: "error", headers: {
        apikey: key, Authorization: "Bearer " + token, "Content-Type":"application/json",
      }, body: body && JSON.stringify(body),
    });
    if (!response.ok) refuse();
    return response.status === 204 ? {} : response.json();
  }
  const command = (op, args) => call("/rest/v1/rpc/school_command", {op,args});
  const admin = "/auth/v1/admin/users";
  const sid = token => {
    const part = token.split(".")[1].replaceAll("-", "+").replaceAll("_", "/");
    return JSON.parse(atob(part)).session_id || refuse();
  };
  async function passwordSession(id, password) {
    const user = await call(admin + "/" + id, undefined, "GET");
    const result = await call("/auth/v1/token?grant_type=password", {email:user.email,password});
    if (result.user.id !== id) refuse();
    return result;
  }
  return async request => {
    if (!enabled || !key || !/^http:\/\/(kong|127\.0\.0\.1|localhost)(:\d+)?$/.test(url)) return reply({},404);
    try {
      if (request.method !== "POST") refuse();
      const {op,password,...args} = await request.json();
      if (!Object.hasOwn(fields,op) || Object.entries(args).some(([k,v]) =>
        !fields[op].split(" ").includes(k) || !["string","boolean"].includes(typeof v)
        || String(v).length > 254)) refuse();
      if (fields[op].includes("password") &&
        (typeof password !== "string" || password.length < 8 || new TextEncoder().encode(password).length > 72)) refuse();
      const {kind, email, code, username} = args;
      if (["login","register","challenge","recover","redeem"].includes(op)) {
        const name = ["login","register"].includes(op) && kind === "class" ? [code,username].join("/") : (email || "reset");
        const digest = await crypto.subtle.digest("SHA-256",new TextEncoder().encode(op+":"+name.trim().toLowerCase()));
        if (!await call("/rest/v1/rpc/school_limit",{bucket_id:Array.from(new Uint8Array(digest)).join("-")})) refuse();
      }
      if (op === "register") {
        if (!["class","school","teacher"].includes(kind)) refuse();
        const alias = crypto.randomUUID()+"@accounts.invalid";
        await command("preflight",{...args,alias});
        await call(admin,{email:alias,password,email_confirm:true});
        return reply({registered:true});
      }
      if (op === "login") {
        if (!["class","email"].includes(kind)) refuse();
        const {id} = await command("lookup",args);
        if (!id) refuse();
        const session = await passwordSession(id,password);
        const account = await command("session",{kind,actor:id,sid:sid(session.access_token)});
        return reply({account,session});
      }
      if (["recover","redeem"].includes(op)) {
        const {id} = await command(op,args);
        await call(admin+"/"+id,{password},"PUT");
        await command("resume",{actor:id});
        return reply({changed:true});
      }
      if (op === "challenge" && kind !== "personal") return reply(await command(op,args));
      const token = request.headers.get("authorization")?.match(/^Bearer (.+)$/)?.[1];
      if (!token) refuse();
      const user = await call("/auth/v1/user",undefined,"GET",token);
      const identity = {actor:user.id,sid:sid(token)};
      await command("status",identity);
      if (op === "convert") {
        const check = await passwordSession(user.id,password);
        await call("/auth/v1/logout?scope=local",undefined,"POST",check.access_token);
      }
      return reply(await command(op,{...args,...identity}));
    } catch {
      return reply({error:"unavailable"},403);
    }
  };
}
