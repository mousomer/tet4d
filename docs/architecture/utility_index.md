# Utility Index

This file records reusable utilities that should be reused rather than
duplicated.

Before adding a helper, search the repo for an existing implementation.

## Required fields

| Utility | Location | Purpose | Owner | Reuse rule | Migration relevance |
|---|---|---|---|---|---|
| Regression constants | `test/configuration/` | Independent inputs and expected values | Tests | Python imports case data, native tests include constexpr expectations and Godot reads JSON. | Production code and runtime bundles must not depend on test constants. |
| Topology Lab controls | `engine/runtime/api.py` | Read the runtime binding groups | Pygame | Use one snapshot per lookup for gameplay and explorer keys. | Keep keyboard hints in sync with remapping. |
| Projected intersections | `config/project/constants.json` | Segment endpoint tolerance | Pygame | Accept one percent beyond either endpoint before clipping. | Independent of pixel distance. |
| Projected cell alpha | `ui/pygame/render/front3d_cell_render.py` | Locked and assist face alpha plus clear overlay drawing | Pygame | Share opacity math, retain each renderer’s border and glow colour. | Preserve rounding and draw order. |
| Project constants and theme colors | `engine/runtime/project_config.py` | Read nested settings | Runtime | Share key traversal. Keep defaults and bounds in the typed readers. | Preserve independent overrides and fallback behavior. |
| Random piece budgets | `engine/gameplay/pieces_shared.py` | Bound growth and bag retries | Gameplay | Read separate 2D and ND limits from project constants. | Preserve seeded sequences. |
| Score trend | `config/gameplay/score_analyzer.json` | HUD direction and deadband | Analytics | Normalize weights at configuration load. Compare signed deltas to strict thresholds. | No gameplay scoring effect. |
| Camera input | `ui/pygame/projection3d.py` | Interactive zoom limits and increments | Pygame | Use additive 3D steps and multiplicative 4D steps. | Keep automatic board fitting independent. |
| Menu adjustments | `config/project/constants.json` | Flash lifetime, gain increments and window resize increments | Pygame | Normalize menu flashes with the same duration. Share the frame-based highlight between setup screens. | Preserves legacy settings controls. |
| Cell selection score | `locked_cell_explosion/model.py` | Stable seeded order across shell, animation and particles | Pygame | Use the same coordinate, color and layer key for sorting and seed mixing. Preserve the missing-layer sentinel. | Prevents deterministic effect drift. |
| Endgame overlays | `ui/pygame/render/endgame_effects.py` | Draw projected grid breaks, shell fragments and flash | Pygame | Each view retains projection, clipping and corner radii. | Keeps the three dimensions on the same alpha rules. |
| Explosion labels and leaderboard headers | `config/menu/structure.json` | Validated display text | Pygame | The explosion schema orders setup and effect rows independently of JSON key order. Axis controls are dynamic. The live cell fraction appears only in the live list. Keep column alignment keyed by ID. | Does not change saved settings or keyboard navigation. |
| Probe trail | `config/project/constants.json` | Limit visible probe centers | Topology Lab | Keep the most recent points in both renderers. | Preserves traversal order for streamed paths. |
| Playbot evaluation and cadence | `config/playbot/policy.json` | Linear board evaluation and gravity-relative input spacing | Playbot | Reward clears, subtract column penalties in order, then charge a terminal loss. Use named fields for the separate 2D and ND weights and cadence. Preserve tuple order for callers. Dry-run budgets and piece counts must be positive. | Preserves rankings and input cadence. |
| Explosion selector values | `settings_hub_model.py` and `locked_cell_explosion/model.py` | Ordered display and cycling values | Pygame | Resolve only state-dependent options at selection time. | Preserves saved IDs and ordering. |
| Probe frames | `engine/runtime/topology_explorer_preview.py` | Identity and validation of signed permutations | Runtime | Reuse in topology scenes. | Keeps invalid-frame fallback identical. |
| Menu row measurement | `ui/pygame/ui_utils.py` | Measure sliders and wrapped labels | Pygame | Share across setup and game menus. | Preserves row hit areas. |
| Outgoing verification | `tools/governance/verify_outgoing.py` | Binds local full-gate success to content and environment; verifies actual pushed revisions with fresh publication checks. | Verification governance | Use through the existing full verifier and pre-push hook; never certify an unrelated checkout. | Preserves required CI and failed-check semantics. |
| Governance validator | `tools/governance/validate_project_contracts.py` | Validates project contracts and manifest-backed governance. | Governance tooling | Reuse for project contract checks instead of adding ad hoc governance validation. | Keeps migration governance mechanically checked. |
| Secret scanner | `tools/governance/scan_secrets.py` | Prunes configured excluded directories (names at any depth, or exact repo-relative paths) before descent and samples binary headers without reading whole files; size/glob/pattern/allowlist rules are unchanged. | Security and Sanitation | Use the configured scanner; a timeout is a failure. | Keeps nested worktrees out of this checkout's scan. |
| Unified governance runner | `tools/governance/validate_governance.py` | Runs the governance validation suite. | Governance tooling | Wire new governance validators through this runner instead of bypassing the existing gate. | Keeps migration-specific governance in the canonical verification path. |
| Policy-pack serializer | `tools/governance/policy_pack_io.py` | Loads, validates, and writes the canonical compact policy representation. | Config/generated-data governance | Route every policy-pack writer and format check through this module. | Prevents tooling from obscuring machine-policy growth through incompatible formatting. |
| Wheel reuse checker | `tools/governance/check_wheel_reuse_rules.py` | Enforces policy-pack rules for common reinvention patterns. | Governance tooling | Extend policy-pack wheel rules before adding a separate hard-coded reinvention checker. | Prevents Godot/C++ migration helpers from duplicating existing parsing/config/path utilities. |
| Dedup/dead-code checker | `tools/governance/check_dedup_dead_code_rules.py` | Enforces forbidden legacy paths, TODO backlog routing, and configured duplicate-function checks. | Governance tooling | Reuse for duplicate body/dead-code policy instead of adding parallel duplicate-function logic. | Keeps cleanup and migration debt checks aligned with the policy pack. |
| Maintenance doc generator | `tools/governance/generate_maintenance_docs.py` | Regenerates policy-backed maintenance docs. | Governance tooling | Update policy-pack inputs instead of hand-editing generated maintenance outputs. | Keeps authority and project-structure summaries synchronized. |
| Artifact-role resolver | `tools/workspace_governance/resolver/roles.py` | Resolves declared and bootstrap-projected artifact roles, bootstrap roots, and write compatibility from loaded governance documents. | Workspace-governance pack | Obtain roles through `GovernanceResolver.role_index()`; never re-derive roles, roots, or the compatibility table outside the pack or from routes and paths. | Owns role semantics ahead of the Tet4D role migration and the non-self-relaxation comparison. |
| Agent telemetry | `tools/workspace_governance/telemetry.py` | Records first-hand `gov` invocations as versioned, project-independent events in an opt-in store outside the repository. | Workspace-governance pack | Record agent activity through this module and its event schema; keep interpretation and experiment logic outside it. | Keeps the execution record reusable when experiments change. |
| Work-segment observer | `tools/governance/observe_work_segment.py` | Records log-only segment boundaries, repository writes judged by the treatment captured at segment start, role provenance and changes, and bounded telemetry. | Governance tooling | Reuse its start/finish snapshots for observational work-type evidence; take roles and compatibility from the pack resolver. | Provides real-work evidence before any semantic role migration or blocking decision. |
| Godot bundle sync | `tools/migration/sync_godot_bundle.py` | Copies the generated migration bundle into Godot assets. | Migration tooling | Reuse for Godot asset refresh instead of manually copying bundle files. | Preserves bundle authority boundaries during Godot migration. |
| Godot persistent-file replacement | `godot/Tet4D.Godot/scripts/persistence/persistent_file_replacement.gd` | Checks sibling temporary writes and performs bounded destination/backup/install/restore mechanics, with sibling backup cleanup limited to an existing-destination replacement lifecycle. | Godot product-shell persistence mechanics | Reuse only for persistent Godot owners that need the same checked temp-write and rename/copy recovery guarantees; keep owner paths, schemas, diagnostics, semantic policy, and arbitrary fresh-destination sibling files outside the helper. | Prevents profile artifacts and ordinary shell settings from duplicating failure-prone file mechanics without merging their persistence domains or claiming unrelated backups. |
| Godot operation result | `godot/Tet4D.Godot/scripts/operation_result.gd` | Builds result dictionaries with `ok` and `error` and merges caller fields with overwrite enabled. | Godot product shell | Use for operations with this dictionary contract. Each caller supplies its own messages and payload. | Keeps result shape consistent across presentation and Design Lab. |
| Godot storage directory | `godot/Tet4D.Godot/scripts/persistence/storage_directory.gd` | Resolves a Godot path, accepts an existing directory, and creates missing parents. | Godot product-shell persistence mechanics | Reuse for stores that report directory errors through the operation result contract. The caller supplies the directory label. | Keeps artifact paths and formats under their existing owners. |
| C++ trace comparator | `tools/migration/compare_cpp_gameplay_trace.py` | Compares native C++ gameplay traces with Python golden traces. | Migration tooling | Reuse for parity evidence before promoting native authority. | Blocks silent C++ semantic drift from the Python oracle. |

## Candidate areas to index

Native Explorer preservation assertions live in
`native/tet4d_core/tests/explorer_piece_assertions.hpp`, owned by the native
Explorer conformance suite. Reuse its conservation, exact semantic recovery,
atomic no-op, frame, occupancy and deterministic-proposal assertions for T2C;
keep fixture expectations independent of production results.

- configuration loading and validation
- topology transition helpers
- trace/replay readers and writers
- projection/view helpers
- migration bundle export helpers
- governance subprocess/path helpers
