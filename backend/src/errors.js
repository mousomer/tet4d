// The only failures an adapter or a rule may name. Everything else is unavailable.
export const statuses = {
  invalid_request: 400, unauthenticated: 401, denied: 403, not_found: 404,
  conflict: 409, limit_reached: 413, rate_limited: 429, unavailable: 503,
};
export class Refusal extends Error {
  constructor(code, cause = "") { super(code); this.code = code; this.cause = cause; }
}
const states = {TD400: "invalid_request", TD401: "unauthenticated", TD403: "denied",
  TD409: "conflict", TD413: "limit_reached", TD429: "rate_limited", TD503: "unavailable"};
// Class 22 is malformed data, for example an upload body that is not JSON.
export const fromSqlState = state => new Refusal(
  states[state] ?? (/^22/.test(state) ? "invalid_request" : "unavailable"), "sqlstate " + state);
