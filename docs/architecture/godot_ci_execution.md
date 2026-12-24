# Godot CI execution

Owner: CI execution under `docs/governance/VERIFICATION.md`.
Scope: scheduling and caching only; product authorities are unchanged.

## Parallel Godot acceptance

The canonical Godot gate runs focused Explorer scripts before the complete
registered replay suite. CI partitions the complete registration list across
four zero-based shards by index modulo shard count; every script belongs to
exactly one shard. Each shard retains registration checks, script-error and
leak rejection, pinned engine/API validation, topology parity and startup.
All matrix jobs are required; matrix fail-fast is disabled so evidence remains
available for every partition. Local runs default to the complete suite.

Native dependency caching uses godot-cpp’s existing SCONS_CACHE store, keyed
by runner, compiler, binding pin and build configuration. Cache misses rebuild;
the extension is always built and tested from current source. Cached files
never substitute for test results. Each shard emits its own evidence artifact.

## Hosted evidence reuse

A CI run whose selected lanes all pass records them against the Git tree it
tested. A later run on the identical tree within
`evidence_reuse.max_age_hours` (`config/project/codex_ci_lanes.json`) runs only
the baseline job. This covers merges of up-to-date pull requests and draft
transitions, which still rerun the handoff check.

`tools/governance/reuse_ci_evidence.py` accepts only a successful
run of this repository's own `ci.yml` (including GitHub's workflow-ref suffix),
from a same-repository PR or default-branch push. GitHub Git-object lookups must
confirm both the run head and recorded checkout have the identical tree.
The artifact must identify the run and its latest successful attempt, be fresh,
and cover every selected lane; it is never reissued from reused evidence.
A rerun may record evidence only after the required gate has passed all selected
lanes. Reuse additionally checks the attempt-scoped GitHub jobs for the successful
gate and recording steps; a stale artifact from an earlier attempt is
rejected.
A manual rerun does not itself reuse evidence. A failed, cancelled, missing or
partial lane or malformed/unavailable provenance runs every selected lane again.
The gates report `VERIFICATION_FAILED` for a failed selected lane and
`EVIDENCE_UNAVAILABLE` for missing, skipped, cancelled or abandoned evidence;
both block acceptance, without diagnosing a missing runner as a product defect.
A stale PR merge whose head differs from its tested tree does not qualify.
Unhosted and human acceptance requirements stay pending.

A default-branch push that reuses the Godot lane still runs
`seed-native-cache`, because pull requests can restore native build caches saved
on the default branch but not each other's.
