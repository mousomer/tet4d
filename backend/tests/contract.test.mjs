// The contract is executable, so keep it inside the subset the backend interprets.
import {test} from "node:test";
import assert from "node:assert/strict";
import {readFileSync} from "node:fs";

const contract = JSON.parse(readFileSync(new URL("../contract/v1.json", import.meta.url)));
const operations = Object.entries(contract.paths).flatMap(([path, item]) =>
  Object.entries(item).map(([method, operation]) => ({path, method, ...operation})));
const keywords = new Set(["$ref", "type", "enum", "oneOf", "properties", "required", "additionalProperties",
  "items", "pattern", "minLength", "maxLength", "minimum", "maximum", "description"]);

function walk(schema) {
  for (const [key, value] of Object.entries(schema)) {
    assert.ok(keywords.has(key), "unsupported keyword " + key);
    if (key === "$ref") assert.ok(contract.components.schemas[value.split("/").pop()], value);
    if (key === "properties") Object.values(value).forEach(walk);
    if (key === "items") walk(value);
    if (key === "oneOf") value.forEach(walk);
  }
}

test("schemas stay inside the interpreted subset and refuse unknown fields", () => {
  Object.values(contract.components.schemas).forEach(walk);
  for (const {requestBody} of operations) if (requestBody) {
    const schema = requestBody.content["application/json"].schema;
    walk(schema);
    const target = schema.$ref ? contract.components.schemas[schema.$ref.split("/").pop()] : schema;
    for (const option of target.oneOf ?? [target]) assert.equal(option.additionalProperties, false);
  }
});

test("every operation declares access, retry behaviour and its errors", () => {
  assert.equal(new Set(operations.map(o => o.operationId)).size, operations.length);
  for (const operation of operations) {
    assert.ok(Array.isArray(operation.security), operation.operationId);
    assert.ok(["safe", "idempotency-key", "check-then-retry"].includes(operation["x-tet4d-retry"]));
    assert.ok(operation.responses["200"] && operation.responses["400"] && operation.responses["503"]);
    // The identity provider may refuse any call for its rate.
    assert.ok(operation.responses["429"], operation.operationId);
    if (operation.security.length) assert.ok(operation.responses["401"], operation.operationId);
    const keyed = operation.parameters?.some(p => p.name === "Idempotency-Key") ?? false;
    assert.equal(keyed, operation["x-tet4d-retry"] === "idempotency-key");
  }
});

test("no operation accepts an owner and none names a provider", () => {
  const text = JSON.stringify(contract).toLowerCase();
  for (const word of ["supabase", "postgrest", "jwt", "access_token", "refresh_token", "apikey"]) assert.ok(!text.includes(word), word);
  for (const {operationId, requestBody, parameters = []} of operations) {
    const sent = JSON.stringify([requestBody ?? {}, parameters]);
    assert.ok(!/"(player_id|owner|actor|subject|issuer)"/.test(sent), operationId);
  }
});
