// Measures whether one class can sign in together on the approved hosted project.
// It uses up the project's sign-in allowance for about twenty minutes, so run it
// alone. It asserts nothing: it prints what happened, without names or secrets.
import {cohort, count, outcome} from "./cohort.mjs";
import {connect} from "./supabase_stack.mjs";
import {projectDatabase, projectKeys} from "./supabase_cli.mjs";
import {scenarioSteps} from "./steps.mjs";
import {hostedTarget} from "./target.mjs";
import {secret} from "./values.mjs";

const target = hostedTarget(process.env), at = ["--remote=" + target.project];
const {driver, record} = await connect({...target, ...await projectKeys(at), db: projectDatabase(at)});
const steps = scenarioSteps(driver), wait = ms => new Promise(done => setTimeout(done, ms));
const idle = 125000, retry = 2000, giveUp = 180000;
const say = (name, value) => console.log(JSON.stringify({test: name, ...value}));

const code = await steps.room(await steps.teacher(), 40);
await record();
async function register(from, to) {
  const start = Date.now(), logins = Array.from({length: to - from}, (_, i) => ({kind: "class", code, username: "pupil" + (from + i), password: secret()}));
  const first = await Promise.all(logins.map(login => outcome(driver.register(login))));
  say(`register ${to - from} at once`, {first: count(first.map(r => r.seen)), seconds: (Date.now() - start) / 1000});
  await record();
  return logins.filter((_, i) => first[i].in);
}
const pupils = [...await register(0, 30), ...await register(30, 35)];

// Everybody starts together and tries again every two seconds, as a class would.
async function together(name, planned, wrong = 0) {
  const logins = pupils.slice(0, planned);
  await wait(idle);
  const start = Date.now(), first = [], times = []; let calls = 0;
  await Promise.all(logins.map(async (login, i) => {
    let bad = i < wrong;
    for (let attempt = 0; Date.now() - start < giveUp; attempt++) {
      const reply = await outcome(driver.signIn(bad ? {...login, password: secret()} : login)); calls++;
      if (!attempt) first.push(reply.seen);
      if (reply.in) { times.push((Date.now() - start) / 1000); return; }
      if (bad && reply.seen === "denied") { bad = false; continue; }
      await wait(retry);
    }
  }));
  times.sort((a, b) => a - b);
  say(name, {...cohort(planned, logins.length, times.length), first: count(first),
    half_in_seconds: times[Math.floor(times.length / 2)], last_in_seconds: times.at(-1), calls});
}
await together("30 together", 30);
await together("35 together", 35);
await together("30 together, three wrong first", 30, 3);

// Sign-ins and renewals take turns, because both use the same allowance.
async function sustained(name, everyMs, minutes) {
  if (!pupils.length) return say(name, {complete: false});
  const seen = [], ready = [], running = [], calls = Math.round(minutes * 60000 / everyMs), start = Date.now();
  for (let i = 0; i < calls; i++) {
    const old = i % 2 ? ready.shift() : null, call = old ? driver.renewSession({renewal: old}) : driver.signIn(pupils[i % pupils.length]);
    running.push(outcome(call).then(reply => {
      seen.push((old ? "renewal " : "sign-in ") + reply.seen);
      if (reply.in && !old) ready.push(reply.data.session.renewal);
    }));
    await wait(start + (i + 1) * everyMs - Date.now());
  }
  await Promise.all(running);
  say(name, {calls, minutes, results: count(seen)});
}
await wait(idle);
await sustained("one every two seconds", 2000, 10);
await sustained("two a second", 500, 1);
