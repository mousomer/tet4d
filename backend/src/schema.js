// The JSON Schema subset of contract/v1.json. tests/contract.test.mjs refuses more.
export function conforms(value, schema, all) {
  if (schema.$ref) return conforms(value, all[schema.$ref.split("/").pop()], all);
  if (schema.oneOf && schema.oneOf.filter(option => conforms(value, option, all)).length !== 1) return false;
  if (schema.enum && !schema.enum.includes(value)) return false;
  const kind = value === null ? "null" : Array.isArray(value) ? "array" : typeof value;
  if (schema.type && schema.type !== kind && !(schema.type === "integer" && Number.isSafeInteger(value))) return false;
  if (kind === "string") {
    const size = [...value].length;
    return size >= (schema.minLength ?? 0) && size <= (schema.maxLength ?? Infinity)
      && (!schema.pattern || new RegExp(schema.pattern, "u").test(value));
  }
  if (kind === "number") return value >= (schema.minimum ?? -Infinity) && value <= (schema.maximum ?? Infinity);
  if (kind === "array") return !schema.items || value.every(item => conforms(item, schema.items, all));
  if (kind === "object") return (schema.required ?? []).every(key => Object.hasOwn(value, key))
    && Object.entries(value).every(([key, item]) => Object.hasOwn(schema.properties ?? {}, key)
      ? conforms(item, schema.properties[key], all) : schema.additionalProperties !== false);
  return true;
}
