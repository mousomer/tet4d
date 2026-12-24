# Cleanup Master Plan

Role: ledger
Status: active
Source of truth: this file for broad structural cleanup sequencing
Supersedes: none
Last updated: 2026-12-22

## Post-0.10.0 retirement ledger

The 15 December inventory counted 27 checkouts including 14 locked. Counts
include unrelated sessions. See the [stack](post_010_delivery_manifest.json).

- Retired with approval and receipts preserved: settings-publication,
  camera-publication and preferred-publication.
- Check td-a after #268 and final-publication after preserving verification
  evidence and confirming publication no longer needs it.
- Retain td-foundation, game-first and designer-composition through #269,
  #270 and #271 respectively, including dependent diff checks. Keep
  audio-lifecycle through #272. Review the 274 pre-existing UID and import
  sidecars separately. Keep them out of source commits pending review.
- Audit audiovisual-legacy-audit and AV0 through AV6 for unique commits,
  local files and retained evidence. Preserve Claude, learning and unrelated
  checkouts.

Compare each retained branch with its live counterpart separately from
integration. Identify obsolete remote refs and preserve logs, receipts and
recovery copies. Check processes, newest files including ignored files,
recent session logs, branch reachability, open dependencies and locks
before retirement. Treat activity within 24 hours as in use. Obtain specific
confirmation for locked folders and follow AGENTS.md before any removal.
Record actual removals separately from candidates.

## Purpose

Track the remaining structural cleanup program for the live codebase.

Code is the source of truth.
Docs and manifests are synchronized after code changes land.

This file is not the topology-playground architecture authority and is not the
visible-shell spec.

## Structural work rule

Unless a stage explicitly authorizes semantic change, cleanup work in this
ledger must not change gameplay, replay, tutorial, scoring, packaging, or
accepted product behavior.

Structural work means:

1. identify a canonical owner
2. migrate callers
3. add or preserve equivalence coverage
4. delete duplicates
5. sync docs/manifests after code is correct

## Scope boundary

This ledger owns broad cleanup sequencing across the repo.
It does not own:

- topology-playground architecture precedence
- topology-playground visible-shell contract
- launcher/menu IA wording
- batch history

## Active cleanup domains

| Domain | Canonical owner | Status | Exit condition |
| --- | --- | --- | --- |
| Topology-playground shell-preserving cleanup | `scene_state.py`, `scene_state_canonical.py`, `scene_state_probe.py`, `controls_panel.py` | active | remaining compatibility seams narrow further without reopening the frozen shell |
| Gameplay orchestration dedup | `engine/core/rules/lifecycle.py`, `engine/gameplay/lock_flow.py` | active | duplicated lock/drop orchestration in mode files is reduced as far as net deletion justifies |
| Runtime/settings ownership cleanup | `engine/runtime/menu_settings_state.py` facade over runtime submodules | active | facade pressure stays bounded or is narrowed further by real seam extraction |
| Launcher/bootstrap drift watch | `front.py` compatibility wrapper plus `cli/front*.py` | watch | no material duplication returns |
| Packaging/release drift watch | packaging scripts/workflows | watch | installer and release authority remain coherent |
| Docs/authority sync discipline | state/backlog/generated docs plus relevant RDS | active | drift checks remain green and stale active-work or ownership wording is retired promptly |

## Topology-playground cleanup note

Topology-playground cleanup now has an established canonical owner set:

- pure gluing semantics in `src/tet4d/engine/topology_explorer/`
- runtime-owned storage/preview/integration in the runtime explorer modules
- graphical explorer scene under `src/tet4d/ui/pygame/topology_lab/`

Remaining cleanup is limited to:

- narrower `scene_state.py` / `controls_panel.py` compatibility-seam cleanup
  when justified,
- narrower supporting-editor cleanup,
- avoiding reintroduction of legacy edge-rule ownership.

## Watch items

These are not active redesign programs, but they still need drift monitoring:

- launcher/bootstrap thin-wrapper discipline
- packaging/release authority discipline
- readability drift in operational code
- doc/manifest duplication returning after future batches

## Remaining production cleanup

**Status — planned.** Review the retained findings in the Python runtime, Godot scripts and native core. Preserve gameplay, scoring, replay, input, rendering, saved settings and public contracts. Exclude test cleanup, tooling, generated outputs and the upstream governance distribution.

### Starting inventory

The original scan at `9d7a552b` classified 813 production matches for retention or further review. Subsequent edits changed some locations. Reconcile these counts with the current working tree before changing code. A match can be intentional, already resolved or part of a larger issue.

| Original group | Matches | Decision needed |
| --- | ---: | --- |
| Layout and geometry | 317 | Which measurements express the same layout rule? |
| Visual tuning | 125 | Which effects have the same owner, units and response curve? |
| Calculations, inline data and helpers | 344 | Which encode invariants, and which duplicate a maintained rule? |
| Compatibility parameters and fallback data | 27 | Which callers or legacy inputs still require them? |

Use the authority map (`docs/architecture/authority_map.md`), utility index (`docs/architecture/utility_index.md`) and Godot style authority (`docs/architecture/godot_visual_style_authority.md`). Keep existing subsystem ownership. Record the revision and working diff, baseline results and each candidate's original location, current symbol, callers, decision, rationale and verification evidence. Track new findings separately.

### Implementation sequence

1. **Remove stale forwarding and dead work.** Trace direct, keyword, callback, reflective and external uses. Start with `panel_utils.py` (`subtitle`, `game_over`), `grid_mode_render.py` (`full_grid_cache_key`), `planner_nd_core.py` (`ndim`), `placement_features` (`board_pre`), `build_transport_policy` (`dimension`) and `controls_panel_values.py` (`state`). Check Godot keycap density, playback visibility, material color ID and outline mode. Preserve the cache key used to build primitives. Remove unused subtitle forwarding without introducing new banner text. Verify banner output, cache hits, planner choices, scoring, transport and Godot call signatures.
2. **Consolidate duplicate behavior.** Compare 3D and 4D tutorial hotkeys and synchronization, setup draw callbacks, session recording, duration formatting and shell event timing. Keep closures that capture state or adapt a required signature. Remove private pass-throughs only when call order and side effects match. Check tutorial restart, skip and cooldown, frame redraws, single session recording and event boundaries.
3. **Classify numeric literals.** Distinguish units, geometric identities and protocol limits from adjustable defaults. Document unclear units or bounds and reuse the owning policy for repeated values. Review projection tolerances, animation timing, particles and audio curves. Compare values below, at and above thresholds, including rounding and clamping. Check deterministic output with fixed seeds.
4. **Review embedded data and fallbacks.** Trace menu options, input maps, geometry tables and runtime defaults to their owners. Remove duplicate catalogs only when order, identity and missing-value behavior agree. Retain independent recovery defaults where required. Verify valid, partial, missing and malformed inputs, including exact validation failures and saved-settings compatibility.
5. **Consolidate rendering and layout rules.** Compare both viewport fits in `front4d_render.py` (14 and 24 pixel insets), the 3D and 4D outline alpha calculation (230 multiplier), and spacing in the leaderboard, bot options, launcher settings and keybinding menus. Check coordinate systems and rounding before sharing a calculation. Compare projected bounds, alpha values, screenshots and hit targets at narrow, standard and wide sizes. Retain distinct visual choices where equivalence is unproven.
6. **Rescan and reconcile.** Repeat the original checks on the final tree. Reconcile every baseline row as fixed, already resolved, intentional, false positive or deferred with owner and reason. Report new matches separately. Inspect the refactoring for new wrappers, duplicate validation or extra configuration layers. Publish the remaining actionable list and evidence with the final diffstat.

### Stage gates

Before each stage, define the affected contract and capture its baseline. Add focused regression cases where coverage is missing. Keep independent expected constants in `test/configuration/`. Make each change independently reversible. Run affected tests and before-and-after comparisons after each stage. Stop on unexplained differences, correct them and rerun before proceeding. Record a checkpoint in the backlog and update affected design documentation.

Follow repository verification (`docs/governance/VERIFICATION.md`). Run `./scripts/verify.sh` on the final working tree and the applicable native and Godot gates for affected subsystems. Preserve validation, CI routing and governance thresholds. Close only when all confirmed issues are resolved or explicitly tracked as open, all required checks pass and any unverified visual coverage is stated. Line-count reduction alone is insufficient.

## Completion rule

A cleanup item is complete only when:

- canonical owner is explicit,
- duplicate behavior has been removed or reduced,
- focused equivalence coverage exists,
- lower-precedence docs are synchronized,
- no historical or compatibility layer silently retains live authority.
