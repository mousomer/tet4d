// Measures whether one class can sign in together on the approved hosted project.
// It uses up the project's sign-in allowance for about twenty minutes, so run it
// alone. It asserts nothing: it prints what happened, without names or secrets.
import {connect} from "./supabase_stack.mjs";
import {projectDatabase, projectKeys} from "./supabase_cli.mjs";
import {scenarioSteps} from "./steps.mjs";
import {hostedTarget} from "./target.mjs";
import {ok, secret} from "./values.mjs";

const target = hostedTarget(process.env), at = ["--remote=" + target.project];
const {driver} = await connect({...target, ...await projectKeys(at), db: projectDatabase(at)});
const steps = scenarioSteps(driver), wait = ms => new Promise(done => setTimeout(done, ms));
const idle = 125000, retry = 2000, giveUp = 180000;
const say = (name, value) => console.log(JSON.stringify({test: name, ...value}));
const count = list => list.reduce((all, x) => ({...all, [x]: (all[x] ?? 0) + 1}), {});
const outcome = async call => { try { const {status, data} = await call; return {status, data, seen: status < 300 ? "in" : data.error}; } catch { return {status: 0, seen: "no answer"}; } };

const code = await steps.room(await steps.teacher(), 40);
async function register(from, to) {
  const start = Date.now(), logins = Array.from({length: to - from}, (_, i) => ({kind: "class", code, username: "pupil" + (from + i), password: secret()}));
  const first = await Promise.all(logins.map(login => outcome(driver.register(login))));
  say(`register ${to - from} at once`, {first: count(first.map(r => r.seen)), seconds: (Date.now() - start) / 1000});
  return logins.filter((_, i) => first[i].status < 300);
}
const pupils = [...await register(0, 30), ...await register(30, 35)];

// Everybody starts together and tries again every two seconds, as a class would.
async function together(name, logins, wrong = 0) {
  await wait(idle);
  const start = Date.now(), first = [], times = []; let calls = 0;
  await Promise.all(logins.map(async (login, i) => {
    let bad = i < wrong;
    for (let attempt = 0; Date.now() - start < giveUp; attempt++) {
      const reply = await outcome(driver.signIn(bad ? {...login, password: secret()} : login)); calls++;
      if (!attempt) first.push(reply.seen);
      if (reply.seen === "in") { times.push((Date.now() - start) / 1000); return; }
      if (bad && reply.seen === "denied") { bad = false; continue; }
      await wait(retry);
    }
  }));
  times.sort((a, b) => a - b);
  say(name, {pupils: logins.length, first: count(first), all_in: times.length === logins.length, in: times.length,
    half_in_seconds: times[Math.floor(times.length / 2)], last_in_seconds: times.at(-1), calls});
}
await together("30 together", pupils.slice(0, 30));
await together("35 together", pupils);
await together("30 together, three wrong first", pupils.slice(0, 30), 3);

// Sign-ins and renewals take turns, because both use the same allowance.
async function sustained(name, everyMs, minutes) {
  const seen = [], ready = [], running = [], calls = Math.round(minutes * 60000 / everyMs), start = Date.now();
  for (let i = 0; i < calls; i++) {
    const old = i % 2 ? ready.shift() : null, call = old ? driver.renewSession({renewal: old}) : driver.signIn(pupils[i % pupils.length]);
    running.push(outcome(call).then(reply => {
      seen.push((old ? "renewal " : "sign-in ") + reply.seen);
      if (reply.seen === "in" && !old) ready.push(reply.data.session.renewal);
    }));
    await wait(start + (i + 1) * everyMs - Date.now());
  }
  await Promise.all(running);
  say(name, {calls, minutes, results: count(seen)});
}
await wait(idle);
await sustained("one every two seconds", 2000, 10);
await sustained("two a second", 500, 1);
process.exit();
