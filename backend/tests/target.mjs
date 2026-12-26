// Which Supabase a test run may touch. Nothing here uses the network, so the
// refusals are tested too. Local suites cannot reach a hosted project, and the
// hosted run reaches only the one project that its operator names.
import {secretPrefix} from "../../supabase/functions/tet4d/admission.js";

export function localTarget({TET4D_TEST_URL: url, TET4D_TEST_KEY: key, TET4D_TEST_SERVICE: service, TET4D_TEST_DB: database, TET4D_TEST_PREFIX: prefix}) {
  if (!/^http:\/\/127\.0\.0\.1:\d+$/.test(url)) throw Error("disposable local stack only");
  if (new URL(database).hostname !== "127.0.0.1" || new URL(database).search) throw Error("disposable local database only");
  // Without a prefix the checks would never reach the path that a hosted project uses.
  if (!secretPrefix.test(prefix)) throw Error("the local stack needs a path prefix too");
  return {url, key, service, database, prefix};
}

// The settings have other names, so that a local shell never starts a hosted run.
// The project's reference fixes everything else: hosted_acceptance.mjs reads its keys
// and reaches its database through the signed-in CLI, by this name only.
export function hostedTarget({TET4D_HOSTED_PROJECT: project, TET4D_PATH_PREFIX: prefix}) {
  if (!/^[a-z]{20}$/.test(project)) throw Error("name the hosted project by its reference");
  if (!secretPrefix.test(prefix)) throw Error("a hosted run needs the path prefix");
  return {project, url: `https://${project}.supabase.co`, prefix};
}
