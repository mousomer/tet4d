# Cleanup Master Plan

Role: ledger
Status: active
Source of truth: this file for broad structural cleanup sequencing
Supersedes: none
Last updated: 2026-12-15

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

## Completion rule

A cleanup item is complete only when:

- canonical owner is explicit,
- duplicate behavior has been removed or reduced,
- focused equivalence coverage exists,
- lower-precedence docs are synchronized,
- no historical or compatibility layer silently retains live authority.
