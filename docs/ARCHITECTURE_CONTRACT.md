# Architecture Contract

Status: active architecture baseline  
Last updated: 2026-08-10
Arch stage: 900

This contract defines the dependency direction, ownership rules, and enforcement
mechanisms for the current `tet4d` codebase. Historical migration narratives live
in `docs/history/DONE_SUMMARIES.md`; this file is the current-state contract only.

## Goals

1. Keep `tet4d.engine` reusable as a lower layer.
2. Keep deterministic gameplay/state logic independent from UI, AI, and tooling.
3. Reduce duplicate ownership by moving adapter concerns out of `engine`.
4. Keep architecture gates actionable and aligned with the actual code.

## Dependency Direction

Allowed direction:

- `tet4d.ui` -> `tet4d.engine`
- `tet4d.ai` -> `tet4d.engine`
- `tet4d.replay` -> `tet4d.engine`
- `tools/*` -> `tet4d.engine`

Forbidden reverse direction:

- `tet4d.engine` -> `tet4d.ui`
- `tet4d.engine` -> `tet4d.ai`
- `tet4d.engine` -> `tet4d.replay`
- `tet4d.engine` -> `tools/*`

Interpretation:

1. Upper layers may import engine modules directly when that removes wrapper
   duplication.
2. `tet4d.engine.api` is a small compatibility facade for stable engine-owned
   helpers. Replay code and explicit compatibility tests may use it, but runtime
   UI, AI, and tools should prefer the narrow direct owner that already exists.
3. Engine modules must never depend back on UI or AI adapters.

## Ownership Rules

### Engine (`src/tet4d/engine`)

Owns:

1. Core model/state types.
2. Deterministic gameplay rules and topology.
3. Runtime config, persistence, validation, tutorial state machinery, and keybinding storage/state ownership.
4. Engine-owned convenience exports in `tet4d.engine.api`.

Must not own:

1. `pygame` event loops.
2. Rendering adapters.
3. Audio playback adapters.
4. Playbot package ownership.
5. Reverse imports into `tet4d.ui` or `tet4d.ai`.

### Engine Core (`src/tet4d/engine/core`)

Owns pure deterministic helpers only.

Forbidden in `engine/core`:

1. `pygame`
2. file I/O
3. `print`
4. `logging`
5. `time`
6. imports from non-core `tet4d.engine`
7. imports from `tet4d.ui`, `tet4d.ai`, `tet4d.replay`, or `tools`

### UI (`src/tet4d/ui/pygame`)

Owns:

1. Event loops and runtime bootstrap.
2. Rendering, layout, and camera/view adapters.
3. Menu surfaces and gameplay frontends.
4. Keybinding display/parsing adapters and adapter-local UI sync.

UI may import engine modules directly. It should prefer the narrowest engine
owner that already exists instead of adding new `engine.api` wrappers.

### Godot product shell (`godot/Tet4D.Godot`)

Godot owns product-shell presentation and input adaptation around native
gameplay authority. For live 4D, it owns the exact signed slice-presentation
basis, canonical-to-presentation coordinate mapping, centred local point
mapping, shared slice-local orientation, anchor-only slice layout, basis
indicator, presentation-only transition, and focused basis instruction defined
in `docs/architecture/game_safe_4d_slice_basis.md` and
`docs/architecture/4d_presentation_interaction_architecture.md`.

Across Live 2D, Live 3D, and each displayed Live-4D slice, Godot uses the one
`LocalBoardPresentationGeometry` defined by
`docs/architecture/canonical_local_board_presentation_geometry.md`. Semantic
2D `[X,Y]` adapts only in presentation to `[X,Y,1]`; 3D consumes `[X,Y,Z]`;
and 4D derives three visible signed axes from exact `B`. This owner supplies
unit cells, centred local extent, grid segments, and boundary segments. Camera
framing, presentation styling, `L`, and 4D slice-set layout remain separate.

Live-4D renderer composition is owned by `ProjectionLayout`: canonical cells
are mapped through exact `B`, canonical local geometry `G_D`, one shared continuous `L`,
and only then an anchor translation. Grid/frame scene nodes encode the same
order as separate anchor translation and local orientation transforms. Oriented
corner-derived collection bounds are the renderer's camera-fit input; slice
identity labels remain presentation attachments rather than local basis axes.

Normal Live-4D interaction mutates that same shared `L` through one app-owned
refresh boundary. Continuous `L` reaches rendering and oriented fit bounds;
only quantized `L.local_yaw` combines with exact `B` for relative commands.
Outer `CameraRig` state owns pan, fit, zoom, focus, the fixed fitted mount, and
projection, and cannot affect Live-4D command resolution. The fitted Live-4D
horizontal reflection is one render-effective outer `V` transform on the
renderer-only `Live4DPresentationRoot`; `Camera3D`, HUD, `L`, and anchors remain
outside its ownership. Screen-right acceptance uses actual
`Camera3D.unproject_position()` output rather than Node3D scale or basis-only
inspection. Normal gameplay does not expose roll, while generic camera roll
remains reusable outside that mode.

The same Godot input-adaptation authority owns dimension-specific relative
translation adapters without changing native movement legality. Live 2D
selects signed canonical X from the currently rendered outer yaw; Live 3D
selects signed canonical X/Z so Left/Right remain screen-horizontal and
Forward/Back remain viewer-away/viewer-toward. Live 4D retains exact
`B + Q(L.local_yaw)` semantics. These adapters share one effective mapping
snapshot with input dispatch, held-input repetition, HUD guidance, and gizmo
labels/directions. Absolute translation bypasses presentation remapping, and
pitch never promotes gravity axis Y into ordinary movement.

The Live-4D app owns presentation lifecycle orchestration. Entry, new/random
launch, Restart Game, and Reset View restore ephemeral `B/L/V/P` defaults and
recompute anchors, bounds, and fit reference. `B` and `L` turns never move the
camera: the renderer sizes the slices to the camera's fitted area instead, so
every slice and its label stays visible. Reset View is presentation-only;
Restart Game alone crosses the existing native reset boundary for the frozen
setup. Basis-only reset preserves `L` and framing. Setup/menu exit and mode
transition synchronously detach renderer-owned nodes and clear derived fit,
reflection, focus, zoom, projection override, and interpolation state before
another mode can render. None of these ephemeral fields enters settings,
setup, native snapshots/hashes, or replay identity.

This ownership may remap presentation movement intents into existing canonical
native commands. It must not independently decide movement legality or mutate
canonical board coordinates, gravity, topology, collision, scoring, snapshot,
hash, replay, or persistence semantics. Camera orientation and replay
presentation remain separate from the live 4D basis. Slice-local orientation,
layout anchors, and outer camera framing are independent presentation
responsibilities; an anchor is never a local basis vector or gameplay axis.

The Stage 54D-2 ghost consumes only the observational native landing result
defined by `docs/architecture/ghost_piece.md`. Godot may cache, project, hide,
and style those canonical cells, but it must not calculate drop distance,
collision, or landing legality. Basis and camera changes remap cached
presentation data and do not invoke native gameplay semantics.

The Stage 54D-3 Hold boundary is defined by
`docs/architecture/authoritative_hold.md` and established as `AE-0055`.
Native live sessions exclusively own held identity, lifecycle availability,
queue/RNG and canonical-spawn consequences, snapshots, and hashes. Godot owns
the edge-triggered `C` input and HOLD presentation over read-only GDExtension
queries, reusing the NEXT thumbnail model/renderer. Godot must not keep a
parallel Hold state machine or derive legality from presentation state.

Tweakable Godot presentation configuration follows
`docs/architecture/presentation_parameter_contract.md`. The checked-in shell
settings registry owns parameter IDs, types, defaults, ranges/options, exactly
one semantic owner, persistence eligibility, accessibility classification, and
runtime applicability. The semantic palette remains the colour-role owner. A
detached versioned `PresentationProfile` composes validated registry values and
enters the product through one bounded application seam; renderers consume it
without reading user storage or maintaining duplicate registered defaults.
Presentation profiles never contain current view/basis state and cannot reach
canonical setup, native state, gameplay snapshots, traces, replays, or hashes.

The live developer/designer workflow follows
`docs/architecture/live_presentation_designer.md`. Its UI is generated from
the same registry, edits detached B and captured A profiles, and previews only
through the bounded app apply seam. It has no settings writer and no direct
renderer, camera, HUD, geometry, or gameplay mutation path. Full mode owns
interactive input; compact/hidden modes release gameplay keys while the
remaining GUI hit area blocks pointer pass-through. Board, NEXT, established
HOLD (`AE-0055`), basis, helper, and status viewability are shell-layout
acceptance properties, not new semantic owners or visibility parameters.

### AI (`src/tet4d/ai/playbot`)

Owns:

1. Playbot controller/planners/dry-run tooling.
2. AI-specific types and policy interpretation.

AI may import engine modules directly. It must not be re-exported back through
`tet4d.engine` in ways that recreate reverse ownership.

### Replay (`src/tet4d/replay`)

Owns replay schema and playback helpers. Replay stays outside engine core and may
consume engine state/config types as needed.

### Tools (`tools/*`)

Own governance, benchmark, and stability checks. Tools should prefer stable
engine-owned helpers, but direct engine or UI imports are acceptable when they
measure UI-specific behavior or when they remove wrapper duplication without
creating reverse dependencies.

The generic `tools/workspace_governance/` pack owns only schemas, composition,
diagnostics, pack identity, and environment inspection. Tet4D project facts and
human semantic ownership remain outside the pack as defined by
`docs/architecture/workspace_governance_v0_1.md`.

## Configuration and data boundary

The binding data/code and schema-independence rule is in
[`CONFIG_AND_GENERATED_DATA.md`](governance/CONFIG_AND_GENERATED_DATA.md#constants).
The following contract defines its application. Pure deterministic core code
receives validated values rather than adding file I/O or reverse dependencies.

Separate declarative configuration and domain data from executable code. Every
configuration domain must have one named semantic owner, a documented schema
and validated consumption boundary. Design data and schemas independently of the
implementation language, engine, directory layout and consumer lifecycle
wherever their semantics permit. Engine-specific settings remain legitimate
but must still be separated from executable logic where practical. Do not
externalize algorithms or true invariants merely to create configuration.

- Define piece geometry, set membership/order, topology, tunable gameplay rules,
  presentation parameters and other declarative data at their canonical data
  owner. Consumers must not maintain handwritten copies, including local
  constants, defaults or parallel tables that encode the same fact.
- Load validated data through existing narrow adapters or generate deterministic
  typed artifacts at build time. Generated C++ tables and Godot Resources are
  legitimate representations; neither becomes a second authority. A shipped
  Godot game must not need a Python game installation to consume shared data.
- Keep schemas as owner-defined contracts, not serialized Python/C++/GDScript
  object layouts where avoidable. Platform- or engine-specific fields require
  distinct semantics, not duplicated owners. Validate types, units, bounds,
  identities, references and applicability as appropriate to the domain.
- Retain or evolve existing data and schemas on merit. Do not maintain a
  compatibility schema, loader or mirror solely because Python used it first.
  Record actual compatibility consumers and the retirement condition. Retiring
  a frontend never implicitly transfers its inherited semantic authority or
  retires a replay, research or reference contract; apply the existing authority
  and compatibility procedures before any such change.
- Every new configuration field must have a real consumer or an explicit,
  bounded planned activation with an owner and retirement/review condition.
  Remove obsolete fields and adapters when their last required use ends.

**Review and verification:** reject new unowned or duplicated declarative data,
undeclared schema changes and gratuitous compatibility layers. An exception must
name the owner, affected sites, rationale, boundary evidence and review/removal
condition. Existing debt is recorded in `docs/BACKLOG.md`; do not enlarge it.
Check schema validation (including invalid inputs), consumer agreement, stale
output detection and compatibility where applicable. Extend existing targeted
validators with negative controls when migrating a domain; do not claim that
literal scanners or advisory checks establish complete semantic compliance.
Review of ownership, independence and proportionality remains mandatory.

The target for static piece geometry and set membership is one versioned data
catalog, with runtime-specific supported-set exposure and presentation metadata
kept distinct. Existing Python and native implementations are not yet unified;
see the programme's post-0.10.0 configuration work. Do not treat this target as
an authority transfer, completed migration, or a requirement to keep the Python
frontend alive. Preserve the existing authority map and compatibility contracts
until an explicit, evidenced change retires or transfers them.

## Semantic Boundary Validation

Identity-bearing replay, trace/hash, gameplay-configuration, derived-cache,
and topology-persistence inputs follow one dependency pattern:

```text
external, persisted, cached, or decoded representation
    -> source-owned adapter and representation validation
    -> strict Python runtime/domain object
    -> canonical gameplay, replay, trace, hash, or topology behavior
```

Conversion is permitted only after the owning boundary has validated the
representation. Exact decoded-JSON integers require built-in `int` and reject
booleans. Internal semantic integers may accept `numbers.Integral`, excluding
booleans, before normalization. Boolean fields require built-in `bool`, and
strings must be validated before trimming or enum normalization.

Replay owns strict current-format decoding and explicitly named migrations;
current malformed data cannot be routed through a legacy adapter. Gameplay
configuration constructors own strict semantic values, while UI and CLI text
parsing remains in their adapters. Trace/hash helpers own the allowed
deterministic JSON value domain and must reject incidental object
representations. Derived movement/playability caches own no semantic
authority: incompatible or malformed entries are discarded and authoritative
topology inputs rebuild them. Distinct topology stores may retain their source
format only through named adapters that ultimately construct strict Python
topology domain state.

Persistent movement-graph cache identity commits the cache schema, graph
algorithm, dimensions, and complete topology-profile signature. An adjacent
digest binds the exact cache document bytes. Normal cold reads validate those
identities, declared counts, canonical coordinates and moves, references,
traversal structure, and the complete boundary surface against the
authoritative resolver; they do not construct or compare the complete
authoritative graph. Any mismatch is a silent derived-data miss, after which
the caller builds once from authoritative inputs and may replace each cache
artifact atomically; an interrupted document/digest pair is therefore only a
future miss. Full graph comparison is reserved for tests or explicit
diagnostics, not production cache acceptance. This correctness boundary makes
no cold-start throughput claim: cache-performance redesign remains deferred
until C++ movement-graph authority and representation are designed, or
realistic product setup/topology-transition latency crosses the RDS review
signal.

The active topology-profile store distinguishes missing, valid, and invalid
documents. Read-only consumers may use a default recovery view for missing or
invalid storage, but that view carries no mutation authority. Ordinary saves
create missing storage, update a freshly validated document while preserving
unrelated slots, and refuse invalid existing storage before writing. A content
snapshot is rechecked immediately before the atomic document replacement so a
load/write race becomes a typed save failure. Destructive backup and
reinitialization, if ever needed, requires a separately named recovery
operation; ordinary save never performs it implicitly.

Shared scalar representation rules are reused where semantics are identical.
Domain invariants remain authoritative in domain constructors. Source-format,
diagnostic, fallback, cache, and file-mutation policy remains local to the
owning adapter.

## Package Placement Rules

1. Pure deterministic logic goes in `src/tet4d/engine/core/`.
2. Non-core gameplay/runtime logic goes in `src/tet4d/engine/`.
3. `pygame` adapters go in `src/tet4d/ui/pygame/`.
4. Playbot code goes in `src/tet4d/ai/playbot/`.
5. CLI entrypoints stay in `cli/` and should be thin shims over package code.
6. New wrappers are justified only when they reduce duplication or preserve a
   stable public engine-owned contract.

## Current Canonical Owners

1. Piece-local transform math: `src/tet4d/engine/core/piece_transform.py`
2. Rotation-kick candidate and resolution logic: `src/tet4d/engine/core/rotation_kicks.py`
3. Shared lock/spawn/drop lifecycle: `src/tet4d/engine/core/rules/lifecycle.py`
4. Shared lock-and-analysis orchestration: `src/tet4d/engine/gameplay/lock_flow.py`
5. Engine gameplay convenience exports and legality query surface:
   `src/tet4d/engine/gameplay/api.py`
6. Runtime-owned keybinding storage: `src/tet4d/engine/runtime/keybinding_store.py`
7. Runtime-owned keybinding mutable state: `src/tet4d/engine/runtime/keybinding_runtime_state.py`
8. Engine runtime convenience exports: `src/tet4d/engine/runtime/api.py`
9. Engine tutorial convenience exports: `src/tet4d/engine/tutorial/api.py`
10. 2D orchestration frontend: `src/tet4d/ui/pygame/front2d_game.py`
11. 2D setup/menu owner: `src/tet4d/ui/pygame/front2d_setup.py`
12. 2D runtime loop orchestration owner: `src/tet4d/ui/pygame/front2d_loop.py`
13. 2D runtime session/state owner: `src/tet4d/ui/pygame/front2d_session.py`
14. 2D per-frame/update owner: `src/tet4d/ui/pygame/front2d_frame.py`
15. 2D results/leaderboard owner: `src/tet4d/ui/pygame/front2d_results.py`
16. Shared setup-menu runner: `src/tet4d/ui/pygame/menu/setup_menu_runner.py`
17. ND setup/menu/config owner: `src/tet4d/ui/pygame/frontend_nd_setup.py`
18. ND state-construction owner: `src/tet4d/ui/pygame/frontend_nd_state.py`
19. ND gameplay/input owner: `src/tet4d/ui/pygame/frontend_nd_input.py`
20. Settings-hub model owner: `src/tet4d/ui/pygame/launch/settings_hub_model.py`
21. Settings-hub actions owner: `src/tet4d/ui/pygame/launch/settings_hub_actions.py`
22. Settings-hub orchestration/view owner: `src/tet4d/ui/pygame/launch/launcher_settings.py`
23. 3D render adapter: `src/tet4d/ui/pygame/front3d_render.py`
24. 4D render adapter: `src/tet4d/ui/pygame/front4d_render.py`
25. Shared tutorial runtime UI helpers: `src/tet4d/ui/pygame/runtime_ui/`
26. Mapped piece-pose legality and atomic conditional commit:
    `src/tet4d/engine/core/rules/piece_placement.py`

## Enforcement

Architecture is enforced by both hard boundary checks and metrics.

### Hard checks

1. `scripts/check_architecture_boundaries.sh`
   - engine must not import `pygame`
   - engine must not import `tet4d.ui`
   - engine must not import `tet4d.ai`
   - engine must not import `tet4d.replay`
   - engine must not import `tools`
2. `scripts/check_engine_core_purity.sh`
   - strict `engine/core` purity gate

### Metric budgets

1. `scripts/arch_metrics.py`
2. `tools/governance/architecture_metric_budget.py`

Current non-negotiable zero budgets:

1. `engine_core_purity.violation_count = 0`
2. `deep_imports.engine_core_to_engine_non_core_imports.count = 0`
3. `deep_imports.engine_to_ui_non_api.count = 0`
4. `deep_imports.engine_to_ai_non_api.count = 0`
5. `migration_debt_signals.pygame_imports_non_test.count = 0`

Upper-layer direct imports into engine are tracked but are not boundary
violations under the current architecture.

## Refactor Policy

1. Prefer deletion over new wrappers.
2. Prefer moving ownership to the real package rather than preserving a stale
   transitional location.
3. If a wrapper remains, document why it still exists.
4. Update docs and architecture gates in the same batch as code movement.
5. Keep `CURRENT_STATE.md` and `docs/PROJECT_STRUCTURE.md` synchronized
   through `tools/governance/generate_maintenance_docs.py`, keep the live
   hotspot/thin-wrapper drift checks green through
   `tools/governance/check_drift_protection.py`, and keep `docs/BACKLOG.md`
   updated manually whenever ownership changes.

## Acceptance Criteria For Architecture Batches

1. `tet4d.engine` has no reverse imports into `tet4d.ui` or `tet4d.ai`.
2. Moved UI code is owned by `src/tet4d/ui/pygame/`, not mirrored in `engine`.
3. Moved AI code is owned by `src/tet4d/ai/playbot/`, not mirrored in `engine`.
4. Architecture scripts and metric budgets match the implemented rule set.
5. `CODEX_MODE=1 ./scripts/verify.sh` passes.
