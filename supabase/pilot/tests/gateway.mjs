// Run with Node 22+ and @electric-sql/pglite. Only Auth and HTTP are simulated.
import { readFileSync, readdirSync } from "node:fs";
import assert from "node:assert/strict";
import { gateway } from "../../functions/school/gateway.js";
const {PGlite} = await import(process.env.PGLITE_MODULE || "@electric-sql/pglite");
const db = new PGlite();
const sql = (text,...args) => db.query(text,args).then(r=>r.rows[0]);
const users = new Map(), tokens = new Map();
const uuid = () => crypto.randomUUID();
const password = uuid();
const url = "http://kong:8000";
const ok = Response.json.bind(Response);
const handler = gateway({url,key:"test",enabled:true},async (path,options)=>{
  const body = options.body && JSON.parse(options.body);
  const route = path.slice(url.length);
  const token = options.headers.Authorization.slice(7);
  if (route.endsWith("/school_command")) {
    assert.equal(token,"test");
    return ok((await sql("select public.school_command($1,$2) as data",body.op,body.args)).data);
  }
  if (route.endsWith("/school_limit"))
    return ok((await sql("select public.school_limit($1) as allowed",body.bucket_id)).allowed);
  if (route === "/auth/v1/admin/users") {
    const id=uuid();
    await sql("insert into auth.users values($1,$2)",id,body.email);
    users.set(id,{id,...body});
    return ok({id});
  }
  if (route.startsWith("/auth/v1/admin/users/")) {
    const user = users.get(route.split("/").pop());
    if (body) user.password=body.password;
    return ok({id:user.id,email:user.email});
  }
  if (route === "/auth/v1/token?grant_type=password") {
    const user=[...users.values()].find(u=>u.email===body.email && u.password===body.password);
    if (!user) return ok({}, {status:403});
    const session_id=uuid();
    const access_token="test."+btoa(JSON.stringify({session_id}))+".test";
    tokens.set(access_token,user.id);
    await sql("insert into auth.sessions values($1,$2)",session_id,user.id);
    return ok({user:{id:user.id},access_token,refresh_token:uuid()});
  }
  if (route === "/auth/v1/user" && tokens.has(token)) return ok({id:tokens.get(token)});
  if (route === "/auth/v1/logout?scope=local") {tokens.delete(token);return new Response(null,{status:204});}
  throw Error("unknown call");
});
async function post(op,args,token="",expected=200) {
  const request = new Request(url,{method:"POST",body:JSON.stringify({op,...args}),
    headers:token?{authorization:"Bearer "+token}:{}});
  const result=await handler(request);
  assert.equal(result.status,expected,op+" "+result.status);
  return result.json();
}
async function prove(kind,email,token) {
  await post("challenge",{kind,email},token);
  return (await sql("select proof from school.inbox where recipient=$1",email)).proof;
}
try {
  for(const name of ["auth.sql","fixture.sql","../school.sql","lifecycle.sql"])
    await db.exec(readFileSync(new URL(name,import.meta.url),"utf8"));
  await db.exec("insert into school.domains values('school.test')");
  await assert.rejects(sql("insert into auth.users values($1,$2)",uuid(),"bypass@private.test"));
  const email="staff@school.test";
  await post("register",{kind:"personal",email,password},"",403);
  await post("register",{kind:"teacher",email,password,proof:await prove("teacher",email)});
  await post("login",{kind:"email",email,password},"",403);
  await db.exec("update school.people set approved=true where origin='teacher'");
  const teacher=(await post("login",{kind:"email",email,password})).session.access_token;
  const {code}=await post("create_class",{capacity:"30",ends:"2099-01-01"},teacher);
  const student={kind:"class",code,username:"Student",password};
  await post("register",student);
  await post("register",{...student,username:"student"},"",403);
  const before=(await post("login",student)).session;
  const {ticket}=await post("ticket",{code,username:"student"},teacher);
  student.password=uuid();
  await post("redeem",{password:student.password,proof:ticket});
  await post("redeem",{password:student.password,proof:ticket},"",403);
  await post("status",{},before.access_token,403);
  const token=(await post("login",student)).session.access_token;
  const personal="graduate@private.test";
  const proof=await prove("personal",personal,token);
  await post("convert",{email:personal,proof,password:uuid()},token,403);
  await post("convert",{email:personal,proof,password:student.password},token);
  await post("ticket",{code,username:"student"},teacher,403);
  await post("status",{},token,403);
  const login=await post("login",{kind:"email",email:personal,password:student.password});
  assert.equal(login.session.user.id,before.user.id);
  await post("register",{...student,username:"leaver"});
  await Promise.all(Array.from({length:28},(_,i)=>post("register",{...student,username:"pupil"+i})));
  await post("register",{...student,username:"overflow"},"",403);
  const stale = uuid()+"@accounts.invalid";
  await sql("insert into school.pending values($1,$2,now()+interval '2 minutes')",stale,
    {kind:"class",code,username:"late"});
  await assert.rejects(sql("insert into auth.users values($1,$2)",uuid(),stale));
  assert.equal((await sql("select count(*)::int as n from auth.users")).n,31);
  await db.exec("update school.classes set ends=now()-interval '91 days'");
  assert.equal((await sql("select school.maintain() as n")).n,29);
  assert.equal((await sql("select count(*)::int as n from school.people")).n,2);
  console.log("PASS PostgreSQL lifecycle and gateway with simulated Auth");
} finally { await db.close(); }

// Check the existing history wrapper and restrictive policies against the
// actual migration chain. Totals never call the unavailable pg_jsonschema.
const history = new PGlite();
try {
  const base = new URL("../../migrations/",import.meta.url);
  await history.exec(readFileSync(new URL("auth.sql",import.meta.url),"utf8"));
  await history.exec("create schema extensions");
  for (const name of readdirSync(base).filter(x=>x.endsWith(".sql")).sort()) {
    const migration = readFileSync(new URL(name,base),"utf8");
    await history.exec(migration.replace("create extension if not exists pg_jsonschema with schema extensions;",""));
  }
  for (const name of ["../school.sql","totals.sql"])
    await history.exec(readFileSync(new URL(name,import.meta.url),"utf8"));
  console.log("PASS history migration chain, totals and revoked-session isolation");
} finally { await history.close(); }
