# Authority Map

This map defines current semantics ownership, migration ownership, and product-
subsystem authority. It complements `config/project/policy_pack.json`,
`docs/governance/CHANGE_GOVERNANCE.md`, `docs/ARCHITECTURE_CONTRACT.md`, relevant
`docs/rds/*`, `docs/architecture/parity_protocol.md`, and
`docs/plans/professional_godot_game_programme.md`; it does not replace them.

## Authority principle

Tet4D does not assign universal semantic authority to one implementation
language.

Authority is subsystem-specific.

Python remains reference authority for inherited Python behaviour that has not
been transferred or retired. New capabilities without a Python predecessor may
establish authority directly in native C++, Godot, or versioned declarative
data according to their owning contract.

Do not implement a new capability in Python solely to manufacture an oracle.

## Current authority matrix

| Subsystem | Current authority | Notes |
| --- | --- | --- |
| Workspace governance composition | Generic mechanisms in `tools/workspace_governance/`; workspace coordination in `.governance/workspace.json`; project execution facts and references in `config/governance/project.json`; human semantics in referenced documents | The legacy policy pack remains authoritative for explicitly unmigrated Tet4D facts. Local overlays are non-semantic execution state. No product or subsystem authority transfer occurs. |
| Piece definitions, piece configuration and piece building (AT-0001) | Independent piece module `tet4d_pieces` in `pieces/`: data in `pieces/config/`, contract `pieces/docs/contract.md`, a C++ library and a Python package held equal by `pieces/tests/test_native.py` | The core reaches it through `plain_piece_catalog.cpp`; the Python engine through `pieces2d.py` and `pieces_nd.py`. Piece order, spawn, rotation, colours and Explorer transport keep their owners. |
| Inherited gameplay legality, piece transformations, gravity, drop/lock, clear, and scoring not explicitly transferred | Python reference implementation | Native live implementations remain parity-backed/provisional except where a future transfer record says otherwise. |
| Existing inherited topology semantics and Play/Sandbox policy **not yet transferred** | Python topology implementation and canonical topology contracts | This describes current implemented ownership, including historical Play policy; it is not a product-veto over the forward Explorer RDS. Native transport/query implementation does not by itself transfer topology semantics. |
| **Planned** Godot Explorer topology contract (2D/3D/4D, cellwise injective transport, visual builder) | `docs/rds/RDS_EXPLORER_TOPOLOGIES.md` is the new product requirement; native C++ is **candidate** deterministic owner; Godot owns presentation | RDS supersedes conflicting Python Explorer expectations as product requirements. **Approved Explorer RDS replan: requirements only.** **No transfer is recorded yet.** T1 prepares scope/contracts; T2 requires a completed **2D Explorer-only** native transfer; T4 requires its own 3D/4D transfer; T6 handles domain-aware semantics separately. Update this row only with conformance, compatibility evidence and a terminal authority record. Ordinary gameplay remains separately owned. |
| Closed 2D disk-double Explorer mechanics (`AE-0056`) | Native C++ Explorer piece runtime under `explorer_surface_runtime.md` | New `explorer-piece-domains/2` domain-aware steps, frame transport, recorded inverses, coherent in-chart rotations and atomic lifecycle for `sphere_double_2d`. Godot owns chart presentation. This does not transfer inherited single-domain topology, promote mathematical certification, or complete general multi-domain T6/S³/S⁴. |
| Existing replay, trace, and compatibility semantics | Python/reference contracts and versioned fixtures | Transfer may occur by bounded subsystem. |
| E4 local assessment persistence and ingestion | `docs/plans/e4_assessment_storage_contract.md`, `docs/architecture/participant_data_platform.md`, `assessment_api` functions in `migration/participant_data/001_assessment.sql` | New domain. Owns storage, authorization and delivery rules for synthetic assessment records. E3 owns measurement and scoring. Existing gameplay, topology and Python oracle ownership is unaffected. |
| Existing locked-cell explosion semantics | Python headless model and golden traces | New physics beyond this model may establish separate native authority. |
| Accepted native bounded live-session execution | Native C++ implementation | Runtime implementation ownership is not automatically semantic authority; review and transfer bounded subsystems explicitly. |
| Native topology profile and resolver-query transport | Native C++ | Strict transport implementation ownership only. |
| Professional live-board setup admissibility and extent validation (`AE-0054`) | Versioned board-extent contract and native C++ | Established only for the live product envelope, bounded-profile admission, production-piece compatibility, canonical spawn viability, volume safety, and structured safe failure. It does not transfer topology seams or gameplay transitions. |
| Godot product shell, menus, setup interaction, input routing, rendering, camera, animation, HUD, guidance, accessibility, and diagnostics | Godot/GDScript | Godot must not duplicate inherited gameplay or topology rules. |
| Live P5 feedback receipt/presentation integration | Existing native mutation providers and Godot presentation owners, under `gameplay_feedback_transition_contract.md` | AV0 reviewed contract/fixtures plus AV1 detached consumer routing foundation; native receipt APIs/app integration are implemented in the continuation; AV2 adds config-owned sound policy and cached Godot playback; AV3 retains one detached exact completion and projects it through existing signed-basis geometry; AV4 owns pooled intact-cell popping/wavefront audio; AV5 adds survivor endpoint interpolation and consumes native cleanup reward metadata. Cleanup bonus is a bounded native port of the existing Python scoring_bonus.py clause, not a transfer; continuous-point mapping remains implementation work. No inherited rule or authority transfer; feedback metadata is excluded from gameplay identity. |
| Godot presentation parameters and detached presentation profiles | Versioned shell-settings registry metadata and Godot/GDScript | The registry owns IDs, types, defaults, bounds/options, exactly-one semantic owner, persistence eligibility, accessibility classification, and applicability; the semantic palette owns base colours; `PresentationProfile` owns validated detached composition and bounded switching. Profiles are non-gameplay state and cannot contribute to setup, native state, snapshots, replay/trace/hash identity, or current camera/basis state. This formalizes existing Godot presentation authority and performs no transfer or establishment. |
| Named presentation-profile artifact lifecycle | Godot/GDScript `PresentationProfileLibrary` under `presentation_profile_library.md` | Establishes only stable local artifact identity, validated display naming, one-file-per-profile storage/listing, and explicit save/load/duplicate/rename/delete/import/export lifecycle. The existing registry and `PresentationProfile` retain all parameter/schema semantics; `SettingsStore` retains ordinary preference persistence. Loading produces detached B through the existing apply seam and cannot affect gameplay, deterministic identity, current camera/basis state, or startup settings. |
| Shipped read-only built-in presentation styles and the bounded animated background surface | Versioned repository catalog data plus Godot/GDScript `BuiltInStyleCatalog` and `AnimatedBackground` under `built_in_style_catalog.md` | Establishes only shipped style identity/ordering, built-in display metadata, read-only resolution into a detached `PresentationProfile`, and one environment-layer animated backdrop driven by three registry-declared `ENVIRONMENT_PRESENTATION` parameters. The registry retains parameter semantics, `PresentationProfile` retains validated composition, `PresentationProfileLibrary` retains mutable user artifacts, and `SettingsStore` retains ordinary preferences. The catalog exposes no write API and never touches `user://`; the backdrop writes no depth, derives colour from existing palette roles, owns a component-local phase excluded from every deterministic snapshot, and cannot change gameplay, board geometry, basis/slice, camera pose, or cockpit allocation. No authority transfer occurs. |
| Design-evaluation scenario, comparison, evidence, and nomination orchestration | Godot/GDScript plus versioned scenario/evaluation/export data under `design_evaluation_laboratory.md` | Establishes only stable scenario selection over existing replay/native truth, frozen detached A/B session identity, deterministic blind labels, local evaluation/capture schemas, and a portable review-proposal format. It owns no gameplay fixture contents, property semantics, profile persistence, production default, catalog mutation, geometry, basis, slice-local orientation, layout, or camera semantics. The repository validator is read-only and human review remains the authority-promotion boundary. |
| Design Laboratory platform adapters (identity, export transport, handheld window insets, system Back) | Godot/GDScript under `design_evaluation_laboratory.md` section 9 | Owns only which externalisation mechanism a platform uses, how handheld safe-area insets become outer margin, and how a system Back gesture maps onto the existing Escape ladder. It owns no design semantics: catalogue, scenarios, comparison model, evaluation records, nomination schema, property meaning, and the repository validator are platform independent, and platform reaches an exported bundle only as provenance. |
| Live presentation design instrumentation | Godot/GDScript consuming the registry and detached `PresentationProfile` | The Stage 54F-2 Designer generates applicable controls and owner groups from registry metadata, edits detached B, captures immutable A, and previews only through the existing app apply seam. It has no persistence/gameplay/renderer-direct authority. Board, NEXT, established HOLD, basis, helper, and status viewability plus input isolation are product-shell acceptance properties. No authority transfer or establishment occurs. |
| Canonical local board presentation geometry | Godot/GDScript `LocalBoardPresentationGeometry` | One unit-cell, zero-centred local volume supplies strict lattice-cell transforms/bounds, finite continuous affine presentation-point mapping, local extent, six face-grid segment sets, and twelve boundary segments to 2D, 3D, and every local Live-4D slice. Both coordinate domains share one pitch/centring/orientation formula; continuous points do not become semantic cells. 2D adapts `[X,Y]` to presentation-only `[X,Y,1]`; 4D receives signed visible slots/extents from exact `SliceBasis4D`. Adaptive slice layout consumes canonical extent but remains separate, as do materials, camera/framing, and `L`. This formalizes existing Godot presentation authority; no gameplay transfer or establishment occurs. |
| New Godot 2D/3D/4D/replay view and Live-4D presentation state | Godot/GDScript | Includes mode-owned camera orientation; the Stage 54C exact signed-axis basis; shared `SliceLocalOrientation`; centred point mapper; anchor-only layout; Stage 54E-2b renderer composition and corner-derived fit bounds; Stage 54E-2c shared-L interaction, `B + Q(L.local_yaw)` resolution, fitted reflection, actual Camera3D projection evidence, pitch policy, and view-action compatibility; and Stage 54E-2d's historical lifecycle evidence. Stage 54E-4a is reviewed green and Stage 54E-4b implements the forward contract: same-context Restart/new game preserves transient current view; one composite Reset View restores complete mode-specific canonical view; Fit View completes existing pending outer-orbit targets before fitting, without choosing a new orientation or changing `B`/`L`/layout (see section 6 of `camera_gui_preset_semantics.md`); named IDs are stateless actions; flat orthographic 2D and replay-owned reset/fit are explicit; Live-4D `B`, `L`, layout, outer mount/reflection, and framing remain separate; and context exit/re-entry clears/rebuilds transient state. Current view remains excluded from gameplay coordinates, legality, deterministic identity, setup, and persistence. Stage 54E-4b is ready for focused visible review. No authority transfer or establishment occurs. |
| Live one-piece next preview | Inherited deterministic queue owner for piece selection; Godot/GDScript for presentation | Native sessions expose the observational shape query defined by `next_piece_preview.md`. Godot owns the shared 2D/3D/4D thumbnail and HUD placement and must not infer queue order or mutate RNG. No authority transfer occurs. |
| Live authoritative ghost piece | Existing deterministic drop/collision owner for landing; Godot/GDScript for presentation | Native hard drop and the read-only query share `hard_drop_destination` as defined by `ghost_piece.md`. Godot owns visibility, settings, basis-aware projection, and styling only. No authority transfer or establishment occurs. |
| Authoritative one-slot Hold (`AE-0055`) | Native C++ live sessions under `authoritative_hold.md` | Native owns held identity, lifecycle legality, transitions, queue/RNG and canonical-spawn consequences, snapshots, and hashes. Godot owns the `C` affordance, semantic dispatch, and HOLD presentation over pure native queries. Python has no competing Hold authority. |
| New deterministic core behaviour without a Python predecessor | Owning native C++ subsystem named by its contract | Examples may include Hold transitions, challenge predicates, and later shared geometric evaluation. |
| Challenge and campaign content | Versioned declarative data | Runtime implementations validate and execute the content but do not silently redefine it. |
| Challenge flow, hints, progress, and Explorer interaction | Godot/GDScript | Deterministic success predicates may be native. |

## Inherited Python reference authority

Python remains reference authority only for existing behaviour that:

1. originated in the Python implementation;
2. remains intended product behaviour;
3. has not received a completed authority transfer;
4. has not been explicitly retired.

This bounded claim does not mean:

- every new feature must first exist in Python;
- every Godot feature requires Python parity;
- Python owns new presentation semantics;
- the future Explorer or challenge campaign must be mirrored in Python;
- new native systems require an artificial Python predecessor.

## Godot product and presentation authority

Godot is the product-shell direction and owns:

- menus, scenes, and setup interaction;
- input routing and control presentation;
- animation and rendering;
- 3D camera orientation;
- 4D presentation/view basis;
- shared 4D slice-local orientation;
- canonical local board geometry with distinct strict-cell and continuous-point
  mapping across 2D/3D/4D, plus separate canonical-extent-consuming,
  anchor-only 4D slice layout;
- slice labels and basis-transition presentation;
- HUD, guidance, hints, and campaign navigation;
- accessibility and product usability;
- Explorer shell and interaction;
- visual diagnostics.

Within that authority, presentation parameters and profile composition follow
`docs/architecture/presentation_parameter_contract.md`. Parameter ownership is
declarative and exactly one owner per ID; consumers may compose accessibility
minimums but may not claim a second semantic owner. The existing settings store
is the only preference writer, and applying a detached profile is not a native
or gameplay operation.

Named profile artifact lifecycle follows
`docs/architecture/presentation_profile_library.md`. The library is the only
named-artifact writer and owns storage identity/lifecycle, while delegating all
payload validation and value completion to `PresentationProfile`. It neither
persists ordinary settings nor becomes a parameter-semantic owner.

Live presentation design instrumentation follows
`docs/architecture/live_presentation_designer.md`. The Designer consumes this
authority; it does not add a second inventory, make experimental values
persistent, or acquire presentation semantics. Its A/B/reset orchestration and
cockpit/input behavior remain inside Godot product-shell authority.

Systematic evaluation, durable comparison evidence, and nomination export follow
`docs/architecture/design_evaluation_laboratory.md`. The laboratory may freeze
and compare detached profiles only through the existing application seam. It may
select/reconstruct existing deterministic states, but it cannot reinterpret
gameplay, camera, basis, slice-layout, property, catalog, or profile-library
authority, and an exported proposal is never self-promoting.

Local cell, finite continuous point, extent, grid, and boundary structure follows
`docs/architecture/canonical_local_board_presentation_geometry.md`. Renderers
may vary projection, materials, visibility, labels, and camera framing, but
must not recompute dimensional board geometry or merge a 4D slice anchor into
the local volume.

Godot may consume inherited or native deterministic core state. It must not
reimplement inherited gameplay, topology, scoring, or replay semantics in
presentation glue.

Stage 54D-3 Hold follows `docs/architecture/authoritative_hold.md` and
`AE-0055`. Godot dispatches only the semantic `hold` command and renders the
native held-piece/availability queries through the shared thumbnail pipeline.
It must not infer legality, retain a parallel held piece, consume queue state,
or choose a spawn pose. Hold never mutates the Godot view/control frame.

## Native C++ / GDExtension status

The 2D Explorer exposes native candidate single-domain transport, including
bounded, periodic, twisted and positive adjacent-edge Sphere profiles. Godot
owns selection, presentation and controls; it does not compute topology truth.
The current RDS §2.5 free-cellwise amendment and
`explorer_topology_piece_transport_contract.md` govern
`explorer-piece-transport/1`: every cell receives the same canonical board-axis
step, frames accumulate as metadata, duplicate destinations reject atomically,
and recorded Undo restores the exact semantic source snapshot. The retired
probe/coincident-occupancy description is superseded. This does not transfer
inherited topology authority or complete T2 acceptance. AE-0056 remains limited
to the retained disk-double compatibility path.

The bounded Godot practice Explorer composes the existing native geometry,
bounded-pose and topology-step query providers under
`bounded_practice_explorer.md`. Its detached pose, inspection and input adapter
adds no inherited gameplay authority; camera, basis and renderer ownership is
unchanged. `SliceBasis4D` also owns Explorer-only free inspection over all six
view planes (including XY/YZ/YW); ordinary Play retains its +Y-fixed basis.

Native code contains parity-backed implementations and query/session surfaces,
including accepted plain bounded gameplay and deterministic geometry and
legality/topology diagnostic slices. Stage 53B owns strict implementation of
the native topology profile and resolver-query transport boundary described in
`native_topology_transport.md`; this is transport implementation ownership, not
topology semantic authority.

For inherited behaviour, native authority changes only through an explicit
transfer record.

For genuinely new deterministic behaviour, native authority may be established
directly through the authority-establishment rules in
`docs/architecture/authority_transfer_protocol.md`.

## Existing-behaviour transfer

An inherited subsystem receives transferred authority only when:

1. the current Python/reference owner and observable behaviour are identified;
2. versioned traces, fixtures, or equivalent conformance evidence exist;
3. the candidate implementation passes the documented comparison under
   `docs/architecture/parity_protocol.md`;
4. Godot or adapter code does not duplicate the semantics;
5. fallback/reversion is documented;
6. an explicit transfer record has status `transferred`;
7. this map records the change;
8. governance validation passes.

Parity evidence alone, successful native execution, type safety, or successful
Godot display does not transfer authority.

## New-behaviour establishment

A capability with no prior authority does not require a fictional transfer from
Python.

Its authority is established when:

1. a normative RDS, specification, schema, or versioned contract exists;
2. the implementation and data owners are named;
3. semantic and presentation boundaries are explicit;
4. deterministic conformance tests exist where applicable;
5. persistence and compatibility rules are documented where applicable;
6. no competing truth implementation remains;
7. an establishment record has status `established`;
8. this map records the owner.

## Migration and product routing

Use durable work categories rather than loading every completed slice:

- inherited parity implementation: `docs/architecture/parity_protocol.md` plus
  the selected subsystem contract, fixtures, and tests;
- parity evidence review: promotion gates and affected comparisons;
- inherited authority transfer: transfer protocol, evidence, fallback, and this
  map;
- new authority establishment: normative contract, owner, conformance evidence,
  establishment record, and this map;
- Godot product work: professional programme plus the owning product and visual
  authorities;
- topology migration: current topology authority, canonical contracts,
  Python-reference runtime, native transport/query surfaces, and tests.

## Forbidden shortcuts

- Reimplementing inherited semantic truth in GDScript or adapter glue.
- Rewriting Python behaviour for port convenience without an explicit product
  change.
- Duplicating topology, movement, collision, gravity, scoring, replay, or trace
  utilities.
- Treating parity evidence as authority transfer.
- Claiming universal Python authority over a feature that has no Python
  predecessor.
- Creating a Python mirror solely to satisfy an obsolete oracle requirement.
- Establishing new native authority without a normative contract and tests.
- Letting Godot presentation define inherited game-rule semantics.

Large Debug Blocks: the piece module (AT-0001) owns the opt-in board-relative debug recipes; `pieces/config/debug_blocks.json` owns recipe data. Contract: `pieces/docs/contract.md`. Production/Python authorities are otherwise unchanged.

AE-0057 AV6 detached presentation simulation: native EndgameField owns the bounded deterministic release defined in `av6_endgame_release.md`; Godot owns continuous projection and batching. No gameplay or Explorer authority transfer; Python endgame is a reference, without a full-parity claim.

AV7/AV8 extends the same AE-0057 boundary through
`av7_av8_boundary_lifecycle.md`: config selects confined/mixed/escape policies,
Godot persists the choice and owns projection/lifecycle, and native retirement
preserves stable source identities. No new gameplay or topology authority.

AV9 executes Godot-owned continuous projection descriptors and multi-part buffer
packing in the thin native adapter for AE-0057. Godot retains the formulas,
layout/basis/camera choices and the reference oracle; native field integration
is unchanged. Batch conformance and lazy snapshot compatibility are defined in
`av7_av8_boundary_lifecycle.md`; no gameplay/Explorer/Python authority transfer.
