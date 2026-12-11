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
- Use `/Users/omer/.codex/worktrees/av9-recovery/tet4d`, backed by the independent
  `/Users/omer/.codex/recovery/av9/repository` repository.
- Save a separately verifiable Git bundle in persistent storage before handoff.
- Rebuild the native extension and rerun required acceptance; historical green
  reports and timings do not establish fresh acceptance after loss of raw data.
- Leave the main checkout, master, learning and Claude worktrees unchanged.

The recovery record is `/Users/omer/.codex/recovery/av9`: extracted, indexed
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

The reconstructed Python validator suite passes 38 cases. Native build,
Godot integration, rendered performance, canonical shards and full repository
verification must be recorded freshly before playable acceptance is claimed.
The old 22.7–24.5 ms p95 report is historical and its raw results are unavailable.
Owner sound/appearance and other devices remain separate acceptance.
