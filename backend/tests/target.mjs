// Which Supabase a test run may touch. Nothing here uses the network, so the
// refusals are tested too. Local suites cannot reach a hosted project, and the
// hosted run reaches only the one project that its operator names.
import {secretPrefix} from "../../supabase/functions/tet4d/admission.js";

// The existing development project. It holds ordinary history and is never a target.
export const development = "lkuyquydxbrqndmvxvsc";

export function localTarget({TET4D_TEST_URL: url, TET4D_TEST_KEY: key, TET4D_TEST_SERVICE: service, TET4D_TEST_DB: database, TET4D_TEST_PREFIX: prefix}) {
  if (!/^http:\/\/127\.0\.0\.1:\d+$/.test(url)) throw Error("disposable local stack only");
  if (new URL(database).hostname !== "127.0.0.1" || new URL(database).search) throw Error("disposable local database only");
  // Without a prefix the checks would never reach the path that a hosted project uses.
  if (!secretPrefix.test(prefix)) throw Error("the local stack needs a path prefix too");
  return {url, key, service, database, prefix};
}

// The settings have other names, so that a local shell never starts a hosted run.
export function hostedTarget({TET4D_HOSTED_PROJECT: project, TET4D_HOSTED_URL: url, TET4D_HOSTED_KEY: key,
  TET4D_HOSTED_SERVICE: service, TET4D_HOSTED_DB: database, TET4D_PATH_PREFIX: prefix}) {
  if (!/^[a-z]{20}$/.test(project)) throw Error("name the hosted project by its reference");
  if (project === development) throw Error("the development project is never a test target");
  if (url !== `https://${project}.supabase.co`) throw Error("the address is not that of the named project");
  if (!secretPrefix.test(prefix)) throw Error("a hosted run needs the path prefix");
  if (!key || !service || key === service) throw Error("a hosted run needs both keys");
  const {protocol, hostname, username, searchParams} = new URL(database);
  const direct = hostname === `db.${project}.supabase.co` && username === "postgres";
  const pooled = hostname.endsWith(".pooler.supabase.com") && username === "postgres." + project;
  if (!/^postgres(ql)?:$/.test(protocol) || !(direct || pooled)) throw Error("the database is not that of the named project");
  // Parameters such as host= would override the address checked above.
  if ([...searchParams.keys()].some(name => !["sslmode", "sslrootcert"].includes(name)) || searchParams.get("sslmode") !== "verify-full")
    throw Error("the database connection must use sslmode=verify-full and no other option than sslrootcert");
  return {url, key, service, database, prefix};
}
