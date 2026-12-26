// What a measurement may count. Only a confirmed 2xx reply is "in": no answer and a reply
// that breaks the contract are different failures, and neither is a success.
import {AssertionError} from "node:assert/strict";

export async function outcome(call) {
  try {
    const {status, data} = await call;
    return status >= 200 && status < 300 ? {in: true, data, seen: "in"} : {in: false, seen: data?.error ?? "status " + status};
  } catch (error) {
    return {in: false, seen: error instanceof AssertionError || error instanceof SyntaxError ? "broke the contract" : "no answer"};
  }
}

export const count = list => list.reduce((all, x) => ({...all, [x]: (all[x] ?? 0) + 1}), {});

// A group that is smaller than planned measures something else, so it is never "all in".
export function cohort(planned, pupils, entered) {
  const complete = planned > 0 && pupils === planned;
  return {planned, pupils, complete, all_in: complete && entered === planned, in: entered};
}
