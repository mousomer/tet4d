# Professional Godot Game Programme

Role: authority  
Status: active  
Source of truth: this file for product priorities, phase sequencing, and
completion gates  
Supersedes: none  
Last updated: 2026-12-15

## Post-0.10.0 delivery checkpoint

The [delivery manifest](post_010_delivery_manifest.json) sequences the
Game-first integration and independent audio review. Use the
[acceptance ledger](game_designer_acceptance.md) before selecting further
Designer capabilities or a replacement cockpit. Record decisions in
docs/BACKLOG.md. This checkpoint preserves the long-term programme below.

### Configuration independence and static piece catalog debt

Within the post-0.10.0 technical-debt stage, after the P0 structural integration
and before new piece-set features, implement the architecture configuration/data
boundary under
`docs/governance/CONFIG_AND_GENERATED_DATA.md` (Constants).
This work is data/code separation, not a Python-to-Godot migration mandate.
The Python game may later retire; the data's identity and schema must not depend
on it. Python reference/replay/research consumers continue only as required by
explicit authority and compatibility decisions.

Start with the static piece catalog. `config/gameplay/piece_sets_nd.json` already
owns inherited ND definitions; `pieces2d.py` and native `plain_piece_catalog.cpp`
contain handwritten data, while Godot `game_setup_spec.gd` lists supported sets.
Inventory actual consumers and choose a minimal language-independent schema;
retain the existing schema if suitable. Externalize classic 2D and remove native
static-definition duplication using the existing deterministic generation pattern
(`tools/codegen/generate_debug_blocks.py`), or an equivalent justified adapter.
Read supported-set identity from the actual runtime capability owner; keep UI
labels/presentation separate. Do not add a second editable catalog.

Acceptance: preserve the currently supported set IDs, membership, order, local
coordinates (including otherwise unusual shapes), colour IDs, embedding, seed
sequences, spawn/extent checks and replay/trace identity. Validate malformed
catalog data, unsupported sets and stale generated artifacts; compare against
independently retained approved fixtures and verify actual consumers. Keep the
packaged product independent of a Python game installation. Record existing
compatibility consumers and any retired adapters. No implicit gameplay redesign,
new piece family activation, random-generator parity or authority transfer.
Apply the same ownership rule incrementally to other domains as their debt is
reviewed; no wholesale schema conversion or speculative compatibility framework.

## 1. Purpose

This document defines the active long-term product programme for Tet4D.

Its original first goal was delivery of a professional bounded 2D/3D/4D
Godot game. That goal passed `PROFESSIONAL_CORE_GAME_READY` in Stage 54G.

The next overriding goal is:

> Enable users to practise and acquire four-dimensional spatial competence,
> and evaluate that learning with controlled, reproducible measurements,
> while preserving the completed professional game as the foundation.

A successful game session is not itself evidence of transferable 4D spatial
intuition. The research programme must distinguish interface familiarity,
memorised sequences, task-specific skill, and transfer to unfamiliar 4D problems.

Long-term ambitions remain first-class topology games, a full topology
laboratory, challenge campaigns, physics simulation, and professional
distribution. They do not block the first learning experiment.

This document owns:

- programme priority and stage order;
- the boundary between the professional core game and later extensions;
- phase-completion gates;
- implementation-stage dependencies;
- the programme-level authority direction for inherited and genuinely new
  capabilities.

It does not own:

- durable feature behaviour, which belongs in `docs/rds/*`;
- architecture law, which belongs in `docs/ARCHITECTURE_CONTRACT.md`;
- current subsystem ownership, which belongs in
  `docs/architecture/authority_map.md`;
- authority transfer and establishment procedure, which belongs in
  `docs/architecture/authority_transfer_protocol.md`;
- topology-playground invariants, which belong in
  `docs/architecture/topology_playground_current_authority.md`;
- current execution state, which belongs in `CURRENT_STATE.md` and
  `docs/BACKLOG.md`;
- completed implementation evidence, which belongs in architecture records and
  history.

When a programme stage changes durable product behaviour, the owning RDS and
relevant authority records must be updated in the same implementation slice.

The repository-wide product/platform plan is the controlled
`product_platform_contract` in `config/project/policy_pack.json`, with human
semantics in `docs/rds/RDS_PACKAGING.md`. Programme sequencing and current
implementation gaps may not add or remove its target cells implicitly.

## 2. First Product Gate

The first major gate is:

```text
PROFESSIONAL_CORE_GAME_READY
```

Tet4D passed this gate during Stage 54G; the accepted result remains
`PROFESSIONAL_CORE_GAME_READY: YES`. The completed gate is not reopened by
the new research priorities. Outstanding Stage 56H/58C and cockpit defects are
bounded follow-up work, not evidence that the historical gate never passed.

For the design branch, the owner decision of 2026-12-06 makes
`graphical_language_adoption.md` the controlling design implementation
sequence. Review legacy cockpit requirements before reuse. Both current A/B
layouts are approved for this stage; the old 190/200 comparison is superseded.
Approved baseline gameplay audio, completion and endgame effects belong to
that plan's P5 under UI review (programme P2), not research P5 or deferred
programme P10. Other broad audio/platform features remain subject to P10.
No change to research priority, platform matrix or historical gate acceptance.

The new research-readiness gates in Phases II-IV are additional gates, not
retroactive replacements for the professional-core gate.

Passing the gate means that the 4D game is not merely technically functional.
It is:

- understandable;
- configurable;
- reliable;
- visually coherent;
- responsive;
- enjoyable as a game;
- distributable;
- ready for further professional gameplay features.

The core product must:

1. provide polished 2D, 3D, and 4D play;
2. make 4D state legible rather than merely correct;
3. support direct per-axis board configuration;
4. distinguish piece rotation, camera movement, slice navigation, and 4D
   presentation-basis rotation;
5. provide a modern gameplay baseline including next-piece preview, ghost
   piece, and Hold;
6. have coherent setup, controls, menus, persistence, accessibility, display,
   performance, and packaging;
7. expose stable integration boundaries for later modes.

## 3. Product Structure

Tet4D does not have one mandatory linear progression.

It varies along four independent product axes:

| Axis | Options |
| --- | --- |
| Dimension | 2D, 3D, 4D |
| Board geometry | Validated size on every active axis |
| Topology | Bounded, strip, Möbius, and later richer spaces |
| Activity | Play, Explore, Challenge, Simulate |

This supports several player paths.

### Dimensional path

```text
2D bounded
-> 3D bounded
-> 4D bounded
```

### Topological path

```text
2D bounded
-> 2D strip
-> 2D Möbius strip
-> higher-dimensional topology
```

### Spatial-learning path

```text
contextual help and baseline assessment
-> free 3D/4D manipulation in Explorer
-> post-practice and held-out transfer assessment
-> optional spatial challenges and campaigns
-> delayed retention assessment
```

An optional deferred teaching view may show one authoritative 3D game as
labelled 2D slices, using the same paused state in volume and slice views to
explain the later 4D-to-3D-slice presentation. A slice is a cross-section; a
whole-board projection can contain overlapping cells. Preserve native gameplay
and full-board clearing rules. Axis/navigation choices, product contracts and
human acceptance must be established before implementation; this concept does
not block the initial study or authorize runtime changes. Whole-box projection
work stays with the current graphical-language adoption plan on `design`.

### Simulation path

```text
game or constructed state
-> final state
-> explosion or physics simulation
-> inspect, replay, or continue experimenting
```

Engineering phases may be sequential. The final product must not force every
player through one conceptual ladder.

## 4. Programme Principles

### 4.1 Product value before migration volume

Implementation priority is determined by player value, product completeness,
and measured performance.

C++ migration is not itself a product milestone.

### 4.2 New capability before repeated verification

Do not create a stage merely to re-prove lifecycle, governance, or parity
behaviour already covered by existing regression suites.

A stage must provide at least one of:

- a new user-facing capability;
- correction of an observed user-facing defect;
- removal of a demonstrated product blocker;
- an explicit bounded authority change with measurable benefit.

Regression verification remains mandatory, but is not itself a product stage.

### 4.3 Four-dimensional comprehension is gameplay

A mathematically correct state is insufficient when the player cannot read it.

The product must keep distinct:

- object position;
- object orientation;
- camera orientation;
- visible 3D basis;
- current slice axis;
- active slice;
- slice navigation;
- 4D presentation-basis rotation.

Landing preview, queue visibility, slice-aware previews, and readable basis
feedback are therefore gameplay requirements rather than optional decoration.

### 4.4 Presets are shortcuts, not restrictions

Presets should populate supported configuration values. They must not remain
the only permitted board shapes where the runtime supports a validated range.

### 4.5 Topology is independent of dimension

Topology is not simply an advanced feature after 4D. Two-dimensional bounded,
strip, and Möbius games are independently meaningful.

The professional bounded game is already accepted and the bounded Godot
spatial-practice Explorer MVP exists. The forward Explorer now includes 2D and
non-bounded topology presets plus a secondary visual topology builder under
`docs/rds/RDS_EXPLORER_TOPOLOGIES.md`. This is a product requirement and
planned native authority transfer, not a claim that non-bounded Godot transport
or the transfer is implemented. First-class topological **games** remain later;
historical Python tools and compatibility data persist during migration.

### 4.6 Exploration is a learning mode

The forward Explorer topology programme is 2D-first for comprehension:
select a preset in the existing Explorer, construct mappings visually in its
secondary builder, and experience non-rigid cellwise transport subject to exact
conservation/injectivity/inverse/atomicity guarantees. Python's inherited
Explorer behavior cannot overrule this RDS; transferring native deterministic
ownership requires the authority-transfer protocol. The builder does not
replace the existing Explorer, and it does not inherit the frozen Python
Topology Playground shell.

The Explorer is not only an editor or diagnostic surface. It is a free-practice
environment for movement, object rotation, camera rotation, re-slicing,
inspection, resetting, and repetition without game pressure.

### 4.7 Challenges are the main curriculum

Contextual prompts remain useful, but the principal tutorial system should ask
the player to solve spatial and gameplay problems.

Examples include:

- reaching a coordinate;
- matching a target orientation;
- selecting a useful slicing direction;
- fitting a piece into a cavity;
- clearing a line, plane, or hyperplane with a constrained sequence;
- using a topology seam deliberately.

## 5. Current Foundation

The project already has:

- the accepted professional bounded Godot core, with later readability and
  cockpit corrections tracked separately in `docs/BACKLOG.md`;
- bounded 2D, 3D, and 4D live play;
- deterministic state transitions;
- multiple piece sets;
- fixed-seed and random sessions;
- initial speed setup;
- restart and new-random-game behaviour;
- curated board presets;
- adaptive 4D slice layout;
- Godot settings, display, and accessibility infrastructure;
- strict topology contracts and native transport;
- a Python topology Editor/Sandbox/Play model;
- an existing explosion simulator and deterministic traces.

Stage 54A is complete, human accepted, and merged. It established:

- Ctrl-only soft drop;
- left-drag camera rotation;
- right-drag camera translation;
- ordinary wheel zoom;
- shared runtime/helper input authority;
- cockpit-panel ownership for interactive controls;
- clearer button/helper distinction;
- rear-face W labels;
- restrained active-slice framing.

Further visual defects are handled through later evidence-driven playability
review rather than reopening Stage 54A.

## 6. Phase I — Professional Core Game

Status: complete — `PROFESSIONAL_CORE_GAME_READY: YES` at Stage 54G.
Current priority: bounded follow-up corrections under P0; Explorer and research
sequencing follows section 15.

#### Programme-planning lenses

Use the following lenses to decompose programme work and identify the concern
that a stage addresses: deterministic gameplay, 4D representation, input
semantics, product information architecture, visual system, and product
acceptance. They are descriptive programme-planning vocabulary only; they do
not define Codex routing or task classification.

The current descriptive mapping is: 54D-3, deterministic gameplay; 54E-1/2,
4D representation and input semantics; 54E-3, product information
architecture; 54E-4/5, visual system and product information architecture;
and 54F, product acceptance.

### Stage 54A — Control and cockpit coherence

Status: complete and merged

Do not reopen the settled functional scope unless later visible-GUI review
identifies a concrete defect.

### Stage 54B — Complete custom board configuration

Objective:

Allow direct editing of every active board axis inside one validated product
envelope.

#### Fields

| Mode | Editable axes |
| --- | --- |
| 2D | X, Y |
| 3D | X, Y, Z |
| 4D | X, Y, Z, W |

Each active axis must provide:

- direct integer entry;
- increment/decrement controls;
- visible minimum and maximum;
- validation feedback;
- canonical default;
- persistence of the last valid setup;
- compatibility validation with the selected piece set;
- safe rejection of unsupported combinations.

Presets remain available:

```text
select preset
-> preset fills axis fields
-> edit any axis
-> launch validated custom game
```

#### Shared board-extent interface

One board-extent contract owns:

- product minima and maxima;
- topology input;
- piece-set compatibility;
- canonical spawn viability;
- setup and persistence validation;
- native construction limits;
- structured validation results;
- focused tests.

The selected topology is an explicit validation input. The contract must forbid
independent topology-blind hard-coded minima in Godot, native session builders,
or persistence adapters.

Phase I implements the complete bounded-board rule through this interface.
Strip and Möbius minimum-extent and seam-safety rules activate in Stage 55A
through the same interface. Later topology stages may add rules without
replacing the setup-validation architecture.

Unsupported configurations must be rejected before session construction. Do
not silently clamp an invalid request into a semantically different board.

#### Reset and lifecycle semantics

Provide separate actions:

- `Reset Sizes`: restore canonical dimensions for the selected mode;
- `Reset Setup`: restore all setup fields for the selected mode.

An active game is never resized.

- `Restart Game` reconstructs the frozen current setup.
- `Change Setup` leaves the session before another setup is constructed.

#### Implementation slices

##### Stage 54B-1 — Shared board-extent contract

Status: complete — established by `AE-0054` and integrated on `master` through
PR #63 at `c93dcc8cfa93857d514a14b925002efc4404b007`.

The topology-aware validation interface and complete bounded rule are now
implemented through `contracts/board_extent_contract_v1.json`, including:

- minima and maxima;
- piece-set compatibility;
- spawn viability;
- native construction limits;
- structured errors;
- persistence validation;
- focused native and contract tests.

It preserves the existing persistence versions and deterministic gameplay
identity. It does not implement direct size-entry UI or topology seam rules.

##### Stage 54B-2 — Godot setup and persistence

Status: complete and integrated on `master` through PR #63 at
`c93dcc8cfa93857d514a14b925002efc4404b007`.

Implement:

- editable X/Y/Z/W fields;
- increment/decrement controls;
- presets that populate editable fields;
- validation feedback;
- `Reset Sizes` and `Reset Setup`;
- last-valid-setup persistence;
- frozen-session restart semantics;
- visible-GUI acceptance.

Stage 49 and Stage 50 remain accurate records of their curated-preset scope.
Stage 54B extends the current product boundary rather than rewriting those
records.

### Stage 54C — Game-safe 4D slice-basis rotations

Status: complete and integrated on `master` through PR #63 at
`c93dcc8cfa93857d514a14b925002efc4404b007`.

Objective:

Allow the player to change the 3D slicing through which the 4D game board is
displayed while preserving the visible meaning of gravity.

#### Distinct operations

The live 4D game distinguishes:

1. **Piece rotation** — changes active-piece orientation.
2. **3D camera movement** — changes the viewpoint within the visible volume.
3. **Slice navigation** — moves along the current slice axis.
4. **Slice-basis rotation** — exchanges the slice axis with a visible
   non-gravity axis and reconstructs the slice stack.

These require separate actions, labels, helpers, and feedback.

#### Gravity invariant

```text
Y = gravity axis
```

Y remains visible and retains a stable downward presentation during live play.
The game does not exchange Y with the current slice axis.

#### Canonical basis and actions

Initial basis:

```text
Visible: X Y Z
Slices: W
```

Initial exact quarter-turns:

```text
XW +90°
XW -90°
ZW +90°
ZW -90°
```

After a basis change, the current slice axis may exchange with either visible
non-gravity axis. Both directions are supported.

#### Required update

A basis turn updates:

- visible-axis basis;
- slice axis;
- slice membership and ordering;
- labels and active-slice identity;
- basis indicator;
- grid and cell presentation;
- active and locked-piece presentation;
- framing and helper presentation.

It does not alter:

- semantic board coordinates;
- active-piece coordinates;
- gravity;
- movement or piece-rotation legality;
- scoring;
- topology;
- deterministic gameplay state.

The transition may animate between two exact states. Animation is presentation,
not semantic interpolation.

#### Focused instruction

Stage 54C includes a small instructional sequence without prematurely building
the complete challenge framework:

1. rotate the basis and observe that the object does not change;
2. choose a slicing direction that makes a piece easier to understand;
3. find a marked coordinate by re-slicing and navigating;
4. match a target visible/slice basis;
5. re-slice to inspect a difficult placement.

The lesson data should be reusable by the later challenge runner.

#### Implementation slices

1. exact basis-state and transform contract;
2. Godot controls and basis indicators;
3. slice reconstruction and presentation;
4. focused instructional sequence;
5. manual 4D comprehension review.

The exact contract is
`docs/architecture/game_safe_4d_slice_basis.md`. Godot owns this presentation
capability under the existing authority-map grant; native gameplay, topology,
snapshot/hash/replay identity, configuration, and persistence authority are
unchanged. Completion evidence covers exact group laws, exhaustive coordinate
bijection, asymmetric and W=1 layouts, basis-aware input and HUD behavior,
replay isolation, deterministic invariance, and visible GUI review.

### Stage 54D — Modern gameplay baseline

Objective:

Complete the minimum modern gameplay baseline across 2D, 3D, and 4D through
three ordered sub-slices:

```text
54D-1 Next-piece preview
-> 54D-2 Ghost piece
-> 54D-3 Hold
```

This order is load-bearing. Queue visibility and a shared piece-preview
component make Hold an informed strategic choice rather than a blind swap.

#### Stage 54D-1 — Next-piece preview

Status: complete and integrated on `master` through PR #63 at
`c93dcc8cfa93857d514a14b925002efc4404b007`.

Display exactly one authoritative next piece in live 2D, 3D, and 4D play.

The slice must:

- consume the existing next-piece value without changing queue semantics;
- provide a shared piece-thumbnail presentation used later by `HOLD`;
- support readable 2D and 3D previews;
- provide a compact slice-decomposed 4D preview;
- compose with supported viewport and accessibility settings.

Initial scope excludes:

- multiple visible queue entries;
- configurable preview depth;
- randomizer-history presentation.

Authority boundary:

- queue state remains owned by the current deterministic gameplay authority;
- Godot owns the live preview presentation;
- no snapshot, hash, replay, trace, or randomizer semantics change.

#### Stage 54D-2 — Ghost piece

Implementation status: complete and integrated on `master` through PR #63 at
`c93dcc8cfa93857d514a14b925002efc4404b007`, with native/Godot conformance
and a corrective presentation pass for grid/ghost readability, locked-cell
opacity, and exact XW/ZW/ZX view rotations.
Developer/user visual review accepted the Stage 54D-2 Ghost/board presentation;
integrated professional playability acceptance remains part of Stage 54F.

The accepted fixed dense-4D calibration artifact,
`tet4d-wireframe-grid-canonical-after.png` (SHA-256
`76c0d8ae3eaf25b047516768044b66e3599c140969739838c222a8c55fae49e1`),
confirms that the bright frame identifies only the active slice, ordinary
wireframes preserve every board volume, and the continuously visible internal
grid remains subordinate. This is Stage 54D-2 visual evidence, not Stage 54F
integrated playability acceptance.

Display the exact destination produced by the authoritative hard-drop
semantics.

The ghost must:

- use the same legality and landing result as hard drop;
- appear at every destination cell;
- appear in every affected 4D slice;
- remain distinct from active and locked cells;
- remain readable against the grid and accessibility composition;
- support `Ghost: On / Off`, default `On`.

Godot must not calculate collision, drop distance, topology traversal, or
landing legality independently. If no suitable query exists, add a bounded
read-only landing query over inherited hard-drop semantics.

The landing query does not transfer authority and must not create a second drop
algorithm.

Ghost state is presentation-only and must not enter:

- gameplay snapshots;
- state hashes;
- replay identity;
- scoring;
- collision;
- lock state.

Use the existing `ghost.enabled` capability vocabulary unless the owning RDS
explicitly replaces it.

#### Stage 54D-3 — Hold

Status: COMPLETE / DETERMINISTIC AUTHORITY ESTABLISHED / HUMAN VISIBLE
ACCEPTED under `AE-0055`. Hold does not require Stage 54E-2.

Add one-slot Hold after next-piece and ghost presentation are accepted. Its
only presentation dependency is the shared piece thumbnail already delivered
by Stage 54D-1. Hold changes deterministic gameplay state and must not be
absorbed into the presentation-architecture refactor.

A successful Hold action:

- stores the active piece when the slot is empty and activates the next queued
  piece;
- swaps active and held pieces when the slot is occupied;
- becomes unavailable until the resulting active piece locks;
- respawns the incoming piece at canonical spawn position and orientation;
- does not preserve the outgoing piece pose;
- does not rewind or reshuffle the queue;
- does not consume a queue entry during an occupied-slot swap.

Failure to spawn the incoming piece uses normal game-over policy.

Hold stores piece identity, not:

- position;
- active slice;
- orientation;
- camera state;
- view basis;
- presentation layout.

Ordinary setup may expose:

```text
Hold: On / Off
```

The modern standard game defaults to `On`. Initial support is exactly one slot.
The `HOLD` preview reuses the Stage 54D-1 thumbnail presentation.

Hold changes deterministic state. Its implementation slice must define:

- Hold state owner;
- queue-transition owner;
- held-piece and availability snapshot fields;
- state-hash inclusion;
- replay and trace schema behaviour;
- old-replay compatibility;
- restart semantics;
- failed-spawn policy;
- safe failure or fallback;
- conformance evidence;
- authority-map update.

The completed implementation and evidence are normative in
`docs/architecture/authoritative_hold.md`. Native owns deterministic Hold;
Godot owns its edge-triggered `C` affordance and shared-thumbnail presentation.
The fixed trace/replay schema remains unchanged and historical fixtures retain
their results.

### Stage 54E — 4D Presentation & Interaction Architecture

Objective:

Establish a deliberate presentation and interaction architecture for live 4D
play before changing the existing runtime. The current presentation conflates
three concepts that must become explicit and separately owned:

1. exact 4D `BasisState` rotation;
2. slice-local 3D camera orientation: how the volume inside every individual
   slice is viewed;
3. slice-set/layout transformation: how the collection of slice volumes is
   arranged and viewed as a collection.

The slice sequence is a presentation-layout coordinate. It is not the local X
axis of each 3D slice.

#### Stage 54E-1 — Presentation-space architecture/design

Status: complete — human accepted.

The accepted contract is
`docs/architecture/4d_presentation_interaction_architecture.md`. It adopts
Option A, records the `DEFECTIVE` combined-camera-yaw verdict, accepts normal
gameplay roll removal while preserving Explorer/free-inspection roll, and
accepts the constrained pitch-depth-preservation policy. No runtime
implementation is part of the acceptance record.

54E-1 completes only when its accepted design provides all of the following:

1. precise definitions of exact 4D `BasisState` space, slice-local 3D
   camera/view space, and slice-set/layout space, including the coordinate
   frame each acts in and what it may change;
2. one explicit transform-composition model/order that distinguishes canonical
   gameplay coordinates, exact 4D basis mapping, per-slice local 3D
   presentation, slice anchor/layout placement, and final camera/view
   transformation;
3. an owner for every resulting presentation state, explicitly distinct from
   deterministic gameplay state, topology state, snapshots, hashes, and replay
   identity, with any new authority boundary following the established protocol;
4. persistence and lifecycle decisions for every presentation-space state:
   ephemeral interaction, reset-view, game/session-local, persisted
   presentation preference, setup state, or deliberately non-persistent, with
   behaviour defined for new game, restart game, change setup, reset view, and
   application restart;
5. scene-graph consequences that state where per-slice local orientation,
   slice layout/anchors, and outer viewing-camera transforms belong and must
   not belong;
6. an audit of `ControlFrameMapping`, `CameraRig.control_frame_yaw()`, exact
   `SliceBasis4D` state, slice anchor/layout generation, and the live input
   resolver construction. The audit must issue a definite `CONFORMING` or
   `DEFECTIVE` verdict, with architectural reasoning that decides whether the
   yaw used by the resolver is the required slice-local 3D orientation or
   incorrectly includes slice-set/layout viewing transformation;
7. these architecture invariants:
   - a slice-local 3D Y rotation changes the internal X/Z view identically in
     every slice while leaving slice anchors and slice ordering unchanged;
   - a slice-layout transformation changes slice anchors/layout without
     changing the local 3D coordinate frame inside each slice;
8. a verification design explaining how those invariants become executable
   regression coverage in 54E-2, without deliberately committing failing
   current tests; and
9. a bounded 54E-2 implementation plan: affected Godot components, proposed
   state owners, scene-graph changes, migration sequence, compatibility/reset
   implications, focused regression coverage, human-visible verification, and
   forbidden scope.

The accepted architecture decides the transform order and ownership for 54E-2;
runtime authority records remain contingent on concrete implementation evidence.

#### Stage 54E-2 — Camera-space separation implementation

Status: COMPLETE — REVIEWED GREEN. Stages 54E-2a, 54E-2b, 54E-2c, and
54E-2d are all complete and reviewed green.

Implement the architecture accepted in 54E-1. Separate the relevant
presentation transforms without changing canonical gameplay coordinates,
collision, scoring, RNG, topology semantics, deterministic snapshots/hashes,
or replay identity, unless the accepted design identifies a presentation-only
replay concern.

The mandatory reviewed-green sequence is 54E-2a (presentation state and
coordinate decomposition), then 54E-2b (renderer composition), then 54E-2c
(interaction and camera-rig separation), then 54E-2d (lifecycle, authority,
and contract reconciliation). All four slices are complete and reviewed green.
No later slice may repair a prior slice, and a monolithic 54E-2 implementation
is forbidden.

Stage 54E-2c established that interactive yaw/pitch changes to shared `L`
refresh renderer-derived orientation state and recompute oriented fit bounds,
so geometry and the fitting envelope cannot diverge.

Stage 54E-2d implements and closes the accepted lifecycle: fresh
entry/new/random/restart defaults; presentation-only Reset View; internal
basis-only reset; synchronous setup/menu/mode teardown and coherent re-entry;
public roll removal with generic low-level capability retained; and
settings/setup/native/replay exclusion evidence. External technical review
accepted the implementation. No authority transfer or establishment occurs.
This remains the truthful historical Stage 54E-2d acceptance record. The
later accepted Stage 54E-4 forward contract intentionally refines only the
presentation lifecycle: same-context Restart/new game preserves current view,
while Reset View remains the explicit canonical presentation reset.

#### Stage 54E-3 — Setup/menu information architecture

Status: COMPLETE / REVIEWED GREEN. Stage 54E-3a taxonomy and classification and
Stage 54E-3b progressive-disclosure rendering are both implemented and accepted
by external technical review. Real-window evidence is recorded in
`docs/plans/stage_54e3_setup_disclosure_manual_acceptance.md`, which records the
verification as agent-driven rather than a human sign-off.

Stage 54E-3's historical completion status remains unchanged. A distinct human
product review of the setup surface is still outstanding and is folded into the
integrated Stage 54F playability audit unless the product owner chooses to run
it sooner. This is not a new blocking E3 stage.

The 4D setup surface had exceeded an acceptable flat complexity level and now
uses progressive disclosure. The durable taxonomy and its rules are owned by
`docs/rds/RDS_MENU_STRUCTURE.md`. This stage implements that approved
information architecture and reuses the existing
`menu_structure_single_source`, `menu_control_typing_contract`, and menu-graph
machinery wherever enforcement is required; it introduces no menu validator for
the taxonomy and no general-purpose disclosure framework.

Stage 54E-3a records direct seed input as the semantic setup control type
`numeric_entry`; Godot maps that type to its existing `LineEdit`. This is a
typing-contract clarification, not a setup behavior or identity change. Stage
54E-3b keeps board-axis controls as `stepper`, because their ranges are small
enough for stepping to be the primary interaction.

Stage 54E-3b makes ordinary setup the board preset shortcut, the piece-set
choice where a mode publishes more than one set, and the starting speed, with
board customization, reproducibility, and control frames behind secondary
disclosure. The panel no longer keeps a second copy of the declared visibility
rules; mode applicability and the conditional seed rule resolve through
`SetupFieldRegistry`. Disclosure is ephemeral presentation state that never
reaches canonical session setup, the persisted setup document, or native
session state, so no schema version changes. Undisclosed controls leave the
focus ring, a collapsing section that holds focus hands focus to its own
disclosure control, and a validation failure inside a collapsed section stays
explained and reachable through an enabled control, because the disabled
`Start Game` cannot itself emit an activation. Presentation placement is
declared separately from semantic category, so reproducibility remains game
definition while being presented secondarily.

#### Stage 54E-4 — Camera/GUI presets

Status: Stage 54E-4a REVIEWED GREEN. Stage 54E-4b COMPLETE / FOCUSED VISIBLE
REVIEW ACCEPTED. Aggregate Stage 54E-4 is COMPLETE / REVIEWED GREEN.

Stage 54E-4a audited every preset-like operation and recorded the durable
contract in `docs/architecture/camera_gui_preset_semantics.md`, which is the
the canonical owner of transient view lifetime, action-based named views, one
composite Reset View, framing-only Fit View, mode-specific canonical views,
preference ownership, and the E4b evidence plan. The independently reviewed
contract is now implemented in the Godot presentation shell with focused
automated coverage, and focused real-window acceptance is recorded. That review
confirmed flat front-on 2D, framing-only Fit, complete canonical Reset,
view-preserving Restart/new-game/game-over, fresh canonical views on context
re-entry, stateless 3D/replay view actions, Live-4D actions that move slice-local
orientation `L` rather than the outer mount, no surviving preset identity, and
Accessibility ownership of UI scale. It also required two player-facing
affordance corrections before acceptance: Live 2D and Live 3D exposed no Reset
View invocation at all while their help advertised a Reset View button, and Live
3D help advertised `F` as Fit View although `F` is Rotate XZ there. Both live
modes now route the existing `reset` action (key `0`) to the same composite
Reset View that Live 4D already used, and Live 3D help states its real
double-click Fit affordance.

Current view is transient presentation-context state, never an application
preference or gameplay-run identity. Named views are actions, not persistent
selected modes; the former continuous `Custom`/state-equality identity and
`0.001`-radian resolver requirement are retired. Reset View composes the real
mode owners to restore the complete canonical view, while Fit View preserves
orientation, `B`, `L`, layout, projection, gameplay, and preferences and
changes framing only. Same-context Restart/new game preserves the current
view; setup/menu/mode exit destroys the context and re-entry establishes a
fresh canonical view. Live 2D's canonical target is flat/front-on and simple.

Projection is resolved: there is no player camera-projection choice, so camera
projection is transient canonical-view state; `display.projection_strength`
remains a separate persistent renderer preference. UI scale is an
accessibility presentation preference: Display Reset preserves it and
Accessibility Reset restores it. The prior decisions to omit orientation
presets in 2D and restore fitted framing when a named action is applied remain
accepted. No new human E4a gate is required unless technical re-review exposes
a genuinely new product choice.

#### Stage 54E-5 — Cockpit consolidation

After the preceding semantics are stable, rationalize the cockpit, helper
surfaces, indicators, buttons, camera/layout controls, and presentation
affordances. This is a bounded consolidation pass, not authorization for an
unbounded visual rewrite.

The accepted E5 design is recorded in
`docs/architecture/godot_vector_arcade_cockpit_overhaul.md`. Ordinary live play
uses a board-first hierarchy: immediate game state, concise score/clears and
active-piece information, authoritative NEXT, mode-appropriate gameplay
guidance, visible View actions, visible Session actions, and secondary display
settings. Replay navigation, bundle/authority ownership, raw session/last-input
metadata, and numeric camera diagnostics do not occupy the ordinary live
cockpit; the existing replay and Advanced Diagnostics routes retain them.

The modes intentionally progress in complexity. Live 2D omits named View
Actions and 3D/4D concepts. Live 3D adds relative depth guidance, camera
gestures, and stateless View Actions. Live 4D adds W/slice-axis movement, six
piece-rotation planes, exact reachable re-slice actions, shared slice
orientation/framing, and player-facing visible/slice-axis cues without exposing
the internal `B`/`L` terminology. Cockpit help is filtered from the existing
structured `LiveInputContract`; no second binding table or movement resolver is
introduced.

Reset View, Fit View, and Restart Game are visibly separate actions backed by
their existing owners. Named views remain actions with no selected/`Custom`
identity. A View Actions popup explicitly owns keyboard interaction while open
so gameplay input cannot leak through it. Standard is the intended ordinary
cockpit; Compact reduces passive guidance while retaining critical state and
actions; Detailed adds numeric camera status and Quick Settings without
restoring development diagnostics.

Stage 54E-5 completes when the cockpit surfaces identified by the accepted
54E architecture are consolidated onto their intended state owners,
contradictory or redundant presentation/control displays are removed, and the
resulting cockpit passes focused consistency and visible-GUI review. It does
not authorize unrelated visual redesign.

Stage 54E-5 is COMPLETE / HUMAN PRODUCT REVIEW ACCEPTED. The focused
real-window review accepted ordinary Live 2D, Live 3D, and Live 4D at normal,
smaller, and larger window requests, including dimensional progression,
board/NEXT hierarchy, stateless View Actions followed by manual camera
manipulation, distinct Fit/Reset/Restart actions, Quick Settings disclosure,
and setup/menu recovery. Focused and full automated gates also accepted popup
input ownership and replay-shared regression safety. Stage 54E-5 does not
replace the integrated Stage 54F audit.

### Stage 54F — Integrated professional playability/visual acceptance

Status: COMPLETE / HUMAN INTEGRATED PLAYABILITY ACCEPTED (2026-08-23).

The bounded implementation closes #69, #70, the setup-error advisory,
small-window Settings reachability, 4D label collisions, 2D spawn-boundary
grammar, and concrete display-setting naming/applicability defects. Focused
structural evidence and agent-driven Godot 4.7.1 real-DisplayServer review are
green across 2D, 3D, simple/occupied/rotated/wide-W 4D, standard and High
Contrast presentation, and normal/constrained/supported-minimum windows. This
was human-visible evidence rather than independent sign-off. Human integrated
review accepted 2D, 3D, and 4D on 2026-08-23. It classified slightly weaker
standard-mode Live-4D gamebox legibility than equivalent 2D/3D boards as
non-blocking Stage 54G polish because standard remains usable and High Contrast
is strong. Detailed evidence is recorded in
`docs/plans/stage_54f_integrated_visual_acceptance.md`.

Objective:

Conduct a real, evidence-driven human playability review of integrated 2D, 3D,
and 4D play, with primary emphasis on 4D and the corrected Stage 54E
architecture. It does not begin with a speculative rewrite list.

Review basis-rotation comprehension; slice-local camera and slice-layout
manipulation; viewer-relative controls; setup progressive disclosure;
camera/GUI presets; cockpit consolidation; NEXT; Ghost; Hold; board/grid/cell
hierarchy; accessibility; viewport composition; responsiveness; pause,
restart, setup, and game-over usability.

The integrated audit must cover 2D, 3D, and 4D play; basis and slice-local
manipulation; slice layout; viewer-relative controls; setup; named view
actions; cockpit; NEXT; Ghost; Hold; grid/board/cell hierarchy; accessibility;
viewport composition; pause/restart/setup/game-over; and responsiveness.
Known findings are evidence inputs, not the limit of the audit. Human-visible
Hold review covers readability, availability, understandable swap behaviour,
and composition with NEXT/cockpit; it does not reopen Hold gameplay semantics.

Stage 54F also owns these open visual/comprehension criteria:

- issue #69: sufficient Live-4D inter-slice gutter while preserving
  anchor-only layout, ordering/membership, whole-collection Fit, asymmetric
  boards, and `W=1`;
- issue #70: pieces/Ghost dominate active frame, inactive wireframe, and
  internal grid, and the active frame is not excessively thick;
- every displayed 4D W-slice perceptually reads as a genuinely 3D board volume,
  with legible front/back/depth structure, pieces and Ghost occupying that
  volume, and adjacent slices remaining separate related volumes; and
- invalid setup state is unmistakably invalid, including correction of the E3
  validation-summary accent/error-colour advisory.

Stage 54F completes only when representative human-visible review evidence is
recorded, findings are classified by severity and gate impact, each
`PROFESSIONAL_CORE_GAME_READY` blocker is corrected and re-reviewed or remains
an explicit blocker, and non-blocking defects have an owner or deliberate
deferral. Grid strengthening is required only if evidence classifies grid
visibility as blocking comprehension or accessibility.

### Pre-54F correctness defect A — cross-dimensional relative-control truthfulness

Classification: COMPLETE / REVIEWED GREEN. The bounded issue #74 correction is
implemented after the stable E4 contract; focused Godot projection/integration
tests and the full repository gate are green. Human-visible review accepted 2D
Relative Left/Right, 3D Relative Left/Right and Forward/Back, and preservation
of accepted 4D behaviour. It is not E4a documentation implementation.

- Reproduce Live 2D and Live 3D games with Translation frame = Relative,
  rotate the outer camera, issue each advertised movement intent, and compare
  the resolver mapping with actual projected movement. In 2D, Left/Right must
  remain screen-relative. In 3D, Left/Right must remain screen-relative while
  Forward recedes and Back approaches. Repeat with Translation frame =
  Absolute and protect accepted Live-4D behaviour as the reference regression.
- Authority owner: the established movement-command resolver/native gameplay
  boundary owns actual legal movement; Godot's control-frame mapping, input
  routing, and orientation-gizmo presentation own truthful command guidance.
- Inspect `scripts/presentation/control_frame_mapping.gd`,
  `scripts/app/trace_replay_app.gd` control-frame construction/refresh,
  `scripts/rendering/camera_rig.gd` gizmo mapping, setup frame preferences,
  live input routing/bridge calls, and their focused tests.
- Invariant: arrows truthfully represent the commands that will occur under
  the selected frame. Relative may rotate resolver and arrows together;
  Absolute may keep canonical movement and arrows together. Arrows rotating
  while movement meaning does not is forbidden.
- Regression: cross-product Relative/Absolute, canonical and rotated 2D/3D
  camera orientations, representative 3D pitches, each advertised
  Right/Left/Forward/Back command, initial and repeated input, resolver output,
  actual native displacement, and rendered helper/arrow label and direction.
  The accepted 4D `B + Q(L.local_yaw)` matrix must remain unchanged.
- Human verification: in a real window, rotate the 2D and 3D cameras and play
  commands in both frame modes; help, arrows where present, and observed motion
  must agree without relying on test-only diagnostics.
- Exclusions: no movement-rule redesign, no 4D basis/lifecycle change, no
  camera-preset implementation, and no remapping UI overhaul.

### Pre-54F correctness defect B — 3D/4D NEXT geometry fidelity

Classification: COMPLETE / HUMAN VISIBLE REVIEW ACCEPTED.
The native queue payload and thumbnail model were exact; the renderer fitted
each 4D W pane from pane-local bounds and thereby erased shared XYZ placement
between panes. The bounded correction derives one scale and pane-local origin
from the complete piece, while retaining separate labeled pane anchors. It is
not cosmetic polish and is not part of E4a.

Focused Godot 4.7.1 real-window review accepted representative native and
embedded 3D/4D pieces, single- and multi-W presentation, FORK4's authoritative
cross-W XYZ placement, complete labeled panes, and NEXT-to-spawn queue
progression. General 4D board readability and integrated 54F review remain
outside this bounded correctness closure.

- Reproduce in Live 3D and Live 4D by cycling production piece sets until
  affected queued identities appear; capture authoritative queued identity and
  cells beside the rendered NEXT thumbnail.
- Authority owner: Stage 54D-1's authoritative queued piece identity and
  production piece definitions own semantic geometry; Godot's shared thumbnail
  model/renderer owns faithful normalization, embedding, grouping, orientation,
  and presentation.
- Inspect the native-to-HUD NEXT payload, `next_piece_panel.gd`,
  `piece_thumbnail_model.gd`, `piece_thumbnail.gd`, cell normalization,
  dimensional embedding, 3D group construction, 4D W grouping, thumbnail
  orientation, the recent face-connected grouping correction, and
  `test_next_piece_preview.gd`.
- Invariant: every thumbnail is geometrically faithful to the actual queued
  piece under the documented presentation normalization for every production
  piece set and supported mode.
- Regression: enumerate every production 3D piece and every production 4D
  piece/piece-set variant, including embedded lower-dimensional sets; compare
  normalized thumbnail cell geometry with authoritative piece geometry. A few
  representative pieces are insufficient. The implemented oracle enumerates
  14 Live-3D definitions across `embedded_2d`/`native_3d` and 21 Live-4D
  definitions across `embedded_2d`/`embedded_3d`/`standard_4d_5`, without a
  hand-maintained allow-list. It proves exact cells, extents, face adjacency,
  embeddings, W membership, renderer completeness/clipping, shared cross-W
  placement, and queue identity/update. `FORK4` is retained as a named
  independent-recentering regression.
- Human verification: inspect a real-window exhaustive gallery/cycle for 3D
  and 4D, verifying recognisable geometry, grouping, and orientation against
  the queued piece evidence.
- Exclusions: no queue/randomizer changes, Hold implementation, general HUD
  redesign, piece-definition redesign, or unrelated board renderer work.

### Human-review register

- **E4a:** accepted human product semantics and final blocking technical
  findings are REVIEWED GREEN. Remaining human decisions: none.
- **E4b:** COMPLETE / FOCUSED VISIBLE REVIEW ACCEPTED.
- **E5:** COMPLETE / HUMAN PRODUCT REVIEW ACCEPTED.
- **54F:** COMPLETE / HUMAN INTEGRATED PLAYABILITY ACCEPTED.
- **54G:** COMPLETE / FINAL MANUAL RELEASE ACCEPTANCE PASSED. The independent
  final blocker re-acceptance verdict is `PASS`, so
  `PROFESSIONAL_CORE_GAME_READY` is `YES`.

### Stage 54G — Professional gaming-experience and release hardening

Status: COMPLETE / FINAL MANUAL RELEASE ACCEPTANCE PASSED.

The macOS 13+ Universal 2 Godot 4.7.1 app/ZIP is the current candidate. Build,
export, signature, native-framework, outside-tree clean/persisted/corrupt
startup, real-window 2D/3D/4D/Hold/Settings/replay-browser, and release
documentation evidence is recorded in
`docs/plans/stage_54g_release_acceptance.md`. Linux and Windows Godot paths are
development-configured only; the Python/PyInstaller installers are retained
legacy. The accepted runtime candidate is
`fcaa450a57a43f6e1c931ceb35b98cdf2b0ccfbc`.

The first independent matrix found one blocker: retained Live-4D gameplay
returned from Main Menu through Advanced / Diagnostics, Replay Demos, and
Viewer with cleared board presentation. The bounded correction routes Viewer
navigation through the Godot app lifecycle owner and establishes a fresh
canonical live presentation without resetting native gameplay. Automated,
pinned-engine, full-gate, rebuilt-package, and outside-tree actual-app evidence
is green. Independent final blocker re-acceptance passed running and paused
Live 4D, shared Live 2D/3D return, replay, immediate board visibility, retained
gameplay/HOLD/NEXT/Ghost coherence, restored input ownership, and clean runtime
logs.

Stage 54G closes the Professional Core Game gate:

```text
Stage 54G: COMPLETE / FINAL MANUAL RELEASE ACCEPTANCE PASSED
PROFESSIONAL_CORE_GAME_READY: YES
```

The Stage 54 programme is complete. No further Stage 54 implementation slice is
required for this gate; future product development begins as a new programme
or stage. This product-readiness result does not claim public macOS distribution
readiness: the accepted candidate is ad-hoc signed, not Developer ID signed,
and not notarized.

#### Post-Stage-54 follow-on — Presentation parameter contract

Status: COMPLETE / LOCAL AGENT-DRIVEN ACCEPTANCE GREEN on
`codex/presentation-parameter-contract`.

This bounded follow-on does not reopen the completed historical Stage 54E-4
camera/GUI preset work and does not create another Stage 54 slice. It makes the
existing Godot shell-settings registry the typed owner/default/persistence,
accessibility-classification, and runtime-applicability authority for tweakable
presentation parameters. A detached schema-1 `PresentationProfile` and one
bounded app apply entry point support live board, piece, Ghost, slice-set,
palette, camera-preference, and environment changes over an unchanged exported
gameplay state.

The canonical contract is
`docs/architecture/presentation_parameter_contract.md`. Presentation
configuration is non-gameplay state and cannot contribute to deterministic
session identity. Named profile libraries, Designer Lab UI, experiment
assignment/telemetry, procedural environments, and structural 3D/4D geometry
reconciliation remain future work. Focused Godot, settings/persistence,
governance, sanitation, pinned Godot 4.7.1, full-repository, and agent-driven
real-window evidence pass and are recorded in
`docs/plans/presentation_parameter_contract_acceptance.md`.

#### Post-Stage-54 follow-on — Stage 54F-1 canonical local board geometry

Status: COMPLETE / LOCAL AGENT-DRIVEN ACCEPTANCE GREEN on
`codex/canonical-local-board-geometry`.

The 54F-1 name identifies the supplied follow-on contract and does not reopen
the completed Stage 54 gate. Live 2D, Live 3D, and every local Live-4D slice
now consume one `LocalBoardPresentationGeometry` for unit cells, centred
extent, coordinate conversion, face grids, and outer boundaries. Semantic 2D
adapts to presentation `[X,Y,1]`; 4D receives signed visible extents from exact
`SliceBasis4D`; continuous local orientation, slice-set anchors/layout,
camera/framing, and profile-owned styling remain separate.

The durable contract is
`docs/architecture/canonical_local_board_presentation_geometry.md`, and
structural, deterministic, profile-regression, pinned/full, and real-window
evidence is recorded in
`docs/plans/canonical_local_board_presentation_geometry_acceptance.md`. No
gameplay authority, validity rule, state schema, basis law, deterministic
identity, or presentation-parameter owner changes.

#### Post-Stage-54 follow-on — Stage 54F-2 Live Presentation Designer

Status: COMPLETE / LOCAL AGENT-DRIVEN ACCEPTANCE GREEN on
`codex/canonical-local-board-geometry`.

The 54F-2 name identifies the supplied Designer follow-on and does not reopen
or renumber the completed Stage 54F integrated acceptance or Stage 54G release
hardening. The live Godot cockpit now exposes a registry-generated,
developer/designer-facing surface over the existing 26-parameter envelope.
It creates a detached working B profile, explicitly captured immutable A,
opening-baseline and factory resets, and full/compact/hidden states. Every
preview enters through `TraceReplayApp.apply_presentation_profile()`; the
Designer receives no settings writer and owns no gameplay or presentation
semantics.

The durable contract is
`docs/architecture/live_presentation_designer.md`, and automated, pinned/full,
input/layout, deterministic-isolation, and agent-driven non-headless Godot
evidence is recorded in
`docs/plans/live_presentation_designer_acceptance.md`. HOLD is present under
native authority `AE-0055`; board, NEXT, HOLD, 4D basis, helper, and status
viewability are Designer acceptance properties without becoming new semantic
owners or visibility settings. Named/saved profiles, import/export, formal
experiments/telemetry, broader theme work, and independent human sign-off
remain deferred.

#### Post-Stage-54 review correction — Stage 54F-2R cockpit density

Status: COMPLETE / LOCAL AGENT-DRIVEN ACCEPTANCE GREEN on
`codex/canonical-local-board-geometry`.

Stage 54F-2R corrects only the accepted Designer cockpit's density and control
hierarchy. The board is the dominant visual surface; NEXT and authoritative
HOLD are one compact paired row; and a passive permanent piece-control strip
consumes `LiveInputContract` so translation, applicable rotation planes, and
current bindings are discoverable before secondary camera guidance. Fit View
remains promoted while named views, Reset, gestures, and numeric camera detail
remain available lower in the inspector.

Vertical allocation is corrected before the bounded Live-4D fit clearance is
reduced from 1.32 to 1.20. Framing still consumes authoritative collection
bounds, and canonical local geometry, slice-set layout, exact basis, camera
pose semantics, native NEXT/HOLD, Designer A/B/input/persistence isolation,
and deterministic gameplay remain unchanged. Evidence and the five explicit
visual answers are recorded in
`docs/plans/live_presentation_designer_acceptance.md`.

#### Post-Stage-54 follow-on — Stage 54F-3 Presentation Profile Library

Status: COMPLETE / LOCAL AGENT-DRIVEN ACCEPTANCE GREEN on
`codex/canonical-local-board-geometry`.

Stage 54F-3 adds explicit persistence for named, versioned, portable
`PresentationProfile` artifacts without changing ordinary settings or making
Designer experimentation persistent. One validated file per generated stable
ID under Godot user data supports list, Save As, deliberate Save, detached
load into B, duplicate, rename, confirmed delete, import, and export. Display
names are not paths, one corrupt file is isolated, and import delegates value
validation/default completion to the existing profile/registry authority.

The durable contract is
`docs/architecture/presentation_profile_library.md`; focused storage,
Designer, 2D/3D/4D applicability, cockpit, deterministic-isolation, and bounded
production-window evidence is recorded in
`docs/plans/presentation_profile_library_acceptance.md`. This follow-on does
not reopen the completed Stage 54F/54G history, add themes or parameters, or
transfer presentation semantics away from the registry. Canonical/pinned Godot,
59-case topology transport, persistence/governance/semantic-boundary,
sanitation, and full repository verification pass.

#### Post-Stage-54 review hardening — Stage 54F-3R persistence

Status: LOCAL CORRECTION GREEN / INDEPENDENT RE-REVIEW PENDING after Stage
54F-3R.1 on `codex/canonical-local-board-geometry`.

Stage 54F-3R preserves the accepted profile-library architecture while closing
bounded persistence-mechanics and test-integrity findings. It does not create or
compare candidate visual designs. Completion of the parameter, geometry,
Designer A/B, cockpit, and profile-library stages establishes the controlled
comparison apparatus; it is not completion of the visual-design comparison.

#### Post-Stage-54 follow-on — Stage 54F-4 Built-in Style Catalog

Status: COMPLETE / LOCAL AGENT-DRIVEN ACCEPTANCE GREEN on
`codex/built-in-style-catalog`.

Stage 54F-4 creates the actual read-only candidate presentation designs over the
accepted registry and `PresentationProfile` payload. `BuiltInStyleCatalog` is a
third artifact kind beside runtime working state and mutable user profiles: it
reads one repository-shipped versioned JSON catalog through `res://`, never
touches `user://`, and exposes no write API at all. Applying a built-in style
replaces detached working B, leaves captured A and the shipped entry unchanged,
and clears the loaded user-profile identity so explicit Save cannot overwrite a
shipped style. `Save As` and `Copy to User Library` are the two paths to an
ordinary mutable user profile.

Six styles ship: Tet4D Balanced, Python Reference, Arcade Neon, Tron Grid Flow,
Blueprint Technical, and High Contrast. Tron Grid Flow is a real animated style,
not cyan colours over a static field. Three new `ENVIRONMENT_PRESENTATION`
registry parameters drive one bounded `AnimatedBackground` component that renders
a screen-space luminous grid flow far behind the play volume, writes no depth,
derives every colour from existing semantic palette roles, damps the frame centre
where the board sits, and owns a resettable component-local phase excluded from
every deterministic snapshot. `accessibility.reduced_motion` freezes it, and the
accessibility style ships with motion off.

The durable contract is `docs/architecture/built_in_style_catalog.md`; the style
matrix and real-window evidence are in
`docs/plans/built_in_style_catalog_acceptance.md`. This stage authors and
validates distinct candidates; it does not rank them or select the product
default.

#### Post-Stage-54 follow-on — Stage 54F-5 Comparative Visual Evaluation Laboratory

Status: IMPLEMENTED ON THREE PLATFORMS / AUTOMATED LOCAL ACCEPTANCE GREEN / ANDROID AND IPADOS ARTIFACTS BLOCKED ON HOST TOOLCHAIN / HUMAN COMPARATIVE RUN PENDING.

The standalone Design Laboratory now provides the controlled evaluation path:
ten stable scenarios over existing fixed-seed native sessions and replay
fixtures cover 2D/3D/4D, sparse/dense states, NEXT/HOLD/Ghost, slice sets, and
sphere-like topology presentation. Built-in and user profiles resolve through
the existing registry/profile owners; a dedicated session freezes exact A/B
snapshots and the non-style fingerprint, provides deterministic blind labels,
fails closed on drift, and resets gameplay plus view/basis state canonically.

Preference, eight optional ordinal ratings, notes, A/B PNGs, and immutable
provenance persist under user data. Explicit nomination exports exact canonical
values/owners, actual comparison records, and a review-only design proposal. A
read-only repository validator enforces the human promotion boundary. The
current-Godot Windows x86_64 portable ZIP builds and passes local structural/
resource/PE validation; direct clean-machine Windows execution and the human
comparative judgments remain unclaimed.

The same laboratory now also targets Android tablets and iPadOS, both for
landscape use with a physical keyboard. They are adapters, not separate
products: one catalogue, one scenario system, one A/B implementation, one
evaluation schema, one nomination schema, and one repository-side validator
serve all three, and platform reaches an exported bundle only as provenance.
Each platform exposes a user-accessible way to retrieve a nominated bundle, so
an installed application never requires the development repository. The Android
APK and the compiled iPadOS application are blocked on toolchains absent from
the implementation host and are produced by equipped CI paths; the local iPad
configuration export is a separately named evidence class and never a release
payload. No emulator, simulator, device, or physical-keyboard evidence is
claimed on any platform. As of 2026-09-25 the iPadOS adapter is a long-term
option outside the immediate goals: it has no hosted CI lane and its
acceptance is not pending work (see `docs/BACKLOG.md`).

The durable contract is
`docs/architecture/design_evaluation_laboratory.md`; the human and platform
checklist is `docs/plans/design_evaluation_laboratory_acceptance.md`. Completing
the comparison apparatus does not select a winner or close Stage 54F-6.

#### Next follow-on — Stage 54F-6 Default Presentation Selection / Polish

Status: PLANNED.

Select and refine the product default only after the comparative evaluation.
This stage owns final visual-language selection and bounded polish; neither the
comparison apparatus nor the existence of a catalog predetermines its outcome.

Objective:

Close the gap between a verified prototype and a professional game release.

Use focused slices for demonstrated needs such as:

- modest standard-mode Live-4D volume-legibility polish, preserving accepted
  slice/layout, projection, grid/wireframe hierarchy, control, and gameplay
  semantics; the current presentation remains usable and High Contrast
  remains the strong alternative, so this is not a Stage 54F blocker;
- full keybinding/remapping workflow;
- gamepad support if adopted;
- audio, mute, and volume controls;
- polished pause and game-over presentation;
- scoring and progression presentation;
- persistence and recovery;
- performance correction;
- installer, export, and launch reliability;
- user help and release documentation;
- final manual acceptance.

## 7. Professional Core Game Gate

Phase I is complete only when the following hold.

### Gameplay

- 2D, 3D, and 4D are fully playable.
- 4D is understandable rather than merely operational.
- Movement, piece rotation, soft/hard drop, lock, clear, scoring, pause,
  restart, and game over are reliable.
- Next-piece preview reflects the authoritative queue.
- Ghost projection matches authoritative hard drop.
- Hold follows its established deterministic contract.
- Custom dimensions work within supported limits.
- Presets remain convenient.
- deterministic restart and random-session behaviour remain coherent.

### 4D presentation

- visible axes and slice axis are explicit;
- slice navigation works;
- exact game-safe basis quarter-turns work;
- basis changes do not mutate gameplay state;
- camera and basis controls are distinct;
- next-piece and Hold previews are readable;
- ghost cells appear in every affected slice;
- ghost, active, and locked cells are distinguishable;
- cells, grid, labels, and frames remain readable.

### Product shell

- setup, menus, settings, play, pause, restart, and return paths are coherent;
- controls and helper text share authority;
- interactive controls and passive help are visually distinct;
- essential controls do not clip at supported viewports;
- accessibility and display settings compose correctly.

### Semantic boundaries

- Godot does not independently calculate queue order or landing legality;
- ghost remains presentation-only;
- Hold state participates in deterministic identity;
- old replay formats follow an explicit compatibility rule;
- subsystem authority is explicit.

### Reliability, performance, and release

- automated verification is green;
- representative manual play has passed;
- invalid setup and failed construction recover safely;
- supported package/startup paths work;
- no known high-severity gameplay or data-loss defect remains;
- start, setup, and basis transitions are responsive;
- supported board maxima remain usable.

### Extension readiness

- GDScript does not duplicate inherited deterministic rules;
- board setup, view basis, topology profile, challenge state, and simulation
  input have stable boundaries;
- later modes can reuse shared semantics instead of forking them.

Passing this gate does not require complete topology, Explorer, challenge, or
physics features.

## 8. Phase II — Explorer as Spatial Practice

Status: bounded practice MVP implemented; novice acceptance pending
Dependency: accepted bounded game, stable presentation/input contracts, and
bounded correctness/readability follow-up; no prerequisite to deliver topology
games or the full topology editor.

The first Godot Explorer is a **practice tool**, not the entire Topology
Playground migration. Its first acceptance gate is
`EXPLORER_LEARNING_READY`.

The bounded implementation contract is
`docs/architecture/bounded_practice_explorer.md`; local launch and remaining
novice tasks are in `docs/plans/bounded_practice_explorer.md`. Automated
conformance does not establish the human gate.

### Scope of the first practice Explorer

- Use the inherited Python Explorer/Sandbox as a semantic reference where
  semantics are inherited; avoid creating another movement/rotation authority.
- Permit deliberate movement in both directions along X, Y, Z, and W without
  time pressure; Y is not privileged by gravity unless explicitly enabled.
- Provide precise object/piece rotations, including all relevant 4D rotation
  planes, separately from camera orbit, view-basis rotations and slice navigation.
- Support exact orientation reset, undo/retry or deterministic restart, coordinate
  inspection, marked targets, and inspectable 3D/4D cell adjacency.
- Convey which projected 3D boxes belong to neighboring 4D cells, without
  implying that projection overlap or visible proximity proves adjacency.
- Preserve the Editor / Sandbox / Play conceptual separation. The practice
  Sandbox path may ship before the full Godot editor or topology laboratory.
- Allow transition from practice into ordinary bounded Play without altering
  authoritative gameplay or deterministic replay semantics.
- Keep non-bounded topology present at the architecture/data-contract boundary
  but hidden or disabled in the first Godot study UX. Do not disable or remove
  the established Python topology tools or their semantics.

### Gate: EXPLORER_LEARNING_READY

A new user can discover and execute movement, object rotation, camera orbit,
basis reorientation and slice navigation; recover from disorientation; explain
which state changed; and complete representative coordinate, adjacency and
orientation tasks. Verify with representative human sessions, not only automated
interaction tests. The exact acceptance tasks belong to the scoped Explorer
stage; automated tests also guard rotation invariants, camera-relative
translation, projection labels, and gameplay/presentation isolation.

Do not expand this gate into a full topology port, a challenge campaign, new
input devices or a new rendering engine.

## 9. Phase III — Professional UI and Research Infrastructure

Status: next after the practice Explorer; assessment design can proceed in
parallel with Explorer construction.

The detailed, subordinate research plan is
`docs/plans/spatial_intuition_research_plan.md`. This programme owns order and
gates; the plan specifies experimental design proposals and data requirements,
not durable product behaviour or a new semantic authority.

### 9.1 Professional UI review and correction

Review contrast hierarchy, active/settled/ghost distinction, depth and
occlusion, 4D slice hierarchy, text legibility, key-discovery, camera/basis
feedback, navigation and cockpit density. Review novice comprehension as
well as expert visual judgement. Use the existing Design Laboratory and the
Stage 58C/59 evidence rather than inventing another styling system.

Preserve the accepted Stage 58B board allocation, locked cockpit/layout
contracts and correct renderer semantics. A structural redesign of an accepted
layout requires an explicit product decision and new human evidence. Close
confirmed defects through bounded PRs, not a blanket UI rewrite.

The owner made that product decision on 2026-11-23/24: the graphical-language
adoption in `graphical_language_adoption.md` (board skin, shell skin, then the
cockpit and menu redesign) is the P2 work of this section. It reopens the
2026-10-25 layout lock for that redesign only.

### 9.2 Experimental assessment before data-schema implementation

Define the testable claim and distinguish learned controls from spatial
competence. Specify baseline, intervention, matched control or comparison,
held-out transfer tasks, and retention assessment. Score correctness and error
classes in addition to speed, exposure and hints. Use reproducible scenarios
and versioned task definitions, so later UI or gameplay changes do not silently
alter the meaning of outcomes.

Build only the minimal assessment/challenge task slice needed for the first
experiment here. The full curriculum belongs to Phase IV.

### 9.3 User identity, persistence and research telemetry

Only after the measurement contract is drafted, design consent-aware,
pseudonymous participant identity; local recovery; server session and progress
storage; reproducible event ingestion; export/deletion; and secure access.
Account/login UX must not be confused with proof of scientific validity.

Separate canonical gameplay/simulation state from participant records and
derived metrics. Establish an explicit versioned serialization and privacy
contract before implementation. The existing governance-agent telemetry and
Design Laboratory evaluation persistence are not substitutes for participant
research telemetry.

### Gate: RESEARCH_PLATFORM_READY

The bounded Explorer and reviewed study UI work; versioned task definitions and
scoring are frozen for the pilot; participant consent and withdrawal are
supported; offline/network interruption does not silently lose accepted events;
and stored task/session data can be reconstructed and exported. No claim of
research-platform readiness follows merely from account creation or a server
deployment.

## 10. Phase IV — Human Experiment and Challenge Curriculum

Status: planned  
Dependency: `RESEARCH_PLATFORM_READY` and the approved study protocol.

### 10.1 First experiment

Run a bounded pilot of instrumentation, usability, recruitment and task
difficulty. Correct defects before a controlled experiment. The full study
should estimate learning using baseline/post and held-out transfer performance,
appropriate controls and, where feasible, delayed retention. Report uncertainty,
missingness, selection bias, attrition and negative results.

Gate: `FIRST_EXPERIMENT_COMPLETE` requires analyzable, reproducible
participant data and a documented analysis. It does **not** require that the
hypothesis be confirmed.

### 10.2 General challenge and learning system

After the measurement vertical slice, extend the data-driven challenge
runner to a full optional curriculum:

- target-pose and piece-rotation challenges;
- camera-orientation and view-basis challenges;
- navigation, adjacency and coordinate challenges;
- placement and line/plane/hyperplane-clearing puzzles;
- later topology challenges;
- scored and constrained puzzle campaigns.

Re-use the Explorer for free practice and retry; do not force every player onto
one conceptual progression ladder. Research assessments remain isolated from
training content so that item memorisation is not mistaken for transfer.

## 11. Phase V — First-Class Topological Games and Full Topology Lab

Status: deferred until the initial research programme is operational; bounded
planning and topology-authority preservation may proceed independently.

### 11.1 First-class 2D topology games

Expose `Bounded`, `Strip`, and `Möbius Strip` through ordinary setup with
visible seam behavior, concise explanations, deterministic canonical
transport, safe dimension limits, stable topology identity and no silent
fallback to bounded play. Activate seam-safety rules through the shared
board-extent interface. Verify the mapping of existing generic presets to
these named product modes; do not assume equivalence.

This retains the older programme's Stage 55A concept as long-term scope; new
implementation stages must be assigned against current repository state.

### 11.2 Higher-dimensional topology play

After 2D topology acceptance, expose selected canonical 3D/4D topology
presets with exact seam and transform feedback. Distinguish topology from
projection, slice navigation, camera and basis changes. Keep bounded play the
default reference. Do not expose every editor possibility as an ordinary game
preset.

### 11.3 Full Godot Topology Laboratory (additional, deferred)

The first-class **Explorer topology builder** is now near-term and owned by
`docs/rds/RDS_EXPLORER_TOPOLOGIES.md`; it is not this deferred full laboratory.
Any later complete Godot laboratory must integrate with the existing Explorer
rather than copying the Python Editor/Sandbox/Play shell. Preserve legacy
Python profile and trace compatibility during bounded transfer. Ordinary
Play-specific legality and `Play This Topology` remain separately governed.

## 12. Phase VI — Unified Simulation and Professional Distribution

Status: long-term; independent work may be scoped when it has a concrete
research or product need.

The mature product connects the activities without collapsing their owners:

```text
Play -> Game Over -> Replay / Explore Final Board / Simulate
Topology Editor -> Sandbox -> Play This Topology
Challenge -> Practise in Explorer -> Retry
Constructed State -> Run Physics Simulation
```

The existing Python locked-cell explosion simulator and deterministic traces
remain foundations. A general simulation may consume game, Explorer, topology,
challenge or constructed state only through an explicit versioned conversion
boundary. Gameplay state must not silently become physics state.

Professional polish and commercialization remain later options: campaign
completion, advanced previews/holds, gamepad, audio, achievements, storefront
distribution and possible monetization. Do not start these merely because the
research order has changed.

Distribution priority, when justified by research deployment or commercial
need, remains **Windows -> Linux -> Android tablets**. Public macOS packaging
is deferred, and iPadOS remains a later option. This is a priority sequence,
not a new claim of package support or a change to
`product_platform_contract`.

## 13. Authority Model

Authority is subsystem-specific.

The governing documents are:

- `docs/architecture/authority_map.md` for current ownership;
- `docs/architecture/authority_transfer_protocol.md` for inherited authority
  transfer and new authority establishment;
- `docs/architecture/parity_protocol.md` for inherited parity evidence.

Python remains reference authority only for inherited behaviour that has not
been transferred or retired.

Godot owns product and presentation semantics, including menus, setup
interaction, input routing, HUD, camera, layout, animation, guidance,
accessibility, and diagnostics. It must not duplicate inherited deterministic
rules.

New deterministic behaviour without a predecessor may establish native
authority directly through a normative contract, implementation, conformance
evidence, compatibility rules, an establishment record, and authority-map
update. Do not create a Python mirror solely to manufacture an oracle.

A product stage may combine several authority lanes. Stage 54D is the immediate
example:

- next preview: Godot presentation of inherited queue state;
- ghost: Godot presentation over an inherited read-only landing query;
- Hold: genuinely new deterministic state requiring authority establishment.

## 14. Implementation and PR Discipline

Each implementation PR must have one bounded semantic objective.

Use separate PRs for:

- Stage 54B-1 board-extent contract;
- Stage 54B-2 Godot setup and persistence;
- Stage 54C bounded implementation slices;
- Stage 54D-1 next-piece preview;
- Stage 54D-2 ghost piece;
- Stage 54D-3 Hold;
- Stage 54E-1 presentation-space architecture/design;
- Stage 54E-2 camera-space separation implementation;
- Stage 54E-3 setup/menu information architecture;
- Stage 54E-4 camera/GUI presets;
- Stage 54E-5 cockpit consolidation;
- Stage 54F integrated playability/visual acceptance;
- Stage 54G release hardening.

Do not combine all of Phase I into one branch.

Every implementation PR must identify:

- owning product/RDS contract;
- current or newly established semantic authority;
- presentation owner;
- persistence, replay, and compatibility impact;
- focused tests;
- visible-GUI acceptance where relevant;
- remaining risks and deferrals.

## 15. Reprioritized Execution Order

The accepted professional-core programme through Stage 54G remains complete,
including `PROFESSIONAL_CORE_GAME_READY: YES`. Its detailed implementation
record above is not a new to-do list.

The new priority order is:

| Priority | Workstream | Dependency or acceptance boundary |
| --- | --- | --- |
| P0 | Bounded existing-game corrections | Designer sizing, confirmed cockpit/replay defects, camera-relative movement and active Stage 58C/59 readability; preserve accepted layouts |
| P1 | Accept existing bounded Godot Explorer baseline | `EXPLORER_LEARNING_READY`; maintain 3D/4D movement, basis, slices and view stability |
| P1T | **Explorer topologies: T1 mathematical/catalog/transport contracts; T2 2D presets and scoped native authority transfer; T2S square S²/RP² with directed seams; then builders and higher-dimensional transport** | `RDS_EXPLORER_TOPOLOGIES.md` stages T1-T7 including T2S; latest cellwise §2.5 governs preset availability/movement, independently of formal T2 transfer; dimensional transfer is required in T4, optional multi-domain authority in T6; transfers remain pending, no Python-oracle veto. Current implementation status is tracked in `docs/BACKLOG.md`. |
| P2 | Professional UI review and verified fixes | Expert and novice comprehension checks, including 3D/4D depth and cockpit hierarchy |
| P3 | Study protocol and minimal assessment tasks | Baseline, held-out transfer, control/comparison and reproducible scoring before telemetry schema freezes |
| P4 | Participant identity, persistence and telemetry | Consent-aware versioned backend/local recovery and data reconstructability |
| P5 | Pilot and first controlled learning experiment | `RESEARCH_PLATFORM_READY` then `FIRST_EXPERIMENT_COMPLETE` |
| P6 | Research distribution | Windows then Linux after a reproducible study build is needed; no implied support-matrix change |
| P7 | Full challenge/tutorial curriculum | Expand after an assessment vertical slice and initial study results |
| P8 | 2D then selected 3D/4D topology **games** | Separate Play admission and drop/lock rules from Explorer's permissive cellwise transport |
| P9 | Additional advanced topology laboratory capabilities | Extend the existing Explorer/builder; do not duplicate the legacy Python shell |
| P10 | Broader product/platform features | Android tablets, gamepad, audio beyond approved design P5, and advanced gameplay only when justified |
| P11 | Unified physics/simulation | Versioned state conversion, explosion simulation foundation |
| P12 | Commercial professional product | Campaign, distribution, possible monetization |
| P13 | Later platforms | Public macOS and iPadOS, deferred |

P1T is the newly approved product direction for Explorer topology; it may be
staged alongside P2-P4 where dependencies permit but does not imply completed
implementation or override separate research measurement requirements. P3
assessment design can overlap P1 and P2. P4 infrastructure design can begin
after the data contract is established, but deployment must not be treated as
a substitute for research readiness. P6 can be pulled forward if participant
recruitment requires a validated Windows/Linux build. No priority label by
itself authorizes implementation, changes an RDS, alters the release support
matrix, or establishes a new semantic owner.

Open and deferred work is tracked in `docs/BACKLOG.md`. A feature implementation
needs a bounded task contract, routed authorities, appropriate test and human
evidence, and a separate reviewed PR. Implementation stages are numbered
against the current repository, not inferred from historical stage labels.

Compaction or splitting of `docs/history/DONE_SUMMARIES.md` belongs to a
separate documentation-hygiene batch. Historical archive size is not active
product work and must not be mixed into this programme.
