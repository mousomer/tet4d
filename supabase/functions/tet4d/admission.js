// Whether this deployment may answer, and below which path. It uses no platform
// API, so Node can test it. The prefix only keeps strangers away from a synthetic
// demonstration. Provider request logs record it, so it is not access control.
const localUrl = /^http:\/\/(kong|127\.0\.0\.1|localhost)(:\d+)?$/;
const hostedUrl = /^https:\/\/[a-z0-9.-]+$/;
export const secretPrefix = /^[A-Za-z0-9_-]{32,}$/;

// Returns a function from a request path to the path inside the application, or null.
export function admission({synthetic, url, hosted, prefix}) {
  const known = localUrl.test(url) || (hostedUrl.test(hosted) && url === hosted && Boolean(prefix));
  const open = synthetic === "1" && known && (!prefix || secretPrefix.test(prefix));
  const root = "/tet4d" + (prefix ? "/" + prefix : "");
  return path => open && path.startsWith(root + "/") ? path.slice(root.length) : null;
}
