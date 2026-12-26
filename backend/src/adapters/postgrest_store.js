// tet4d.command through PostgREST, for hosts without a direct database connection.
import {fromSqlState, Refusal} from "../errors.js";

export function postgrestStore({url, key, send = fetch}) {
  return {async command(op, args, identity) {
    let response, data;
    try {
      response = await send(url + "/rest/v1/rpc/tet4d_command", {method: "POST", redirect: "error",
        headers: {apikey: key, Authorization: "Bearer " + key, "Content-Type": "application/json"},
        body: JSON.stringify({op, args, identity})});
      data = await response.json();
    } catch { throw new Refusal("unavailable", "store unreachable"); }
    if (response.ok) return data;
    throw fromSqlState(String(data?.code));
  }};
}
