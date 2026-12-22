# CURRENT_STATE (Restart Handoff)

## Shared VIEW controls · 22 December 2026

K1 merged in #283. The combined #277/#278/#279 change uses its context
rules for the clickable VIEW panel, keyboard routes and Help. The agreement
test exercises the context-specific commands by key and click, including
history counts. Look changes the 3D camera or 4D slice orientation.

## Controls K3 and K4 · 23 December 2026

K3: one-handed 2D rotation in Explore, Enter replaces, F1 Help, Alt chords.
K4: free 2D camera and Explore 2D/3D view turns (RDS_KEYBINDINGS §4.5). Next: K5.

## PR #283 binding checks · 22 December 2026

Compared with pre-K1 `26e7a03`, all 118 retained action definitions, 72 Play
gameplay and basis bindings, and 1,296 Explorer first-match cases agree.
The independent six-context test caught four Shift/Ctrl rejection rows in
E3/E4. They now describe one press. The original cockpit snapshot is unchanged.

## Piece module and delivery handoff

#269–#271 are merged; #272's audio evidence landed in #288. Device acceptance
remains open. #276 extracts piece ownership (AT-0001); keep classic 2D data,
set metadata and capability discovery migration in the next stage.
See [delivery manifest](docs/plans/post_010_delivery_manifest.json) and
[acceptance plan](docs/plans/game_designer_acceptance.md).

Tet4D consumes distribution 1.8.4 / runtime 1.0.4. `gov op` provides
profile-owned supervised completion with durable identity and budgets. The
unchanged full verifier gates product acceptance. See `./gov explain
execution.completion` and `docs/architecture/workspace_governance_v0_1.md`.
The Stage 56H unified baseline is committed at `0cb30958`.
## Purpose
This file contains only the compact state needed to resume staged or
phase-dependent work. It is not workflow authority, a CI diary, a completed
stage archive, a task-contract ledger, or a future programme.
## Game history checkpoint
Design history remediation awaits re-review. Schema 6 conformance migration is local only. Hosted sign-in and Keychain restore verified. Hosted synthetic signup rejected. Exact synthetic orphan removed. Both ownership constraints validated. Check storage before test batches. See docs/architecture/game_history_sync.md.


## Cleanup checkpoint
Integrated the retained cleanup from 0d0011ab in b3cd6445. Regression
constants live in test/configuration. AT-0001 and camera tuning remain
authoritative. P4 restores direct 2D topology access and retains K1 VIEW.

## Active Focus
Gameplay-focused Concept C is with Claude for review. A/B remain unchanged.
See docs/plans/gameplay_focused_cockpit_c.md and the delivery inventory in
docs/plans/audits/designer_session_closeout.md. Verify each dependent diff before retiring its parent.
Designer extends Game for customization first and experiments second.
The bootstrap test covers opt-in editor construction and seeded gameplay
in 2D–4D. Designer inherits the Game scene and owns its HUD subclass, editor scripts and menu controls.
Designer owns laboratory fingerprinting. Game retains live diagnostics. Optional viewer classes own replay. Trace extractors share helpers without calling the dispatcher. Designer hosts tools over the shared Game cockpit. P1 adds task navigation, detached setup drafts, combined local presets and edit history. Game Settings preserves the live session, groups visibility and edits saved control frames. Fit Board uses 9. Hold backtick for temporary inspection in 3D and 4D. In-game Camera & 4D settings manage one preferred orientation per dimension. Click the existing 3D/4D orientation arrows for Side, Top and Front. Help separates pause from temporary inspection and documents camera and Mac controls. Review interactive panel ergonomics
under `docs/architecture/live_presentation_designer.md`. Foundation evidence is in
`docs/plans/audits/td_foundation.md`. Follow the approved C1 dependency matrix. B1 requires independent calibration before trials. E1 restored
both named AV9 revisions and checked evidence copies.
Master integrated design in #266. AV0–9 delivery history through #262 is
preserved in Git and `docs/design/av9_recovery.md`. Earlier AV3–5 branch
instructions at 6e790e4f are historical. Sound, appearance and other-device
acceptance remain open.
Individual legacy requirement reconciliation is complete in
`docs/plans/audits/design_ab_legacy_requirements.md`; baseline sheet S1–S6
and applicable runtime/human acceptance remain pending.
Level progression is restored independently on `design` and `master`.
Learning remains educational-only, as requested. The native calculation follows the existing
Python oracle; Godot consumes it for current-level HUD and cadence. Owner
playtest remains open. Scope and contract: `docs/BACKLOG.md` and
`docs/architecture/plain_game_setup_completion.md`.
Outgoing verification and reusable evidence follow `docs/governance/VERIFICATION.md`.
Use `docs/plans/visual_cleanup_completion.md` for residual defects only.
Design keeps Luminous and Concept A/B, direct cockpit launch and compact-window
refinements. P4 remains opt-in experimental work pending owner playtest; Stage 59
W-label identity and human visual acceptance remain open. Future Tron language
is planned independently of the retired theme ID.
Explorer cockpit Phases 0–3, PR #185 CI repair, PR #184 debug reconnection and
2D shared-mapper keyboard movement are integrated. Remaining phases and human
acceptance follow `docs/plans/explorer_cockpit_unification.md` and the backlog.
Explorer T2A implements the native bounded/cylinder/torus translation candidate and permanent preservation suite described in `docs/architecture/explorer_topology_t2a_native_transport.md`. T1 PRs #172–#176 are the accepted baseline; remaining Correction 4B P2 findings stay deferred. T2B is integrated; the owner-authorized 2D surface candidate adds Möbius/Klein/projective, coherent rotations/Undo and compatibility two-chart S² under `docs/architecture/explorer_surface_runtime.md`. The topology-first amendment selects single-square `sphere_adjacent_positive` and probe semantics for Klein/RP²/S² (RDS §2.5); physical inverse recovery and geometric coherence do not gate translation; destination injectivity remains mandatory. Complete T2/T6 acceptance remains open. Runtime authority has not transferred. See `docs/BACKLOG.md` and `docs/architecture/explorer_topology_t2_transfer_preparation.md`.
Bounded practice now exposes 2D through the flat live renderer and existing
native geometry/pose queries; T2 topology transport and transfer remain open.
Bounded MVP novice acceptance remains pending in `docs/plans/bounded_practice_explorer.md`; unified VIEW helpers and compact Settings/Designer menus remain the baseline.
Machine-readable handoff state. `status` is `active` only on a feature branch
or draft PR and must name that branch; it is `none` on the default branch and
on any non-draft PR targeting it. `tools/governance/validate_handoff_lifecycle.py`
enforces this.
<!-- BEGIN HANDOFF:state -->
```json
{
  "schema_version": 1,
  "status": "none",
  "branch": null,
  "pull_request": null
}
```
<!-- END HANDOFF:state -->
<!-- BEGIN HANDOFF:notes -->
<!-- END HANDOFF:notes -->
## Current Authority
- Workspace/project routing: `.governance/workspace.json` and
  `config/governance/project.json`
- Unmigrated machine governance and route compatibility facade:
  `config/project/policy_pack.json`
- Contributor dispatch: `AGENTS.md`
- Canonical human governance: the six owner files under `docs/governance/`
- Product behaviour: relevant `docs/rds/*`
- Architecture boundaries: `docs/ARCHITECTURE_CONTRACT.md`
- Subsystem ownership: `docs/architecture/authority_map.md`
- Open work and explicit deferrals: `docs/BACKLOG.md`
- Stage 56 task contract: `docs/tasks/live_4d_cockpit_convergence.md`
- Generated repository inventory: `docs/PROJECT_STRUCTURE.md`

## Next Acceptance Boundary

Cockpit Phases 0–3 are integrated on design; remaining acceptance follows the plan.
Bounded MVP novice acceptance and T2 acceptance/authority transfer remain separate open gates.
Designer text-size review and replay toolbar assessment remain separate; 58B scale stays frozen.
Stage 58C.7 is owner-accepted with documented tradeoffs; see
`docs/history/stage_58c_owner_acceptance_2026_11_02.md`. Stage 58D stays separate.
The Stage 56H human playability checkpoint retains its task contract at
`docs/tasks/live_4d_cockpit_convergence.md`. The A/B audit supersedes
the 190/200 choice. Historical rollout limits are recorded in
`docs/plans/all_repository_governance_rollout.md` and the private fleet audit.
P1b/P1c/P6 continuation and separate comparison/blocking gates remain required.
The implemented repair contract is recorded in
`docs/plans/policy_kit_logging_and_meta_testing_repairs.md`; fresh successor
evidence is separate from the retained historical records. Unrecoverable Git metadata, unresolved product contracts, sanitation limits
and census gaps remain separate acceptance boundaries. IQA product execution stays held at its model-download boundary; RMBG
verification follows its reviewed temporary-input repair.
The human session includes direct Play and `2`/`3`/`4` entry, `C` Change Setup,
and frozen-setup Restart/Play Again under
`docs/architecture/editable_board_setup_and_persistence.md`.
Shell readability uses 24/22 px text, a Main Menu that scales to fit (scrolling
only below its floor), and visible launch Play. Scale: menus 1280×720 pt, tighter axis, 0.75–2×; live/replay 1280×800 pt, 1–2×.
Include resizing, navigation, and guide layout in human acceptance.
The correction on `claude/stage-56h-gameplay-ergonomics` from `0cb30958`
requires actual-region fitting, styled legends, orthogonal grid modes, and
session-only Designer panel Move/Resize with native-hash isolation. Human
playability remains the acceptance boundary after automated geometry gates.
Preserve synchronous fitting when valid visible geometry already exists,
including Reset View and Designer comparison loading. Human playability remains
separate from automated geometry and local Metal screenshot inspection.
Durable open work and release-matrix deferrals remain in `docs/BACKLOG.md`.

Sections with `BEGIN/END GENERATED:*` markers are maintained by
`tools/governance/generate_maintenance_docs.py`.

<!-- BEGIN GENERATED:current_state_metric_snapshot -->
## Current Metric Snapshot

From `python scripts/arch_metrics.py`:

- `deep_imports.engine_to_ui_non_api.count = 0`
- `deep_imports.engine_to_ai_non_api.count = 0`
- `deep_imports.ui_to_engine_non_api.count = 297` (allowed under current rule)
- `deep_imports.ai_to_engine_non_api.count = 28` (allowed under current rule)
- `engine_core_purity.violation_count = 0`
- `migration_debt_signals.pygame_imports_non_test.count = 0`
- `tech_debt.score = 5.98` (`low`)

Dominant remaining pressure:

1. `delivery_size_pressure = 3.20`
2. `code_balance = 1.79`
<!-- END GENERATED:current_state_metric_snapshot -->

<!-- BEGIN GENERATED:current_state_drift_watch -->
## Live Drift Watch

Generated from `tools/governance/check_drift_protection.py` and `config/project/policy_pack.json`.

Top 8 live Python hotspots by real LOC:

1. `tests/unit/engine/test_topology_lab_menu.py`: `3806` real LOC
2. `tests/unit/render/test_locked_cell_explosion.py`: `3783` real LOC
3. `src/tet4d/ui/pygame/locked_cell_explosion/surface.py`: `3085` real LOC
4. `tools/governance/validate_project_contracts.py`: `2752` real LOC
5. `tools/workspace_governance/operation_supervisor.py`: `2222` real LOC
6. `tools/workspace_governance/validators/core.py`: `2122` real LOC
7. `src/tet4d/ui/pygame/front4d_render.py`: `2095` real LOC
8. `scripts/arch_metrics.py`: `1899` real LOC

Thin-wrapper budgets:

1. `cli/front.py: 804/840 real LOC (compatibility launcher wrapper)`
2. `cli/front2d.py: 15/24 real LOC (thin 2D launcher shim)`
3. `cli/front3d.py: 15/24 real LOC (thin 3D launcher shim)`
4. `cli/front4d.py: 15/24 real LOC (thin 4D launcher shim)`
5. `src/tet4d/engine/api.py: 140/160 real LOC (small engine compatibility facade)`
6. `src/tet4d/ui/pygame/front2d_game.py: 116/180 real LOC (2D orchestration entrypoint)`

Tutorial wording drift guard:

1. Lesson copy must not start with `Goal:` or `Action:`.
2. Tutorial overlay must keep `Do this:`, `Tip:`, and `USE:` tokens.
<!-- END GENERATED:current_state_drift_watch -->

## Restart Checklist

1. Confirm the branch and worktree before editing.
2. Read `AGENTS.md`, this handoff, and only the authorities routed for the
   current task.
3. Recompute the migration coverage and size boundaries if the baseline moved.
4. Run focused governance checks, generated-document checks, sanitation,
   `git diff --check`, and the full gate before completion.
