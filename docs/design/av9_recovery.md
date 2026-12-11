# AV9 durable recovery

The AV9 repository, worktree and raw evidence previously under `/private/tmp`
were lost after reboot on 2026-12-11. The prior launch command is invalid.
The original `67f8ad47` Git object has not survived in this repository; recovery
reconstructs recorded edits onto the surviving design base `e893b1f5` rather
than claiming to restore the original commit identity.

## Failure and correction

Codex kept the only AV9 repository and its purported recovery copies/evidence
under temporary paths, then handed off a local-only commit as recoverable work.
Codex also supplied a launch command without checking that the checkout still
existed after reboot. These were storage/handoff failures, not a game defect.
Recovery uses the approved persistent worktree root, an independent persistent
repository, a verified full-history bundle and fresh evidence outside temporary
storage. A historical green report cannot replace the missing raw records.

## Recovery acceptance

- Reconstruct the recorded AV9 acceptance runners, fixtures and batch execution.
- Keep gameplay, physics, tuning, animation timings and source identities intact.
- Use `~/.codex/worktrees/av9-recovery/tet4d`, backed by the independent
  `~/.codex/recovery/av9/repository` repository.
- Save a separately verifiable Git bundle in persistent storage before handoff.
- Rebuild the native extension and rerun required acceptance; historical green
  reports and timings do not establish fresh acceptance after loss of raw data.
- Leave the main checkout, master, learning and Claude worktrees unchanged.

The recovery record is `~/.codex/recovery/av9`: extracted, indexed
session operations and a guarded replay log. Reconstruction executes only
selected repository-relative file edits; old shell commands, network actions,
process termination and temporary profile writes are not replayed. Production
change counts match the surviving original renderer/native diffstat, including
197 added native adapter lines and the renderer's 58 additions/42 removals.
Python formatting/import normalization is reapplied through the repository tool.

Claude's review identified an off-tree transform read and a possible zero-spacing
compatibility issue. Check these against the retained projection oracle, fix
confirmed defects with regression tests, then verify the recovered build.
Mesh consolidation, custom bounds and further throughput changes are separate
work; recovery does not silently adopt new rendering or transparency behavior.

## Evidence status

The reconstructed Python validator suite passes 38 cases. The native extension
build and 9,261 batch assertions plus focused release/lifecycle checks pass,
with no errors or leaks in the focused log. Fresh acceptance is defined by the receipt requirements below; started or
partial logs never establish success.
The old 22.7–24.5 ms p95 report is historical and its raw results are unavailable.
Owner sound/appearance and other devices remain separate acceptance.

## Launch the game build

```sh
/Applications/Godot.app/Contents/MacOS/Godot \
  --path "$HOME/.codex/worktrees/av9-recovery/tet4d/godot/Tet4D.Godot" \
  --scene res://scenes/game_bootstrap.tscn
```

The explicit bootstrap selects the game product. The project default scene is
the replay/Designer shell, so the launch command must select the game scene.
The source checkout, its backing Git repository and recovery bundles are all
under the persistent home directory. Test profiles and fresh raw evidence are
under `~/.codex/recovery/av9/evidence`; canonical verifier scratch copies are
throwaway and are never the only source or evidence copy.


## Fresh recovery evidence

All receipt paths below are relative to `~/.codex/recovery/av9/evidence`.
Fresh resource evidence validates 72 workloads and 216 repeated cleanup cycles.
Maximum-density 4D p95 is 24.411–25.707 ms across the six declared mode/layout
pairs; both confined layouts retain all 20,736 source identities. These are
synthetic, same-device Metal measurements, not input-latency, a universal 60-fps
claim or acceptance on other hardware. Physics/tuning/gameplay and completion
animation source files remain unchanged from `e893b1f5`.

The full rendered integration slice validates 48 contexts / 96 effects-off/on
runs with matching gameplay hashes and cleanup. The same complete headless
slice and remaining canonical regressions have their own receipts below.
The 38 Python validator cases and strict focused Godot run are recorded in
`validators.log` and `focused.log`; the latter covers 9,261 batch assertions,
the off-tree/zero-spacing regressions and existing release/lifecycle tests.

| Check | Receipt | Acceptance requirement |
| --- | --- | --- |
| Rendered resource corpus | `resources/summary.json`, provenance, `evidence_manifest.json` | 72 rows, stable identities/hashes and 216 cleanup cycles |
| Full Metal integration | `integration-rendered/summary.json`, `manifest.json` | 48 contexts, 96 effect runs, requested slice passed, full slice true |
| Full headless integration | `integration-headless/summary.json`, `manifest.json` | Same complete slice and independent validator success |
| Canonical Godot | `godot-shard0.log` through `godot-shard3.log` | All four successful completion markers; together 121 registered scripts and required topology/startup checks |
| Native suite | `native-suite.log` | All suite markers including four endgame fixture cases |
| Exact game command | `game-launch.log` | Successful process exit, no script/engine errors or shutdown leaks |
| Final repository gate | `recovery-final-full-gate.log` | `verify: OK`, exit zero, clean committed input tree |

Source/binary fingerprints and integrity manifests must match the restored
implementation. The raw results live in persistent home storage. The early
sanitation/handoff failures and intermediate gate logs remain separately named
for diagnosis; they are not accepted as passing receipts. Locally unavailable
clang-format and the missing clang-tidy compilation database remain explicit
advisory skips. The canonical editor snapshot-directory advisory is distinct
from exit-time leaks; integration/resource processes reject errors/leaks.

Keep both the worktree and its backing repository. A separately verified
full-history `~/.codex/recovery/av9/final-recovery.bundle` is the independent
source fallback; `FINAL_BACKUP.json` outside the checkout records its checksum,
commit and restore-check result. The bundle preserves source history, while the
native binary is rebuilt with the pinned submodule/toolchain. Human listening,
cell appearance, boundary approval and other-device acceptance remain open.
The initial recovery was local. The subsequent owner-authorized branch push
is recorded below; no PR, merge or Claude/master/learning changes are requested.


## Off-tree logger regression follow-up

The original off-tree liveness assertion was insufficient: Godot returned an
identity transform and logged an engine error while the field stayed active.
The regression now installs a Godot 4.7 Logger only around the synchronous
remove/advance/inspect/cleanup operation. It removes the logger before asserting
that no engine/script/shader errors were captured; other tests retain their
expected error handling and shard-wide error policy is unchanged.

Mutation proof under `~/.codex/recovery/av9/evidence/logger-regression` uses an
isolated project copy, identical new test and identical native binary. Removing
only the transform guard produces the engine error and exactly one test failure
(exit 1). The fixed renderer passes all 9,262 assertions (exit 0). `fixed.log`,
`mutant.log` and `mutation-proof.json` retain the evidence. The owning canonical
shard must pass with its existing expected-error tests, and outgoing repository
and publication checks apply to the exact pushed revision.


Publication receipt requirements: the final local gate is
`logger-regression/full-gate.log`; the owning canonical shard is
`logger-regression/godot-shard0.log`. Both must finish successfully on unchanged
inputs before publication. `logger-regression/publication.json` records the
pushed commit and live remote SHA; equality is required. Previous performance,
integration, native and other-shard evidence is reusable because this follow-up
changes only the test and documentation, not their runtime/verifier inputs.
