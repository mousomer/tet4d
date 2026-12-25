# Plan Authority Map

Role: authority
Status: active
Source of truth: this file for planning-document ownership and precedence
Supersedes: ad hoc ownership notes spread across active planning docs
Last updated: 2026-11-24

## Purpose

Define which planning document owns which kind of rule.

This file exists so domain-specific files do not have to double as general
planning redirection notes.

## Ownership matrix

| Topic | Owning document |
| --- | --- |
| Open work and decisions | docs/BACKLOG.md |
| Post-0.10.0 delivery snapshot and supporting evidence | [Manifest](post_010_delivery_manifest.json) and [inventory](audits/designer_session_closeout.md) |
| Game and Designer acceptance tasks | [Acceptance ledger](game_designer_acceptance.md) |
| Cockpit C proposal and shared numeric mandate | [Review brief](gameplay_focused_cockpit_c.md) and [harness handoff](harness_numeric_ownership_handoff.md) |
| Planning-layer taxonomy, file roles, retirement rules | `README.md` |
| Planning-document ownership and precedence | `plan_authority_map.md` |
| Professional Godot product priorities, programme sequencing, and phase gates | `professional_godot_game_programme.md` |
| Proposed spatial-intuition study design, assessment instrument, research data/consent requirements (not product stage ordering) | `spatial_intuition_research_plan.md` |
| Plain-language explanation of player progress and research-data goals (non-authoritative) | `participant_data_platform_overview.md` |
| Proposed participant data platform engineering stages, API/storage design and implementation gates (not scientific endpoints) | `participant_data_platform_implementation.md` |
| Login landing screen, educational accounts and their delivery sequence (local synthetic pilot in progress) | `login_landing_plan.md` |
| Order, scope and exit tests of educational backend activation | `backend_activation_plan.md` |
| E3 coordinate-prediction instrument, scoring rules and record boundaries (draft; not study endpoints) | `assessment_measurement_contract.md` |
| E4 logical assessment records and write/reconstruction rules | `e4_assessment_storage_contract.md` (logical); `docs/architecture/participant_data_platform.md` (physical schema, roles, error contract) |
| Local synthetic E4 database setup notes (non-authoritative) | `e4_local_postgresql.md` |
| Bounded practice Explorer **MVP baseline** and its novice acceptance tasks | `bounded_practice_explorer.md` |
| Forward Godot 2D/3D/4D Explorer topology semantics, presets, transport and secondary builder | `docs/rds/RDS_EXPLORER_TOPOLOGIES.md` (product requirements); `professional_godot_game_programme.md` (stage order) |
| Explorer T1 implementation inventory, contract gaps and Session 2 inputs (audit only) | `docs/architecture/explorer_topology_t1_contract_inventory.md` |
| Typography cleanup sequencing and its effective-typography lock | `typography_cleanup.md` |
| Explorer cockpit unification sequencing (structure, keys, dispatch) and its behaviour lock | `explorer_cockpit_unification.md` |
| Repo-wide structural cleanup sequencing | `cleanup_master_plan.md` |
| Live 3D and future Live 4D gameboard visual language | `gameboard_visual_language_design.md` |
| Graphical-language adoption sequence (board skin, shell skin, cockpit and menu redesign) | `graphical_language_adoption.md`; target look in `docs/design/graphical_language/README.md` |
| P5 audiovisual feature scope, AV0–AV9 implementation sequence and acceptance | `gameplay_audiovisual_feedback.md` |
| Individual legacy Stage 56–59 dispositions against approved design A/B; adapted baseline acceptance sheet (audit, not new product authority) | `audits/design_ab_legacy_requirements.md` |
| Stage 22f manual Live 3D acceptance run record | `godot_live_3d_manual_acceptance.md` |
| Topology-playground architecture, invariants, non-goals | `docs/architecture/topology_playground_current_authority.md` |
| Topology-playground visible shell contract | `topology_playground_shell_redesign_spec.md` |
| Topology-playground transitional debt | `topology_playground_debt_register.md` |
| Domain reference material retained in active plans | reference files only |
| Recent planning-adjacent audits | `audits/*` |
| Completed one-off pass notes | history only |

## Conflict rule

When documents disagree, precedence is:

1. newer task instruction
2. this ownership map for determining document owner
3. owning active `authority` document
4. owning active or frozen `spec` document
5. active `ledger` documents
6. recent `audit` documents
7. `reference` documents
8. historical documents

If a lower-precedence file conflicts with a higher-precedence file, fix the
lower-precedence file in the same batch.

## Scope rule

A filename should match the authority scope of the document.

- General planning infrastructure gets general names.
- The professional Godot programme owns product order and gates, not durable
  per-feature behaviour or implementation history.
- Topology-playground-specific authority/spec/debt files keep topology-
  playground-specific names.
- A topology-playground file must not become the general routing document for
  the whole planning layer.

## Non-goals

This file does not define:
- professional programme stage details,
- gameboard visual-language details,
- topology-playground architecture,
- topology-playground shell behavior,
- cleanup-stage details,
- domain reference content.
