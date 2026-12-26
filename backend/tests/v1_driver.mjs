// Calls any v1 address by operationId and checks every reply against the contract.
import assert from "node:assert/strict";
import {randomUUID} from "node:crypto";
import contract from "../contract/v1.json" with {type: "json"};
import {conforms} from "../src/schema.js";

const all = contract.components.schemas;
export function v1Driver(base, operator) {
  const driver = {codes: true, operator};
  for (const [path, item] of Object.entries(contract.paths)) for (const [method, operation] of Object.entries(item)) {
    async function send(input, token, key = randomUUID()) {
      const headers = {"Content-Type": "application/json"};
      if (token) headers.Authorization = "Bearer " + token;
      if (operation["x-tet4d-retry"] === "idempotency-key") headers["Idempotency-Key"] = key;
      const query = method === "get" && input ? "?" + new URLSearchParams(input) : "";
      const response = await fetch(base + "/v1" + path + query, {method: method.toUpperCase(), headers, redirect: "error", // A redirect would carry the token elsewhere.
        signal: AbortSignal.timeout(20000), // A stopped service must fail, not hang.
        body: method === "get" ? undefined : JSON.stringify(input ?? {})});
      const data = await response.json();
      let declared = operation.responses[response.status];
      assert.ok(declared, `${operation.operationId} returned undeclared status ${response.status}`);
      if (declared.$ref) declared = contract.components.responses[declared.$ref.split("/").pop()];
      assert.ok(conforms(data, declared.content["application/json"].schema, all), `${operation.operationId} reply breaks the contract`);
      return {status: response.status, data};
    }
    // Operations without input take the token first.
    driver[operation.operationId] = operation.requestBody || operation.parameters ? send : token => send(undefined, token);
  }
  return driver;
}

export function sqlOperator(db, app) {
  const row = (text, ...values) => db.query(text, values).then(r => r.rows[0]);
  return {
    row,
    proof: async email => (await row("select proof from tet4d.proofs where recipient=$1", email))?.proof ?? null,
    approve: email => row("update tet4d.people set approved=true where origin='teacher' and email=$1", email),
    members: async code => Number((await row("select count(*) n from tet4d.members where code=$1", code)).n),
    endClass: (code, ago) => row("update tet4d.classes set ends=now()-$2::interval where code=$1", code, ago),
    maintain: () => app.maintain(),
    expireSessions: id => row("update tet4d.sessions set expires=now() where player=$1", id),
    playerExists: async id => (await row("select exists(select from tet4d.players where id=$1) e", id)).e,
    historyRows: async id => Number((await row("select count(*) n from tet4d.history where owner=$1", id)).n),
  };
}
