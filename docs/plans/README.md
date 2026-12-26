# Plans Directory Guide

`docs/plans/` contains the active planning layer for the repo.

Use this directory for documents that still shape current work.
Do not use it as a dumping ground for completed batch notes, historical
manifests, or implementation archaeology.

## File header contract

Every file in `docs/plans/` should begin with these fields:

- `Role:` `authority` | `spec` | `ledger` | `reference` | `audit`
- `Status:` `active` | `frozen` | `reference`
- `Source of truth:` `<path>` or `none`
- `Supersedes:` `<path list>` or `none`

Meaning:

- `authority`: accepted architecture, precedence, invariants, and non-goals.
- `spec`: a frozen or semi-frozen contract for one current workstream.
- `ledger`: active cleanup/debt/status tracking for unfinished work.
- `reference`: useful background that may inform active work but does not
  control execution.
- `audit`: recent planning-adjacent analysis or inventory material that
  informs active work but does not define authority.

## General planning layer

General planning/routing files are not topology-playground-specific.

- `plan_authority_map.md`
- `professional_godot_game_programme.md`
- `cleanup_master_plan.md`

`professional_godot_game_programme.md` owns product-programme priorities,
phase sequencing, and the professional-core-game completion gate. It does not
replace durable RDS behaviour, subsystem authority records, or current
execution status.

These files exist so topology-playground-specific files do not have to carry
general planning redirection or repo-wide ownership notes.

## Domain-specific active files

### `spatial_intuition_research_plan.md`
- Role: `spec`
- Status: `active`
- Owns:
  - proposed 4D spatial-learning assessment design and experimental comparisons
  - participant event/data requirements, consent and privacy acceptance planning
  - Explorer research readiness and experiment pilot acceptance criteria
- Does **not** own programme stage order, durable product behaviour, topology
  semantics, server implementation or new research-study authorization.

### `participant_data_platform_implementation.md`
- Role: `spec`; status: `active`.
- Owns the proposed engineering sequence, storage/API boundaries, recovery,
  verification and acceptance plan for optional cloud progress and research data.
- Does **not** own the scientific hypothesis/endpoints, programme sequencing,
  durable product RDS behavior, or authorization to collect participant data.
- Plain-language explanation: `participant_data_platform_overview.md`.

### `login_landing_plan.md`
- Role: `spec`; status: `active` (local synthetic pilot in progress).
- Owns the landing-screen flow, educational accounts and their delivery sequence.
- Does **not** own research consent or authorize real player accounts.

### `backend_activation_plan.md`
- Role: `spec`; status: `active`.
- Owns the order, scope and exit tests of hosting the educational backend.
- Does **not** own account behaviour or authorize deployment or real data.

### `typography_cleanup.md`
- Role: `spec`; status: `active`.
- Owns typography cleanup sequencing and its effective-typography lock.
- Visible changes (glyph coverage, rule reconciliation) remain owner decisions.

### `bounded_practice_explorer.md`
- Role: `spec`; status: `active`.
- Owns bounded Godot Sandbox implementation scope and novice acceptance tasks.
- Product/query composition contract: `docs/architecture/bounded_practice_explorer.md`.
- Human `EXPLORER_LEARNING_READY` acceptance remains distinct from automated tests.

### `piece_lab_in_godot.md`
- Role: `spec`; status: `active`.
- Owns the scope and order of the Piece Lab inside the Godot game.
- Piece data and sets stay in `pieces/docs/contract.md`; the default 4D set is in `docs/architecture/plain_game_setup_completion.md`.

### `explorer_cockpit_unification.md`
- Role: `spec`; status: `active`.
- Owns sequencing of one Explorer cockpit (structure, keys, dispatch) across
  2D/3D/4D and its key→command behaviour lock.
- Owner decisions Q1–Q5 (placement, keys, Fit, 3D view turns, Space tab) accepted 2026-11-11.

### `graphical_language_adoption.md`
- Role: `spec`; status: `active`.
- Owns the phased adoption (P0–P5) of the owner's graphical language: board
  skin, shell skin, then the cockpit and menu redesign.
- The target look itself is owned by `docs/design/graphical_language/README.md`
  and its concept images.

### `gameplay_audiovisual_feedback.md`
- Role: `spec`; status: `active`.
- Owns the owner-approved P5 AV0–AV9 audiovisual feature plan, including
  sound, sequential completion waves, intact-cell endgame motion and acceptance.
- Does not own gameplay semantics, projection geometry, research P5 or platform
  promotion; the graphical adoption plan owns placement in the design sequence.

### `gameboard_visual_language_design.md`
- Role: `authority`
- Status: `active`
- Owns:
  - Live 3D diagrammatic board visual grammar
  - future Live 4D inherited visual constraints
  - canonical camera/view and axis-separation rules
  - active-piece orientation, landmark, rotation-plane, and HUD requirements
  - manual visual acceptance checklist before Stage 23

### `godot_live_3d_manual_acceptance.md`
- Role: `checklist`
- Status: `pending`
- Owns:
  - Stage 22f manual Live 3D acceptance run record
  - Godot shell layout visibility checks before Stage 23
  - explicit pending/passed status for the Live 3D readability gate

### `live_nd_manual_acceptance.md`
- Role: `spec`
- Status: `pending manual GUI run`
- Owns:
  - Stage 24 manual Live ND acceptance checklist
  - Replay, Live 2D, Live 3D, and Live 4D manual regression checks
  - input focus, Space, Q/E, Esc, camera, Fit View, W-slice, and HUD checks
  - explicit gate before Stage 25 topology planning

Current topology-playground architecture, ownership boundaries, invariants,
and non-goals live in
`docs/architecture/topology_playground_current_authority.md`. Planning-layer
specifications and debt records point to that semantic authority rather than
duplicating it here.

### `topology_playground_shell_redesign_spec.md`
- Role: `spec`
- Status: `frozen`
- Owns:
  - launcher first-layer contract for the current shell pass
  - topology-playground visible shell layout
  - visible wording contract
  - diagnostics demotion rules
  - shell acceptance checklist

### `topology_playground_debt_register.md`
- Role: `ledger`
- Status: `active`
- Owns:
  - transitional compatibility debt
  - deferred decomposition targets
  - unresolved cleanup seams
  - active follow-up debt for the playground path

## Ownership map

The canonical ownership matrix lives in `plan_authority_map.md`.

If two files appear to own the same rule, the docs are wrong and must be
normalized.

## Reference files

Reference files may remain in `docs/plans/` only if they still provide useful
background for active work and are explicitly labeled as `Role: reference`.

Current reference files:

- `piece_transform_extraction.md`
- `piece_transform_inventory.md`
- `participant_data_platform_overview.md` — non-technical explanation; not an execution authority

Reference files do not control execution when they conflict with an active
authority/spec document.

## Audit files

- [AV0 gameplay feedback inventory](audits/gameplay_feedback_av0_inventory.md):
  completed source-backed provider/consumer review, reproducible fixtures and
  measured baseline; resource failures retained as implementation constraints.

- [Design A/B legacy requirements](audits/design_ab_legacy_requirements.md):
  PR #252 individual Stage 56–59 dispositions and adapted baseline sheet;
  requirement audit complete, runtime/human acceptance pending.

Audit files may remain near active planning only when they are recent enough
to inform current work and are explicitly labeled as `Role: audit`.

Current audit files:

- `audits/dead_code_vulture_report_2026-03-24.md`
- `audits/python_boundary_audit_2026-08-02.md`

Recent audits live under:

- `docs/plans/audits/`

## Retirement rule

Move a file out of `docs/plans/` and into history when any of the following
becomes true:

1. the file describes a completed one-off implementation pass,
2. the file no longer shapes current execution,
3. a newer authority/spec/ledger has replaced it,
4. keeping it in `docs/plans/` would create ambiguity about what is active.

Historical execution reports and retired one-off plans belong under:

- `docs/history/plans/`
- `docs/history/topology_playground/`

## Conflict rule

When documents disagree, precedence is:

1. newer task instruction
2. owning active `authority` document
3. owning active or frozen `spec` document
4. active `ledger` documents
5. recent `audit` documents
6. `reference` documents
7. historical documents

If a lower-precedence file conflicts with a higher-precedence file, update or
move the lower-precedence file in the same batch.

## Directory policy

`docs/plans/` should stay small.

A file belongs here only if it is one of:

- current authority,
- current frozen spec,
- active debt/cleanup ledger,
- explicitly retained reference,
- recent planning-adjacent audit.

Everything else belongs in history.
