// Synthetic values and the two shapes of answer.
import assert from "node:assert/strict";
import {createHash, randomUUID} from "node:crypto";
import {readFileSync} from "node:fs";

export const play = JSON.parse(readFileSync(new URL("../../supabase/tests/play.json", import.meta.url)));
export const uuid = () => randomUUID();
export const secret = () => "Pw-" + randomUUID();
const run = randomUUID().slice(0, 8);
let serial = 0;
export const mailbox = (domain = "school.test") => `u${run}${serial++}@${domain}`;
export const sha = text => createHash("sha256").update(text).digest("hex");
export function aggregate(profile, record, changes = {}) {
  return JSON.stringify({...play, player_id: profile, record_id: record, ...changes});
}

export function ok(result, what = "") {
  assert.equal(result.status, 200, `${what} expected success, got ${result.status} ${JSON.stringify(result.data)}`);
  return result.data;
}
export function refused(result, code) {
  assert.ok(result.status >= 400 && result.status < 500, `expected refusal ${code}, got ${result.status} ${JSON.stringify(result.data)}`);
  assert.equal(result.data?.error, code);
}
