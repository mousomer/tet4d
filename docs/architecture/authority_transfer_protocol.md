# tet4d Authority Transfer and Establishment Protocol

This document defines two distinct operations:

1. **authority transfer** for inherited behaviour that already has an owner;
2. **authority establishment** for genuinely new behaviour with no predecessor.

This document does not move or establish authority by itself.

## Relationship to other documents

- `docs/architecture/authority_map.md` records current subsystem authority.
- `docs/architecture/parity_protocol.md` defines reusable parity evidence.
- The first subsystem parity pilot is evidence only and must not be recorded as
  an authority transfer. Its detailed record remains in
  `docs/architecture/first_subsystem_parity_pilot.md`.
- `docs/architecture/parity_pilot_audit_and_promotion_gates.md` defines the
  reusable promotion gate for inherited parity work. The pilot and its audit
  are evidence-only material; they are not transfer records.
- `docs/architecture/parity_evidence_package_review.md` reviews parity evidence
  packaging. Evidence-package reviews are not transfer records.
- `docs/architecture/trace_schema_version_normalization_parity.md` records a
  specific inherited parity result. It is not a transfer record.
- other promotion-gate and evidence-review documents provide supporting
  evidence only.
- `docs/plans/professional_godot_game_programme.md` defines the product sequence
  that creates new authority needs.
- `tools/governance/validate_authority_transfer.py` validates recorded claims
  where supported by the current schema.

Evidence packages, parity reviews, implementation success, and product use do
not change authority without the required record and authority-map update.

## 1. Authority transfer

Authority transfer applies when another implementation replaces behaviour that
already has an accepted owner.

The common current case is movement from an inherited Python-reference
subsystem to native C++.

### Transfer rule

A subsystem may receive transferred authority only when:

1. the current authority is named;
2. the exact observable behaviour is scoped;
3. relevant parity or conformance evidence exists;
4. comparison commands are documented;
5. known exclusions are documented;
6. the fallback/reversion path is documented;
7. the candidate does not depend on duplicate semantic glue elsewhere;
8. `docs/architecture/authority_map.md` is updated;
9. the transfer record status is `transferred`;
10. required governance validation passes.

Parity is necessary for inherited behaviour but is not sufficient by itself.

### Transfer statuses

Allowed transfer statuses:

- `candidate`
- `blocked`
- `ready`
- `transferred`
- `retired`

Only `transferred` changes authority.

### Required transfer record fields

| Field | Required | Meaning |
| --- | ---: | --- |
| `id` | yes | Stable transfer ID |
| `operation` | yes | `transfer` |
| `subsystem` | yes | Exact semantic subsystem |
| `current_authority` | yes | Accepted owner before transfer |
| `candidate_authority` | yes | Proposed new owner |
| `scope` | yes | Exact behaviour covered |
| `reference_implementation` | yes | Existing implementation or contract used as reference |
| `golden_fixtures` | yes | Traces, fixtures, or equivalent conformance evidence |
| `comparison_command` | yes | Command that compares candidate with reference |
| `known_exclusions` | yes | Behaviour not covered |
| `fallback_path` | yes | Reversion or compatibility path |
| `authority_map_update` | yes | Required map change |
| `validation` | yes | Required validation command(s) |
| `status` | yes | Transfer status |
| `notes` | no | Additional context |

The field is named `reference_implementation`, not `python_oracle`, because an
inherited subsystem may eventually transfer from an owner other than Python.

## 2. Authority establishment

Authority establishment applies when a new capability has no accepted
predecessor.

Examples include:

- new Godot 4D presentation-basis state;
- Explorer Y/slice basis exchange;
- new Hold gameplay if no existing authoritative implementation is found;
- challenge predicates and campaign rules;
- future native physics beyond the inherited explosion model.

A new capability must not be implemented in Python solely to create an oracle.

### Establishment rule

A new subsystem may receive established authority only when:

1. the capability is demonstrably new rather than an undocumented rewrite of
   inherited behaviour;
2. a normative RDS, specification, schema, or versioned contract exists;
3. the implementation owner is named;
4. any declarative-data owner is named separately;
5. deterministic and presentation boundaries are explicit;
6. conformance tests exist where the behaviour is deterministic;
7. persistence, replay, compatibility, and versioning rules are documented
   where applicable;
8. fallback or safe-failure behaviour is documented where relevant;
9. no competing truth implementation remains;
10. `docs/architecture/authority_map.md` is updated;
11. the establishment record status is `established`;
12. required governance validation passes.

Authority establishment does not require Python parity when no Python behaviour
exists.

### Establishment statuses

Allowed establishment statuses:

- `proposed`
- `blocked`
- `ready`
- `established`
- `retired`

Only `established` creates authority.

### Required establishment record fields

| Field | Required | Meaning |
| --- | ---: | --- |
| `id` | yes | Stable establishment ID |
| `operation` | yes | `establishment` |
| `subsystem` | yes | Exact new subsystem |
| `normative_contract` | yes | Owning RDS, specification, or schema |
| `implementation_authority` | yes | Code/runtime owner |
| `data_authority` | conditional | Versioned data owner where separate |
| `scope` | yes | Exact behaviour covered |
| `semantic_boundaries` | yes | Deterministic versus presentation ownership |
| `conformance_evidence` | yes | Tests, fixtures, validators, or review evidence |
| `compatibility_rules` | yes | Persistence/replay/versioning impact or `none` |
| `known_exclusions` | yes | Behaviour not covered |
| `safe_failure_or_fallback` | yes | Failure/recovery policy or `not applicable` |
| `authority_map_update` | yes | Required map change |
| `validation` | yes | Required validation command(s) |
| `status` | yes | Establishment status |
| `notes` | no | Additional context |

Every active record row must contain substantive values for all required
fields, regardless of status. Use the deferred-candidate prose section while
implementation, compatibility decisions, or evidence are not yet concrete.
Do not create placeholder `proposed` or `ready` rows merely to reserve an ID.

## 3. Mixed subsystems

A product feature may combine several authorities.

For example, a challenge feature may use:

- versioned declarative data for challenge content;
- native C++ for deterministic success predicates;
- Godot for instructions, hints, progress, and campaign navigation;
- inherited gameplay semantics that remain Python-reference until transferred.

The Stage 54D modern gameplay baseline is another mixed feature:

- next-piece preview is Godot presentation of inherited queue state;
- ghost rendering is Godot presentation over an inherited authoritative
  landing query;
- Hold introduces new deterministic state and requires authority establishment
  when its implementation contract and evidence are concrete.

Do not force such a feature into one monolithic owner.

Record the boundaries explicitly.

## 4. Presentation authority

New presentation behaviour may be Godot-authoritative from inception when it
does not redefine inherited deterministic semantics.

Examples include:

- camera orientation;
- 4D view/presentation basis;
- slice layout and labels;
- transition animation;
- next-piece and Hold thumbnails;
- ghost rendering over an authoritative landing result;
- challenge UI and hints;
- Explorer controls and diagnostics.

Where presentation uses shared exact mathematics, a native deterministic
utility may own the transform while Godot owns user-facing state and animation.

## 5. Transfer and establishment records

No authority changes are active unless a record below has the terminal status
for its operation and the authority map agrees.

### Active transfer records

| id | operation | subsystem | current_authority | candidate_authority | scope | reference_implementation | golden_fixtures | comparison_command | known_exclusions | fallback_path | authority_map_update | validation | status | notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| AT-0001 | transfer | piece definitions, piece configuration and piece building | Python reference `src/tet4d/engine/gameplay/pieces2d.py` and `pieces_nd.py` with `config/gameplay/piece_sets_nd.json`; native `plain_piece_catalog` for the native catalogue and Large Debug Blocks with `config/gameplay/debug_blocks.json` | independent piece module `tet4d_pieces` in `pieces/` (contract `pieces/docs/contract.md`) | every piece set's shapes, names, colour ids, labels, options and defaults; config validation; lifting and embedding; seeded random connected cells; debug rectangles; Large Debug Block expansion; the native catalogue the core adapts | pre-module `pieces2d.py`, `pieces_nd.py` and `plain_piece_catalog.cpp` at master 07785fd6 | `pieces/tests/fixtures/catalogue_python_v1.json` and `catalogue_native_v1.json`, dumped from the reference before the move | `bash pieces/verify.sh` | piece order, bag and seeds; spawn; rotation, movement, gravity and locking; colours; Explorer piece transport; legacy trace shapes in `plain_2d.cpp` and `plain_nd.cpp` | revert the change: consumers keep their names through re-exports in `pieces2d.py` and `pieces_nd.py` and the adapter in `plain_piece_catalog.cpp`, so restoring the old files is self-contained | matrix row for AT-0001 and the Large Debug Blocks note | `bash pieces/verify.sh`; `./scripts/test_godot_tet4d_core.sh`; `CODEX_MODE=1 ./scripts/verify.sh` | transferred | PR 0 of the debug-block plan; no visible change. Both runtimes live in the module and a parity test holds them equal |

### Active establishment records

| id | operation | subsystem | normative_contract | implementation_authority | data_authority | scope | semantic_boundaries | conformance_evidence | compatibility_rules | known_exclusions | safe_failure_or_fallback | authority_map_update | validation | status | notes |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| AE-0054 | establishment | professional live-board setup admissibility and extent validation | `contracts/board_extent_contract_v1.json`; `docs/architecture/topology_aware_board_extent_contract.md`; RDS 2.3 | Native C++ `board_extent_contract`, shared production catalogue, and checked GDExtension boundary | Versioned board-extent JSON and generated bindings | professional 2D/3D/4D axis envelopes, bounded-profile admission, product volume, and tuple-level board-shape/piece-set/rank/spawn compatibility with structured validation | Native owns this new admission rule; Godot owns setup interaction; Python general engine remains outside the envelope; topology seam and gameplay semantics remain unchanged | generator tests; native board-extent contract tests; configured-session regressions; Godot checked-boundary, editable-draft, and persistence-migration tests | schema 3 persists only native-validated concrete shapes; schemas 1/2 remain readable and migrate preset IDs to candidates; valid live setup/hash/replay/trace behaviour is unchanged; parameterized construction uses checked factories and configure APIs | topology semantics, movement, rotation, collision, gravity, scoring, bag semantics, replay/trace/hash rules, Strip, and Möbius | invalid setup returns ordered errors before construction or mutation; no default-size fallback; source adapters recover before validation | authority matrix row for AE-0054 | generator `--check`; native build/tests; Godot verification; project-contract validation; full repository gate | established | Axis bounds do not imply every piece set fits every shape; this establishes tuple-level admission only and does not transfer topology or the gameplay loop. |
| AE-0055 | establishment | authoritative deterministic one-slot Hold | `docs/architecture/authoritative_hold.md`; Stage 54D-3 programme contract | Native C++ `Plain2DSession` and `PlainNDSession` | Existing production piece catalogues; no new data schema | all production 2D/3D/4D live piece sets; held identity, once-per-lifecycle legality, queue/RNG effects, canonical respawn, blocked-spawn game over, restart, snapshot, and hash | Native owns Hold truth and consequences; Godot owns edge-triggered `C` input, shared-thumbnail presentation, and help; queue, randomizer, spawn/collision, Ghost, view, and preview geometry owners remain unchanged; Python is not mirrored | transition-table native tests; registry-driven production-piece tests; deterministic replay/value-restore and query/hash checks; GDExtension transport; Godot HOLD/NEXT/Ghost/input/cockpit tests; real-window 2D/3D/4D review | fixed trace/replay schema unchanged because it does not serialize live sessions; historical fixtures contain no Hold and retain results; older setup data starts empty/available; live hashes intentionally add held identity and availability | setup toggle, multiple slots, buffering, queue redesign, new pieces, scoring, rotation, projection, topology, Explorer, and Stage 54G polish | rejected Hold is a deterministic no-op; incoming pieces use ordinary canonical spawn and `spawn_blocked`; reset reconstructs empty/available state | authority matrix row for AE-0055 | native tests; keybinding/sanitation; pinned Godot 4.7.1; project-contract validation; full repository gate | established | Godot JSON is presentation transport; native session value copies preserve complete deterministic state. HOLD reuses the Stage 54D-1 model/renderer. |


| AE-0056 | establishment | closed 2D disk-double Explorer transport | `docs/architecture/explorer_surface_runtime.md`; `docs/rds/RDS_EXPLORER_TOPOLOGIES.md` section 13 | Native C++ Explorer piece runtime | `explorer-piece-domains/2` closed two-chart contract; existing bounded canonical v1 chart data | domain-aware unit steps, reflected normal frames, unique domain/coordinate occupancy, source-bound inverses, coherent one-chart quarter turns, atomic commit and Retry for `sphere_double_2d` | Native owns this new disk-double operation; inherited single-domain topology remains provisional; Godot owns chart labels, display layout and controls; certification is not a transport result | `explorer_surface_tests.hpp` signed-boundary expectations, degenerate extents, cross-domain collision and eight-frame fixed-seed sequences; T1 rotation fixtures; `test_explorer_surfaces.gd` and `test_practice_explorer.gd` bridge/render/Play isolation | separate semantic version and new preset ID; historical `sphere_2d` and canonical v1 bytes retain meaning; no persisted live-session reader or gameplay identity changes | arbitrary domain graphs, S³/S⁴, general serialization, mathematical certification promotion, inherited topology transfer and human learnability | failed proposals/commits preserve the envelope; unsupported representations reject; rollback disables the closed preset without rewriting legacy profiles | authority matrix row for AE-0056 | `./scripts/test_godot_tet4d_core.sh`; extension build; pinned Godot gate; `CODEX_MODE=1 ./scripts/verify.sh` | established | Establishes only the new deterministic disk-double mechanics; it does not complete T2/T6 or certify all catalog claims. |

| AE-0057 | establishment | detached cell-extent swept fixed-step endgame field | `docs/architecture/av6_endgame_release.md`; reviewed AV0/AV6 contract | Native C++ EndgameField | config/ui/gameplay_feedback.json endgame_release | canonical 2D/3D/4D release positions/velocities, seeded launch, fixed steps, extent-aware swept bounded contacts and explicit resource failure | Native owns only this new bounded presentation field; Godot owns continuous projection and batching; Python gameplay and Explorer remain unchanged | endgame_field_tests.cpp; boundary_cases.json; test_endgame_boundary_fixtures.py; test_endgame_release.gd native/API/app/GPU tests | Ephemeral state is not persisted or serialized in gameplay/replay hashes; no saved-game/schema migration; generation replacement cancels old fields | Full Python simulator parity, escape, topology seams, pairwise collisions, spin and broad device/capacity acceptance | Invalid input or exhausted contact budget cancels the effect and restores static final cells; restart remains immediate | AE-0057 bounded release row in authority_map.md | Native build/core tests; fixture tests; Godot canonical verification; full repository gate; authority validator | established | Extent-aware swept fixed-step presentation is a new bounded contract, not transfer of the general inherited Python explosion simulator. |

## 6. Deferred candidates

Prose candidates do not change authority.

Potential inherited transfer candidates include:

- bounded board/piece state transition;
- bounded movement and rotation legality;
- gravity and drop/lock progression;
- scoring and clear transitions;
- topology resolution;
- trace/replay normalization helpers;
- existing explosion stepping.

Potential new establishment candidates include:

- Godot 4D view-basis state;
- Explorer complete camera/basis controls;
- challenge content schema;
- deterministic challenge predicates;
- future physics beyond the inherited explosion model.

Stage 54D-3 completed the Hold establishment as `AE-0055`; it is no longer a
deferred candidate.

Do not transfer or establish the full gameplay loop, full topology system,
Explorer, or challenge campaign as one undifferentiated subsystem.

## 7. Forbidden claims

Do not:

- claim authority from parity evidence alone;
- claim universal Python authority over a new capability;
- create a Python mirror solely to satisfy an obsolete oracle rule;
- label runtime implementation ownership as semantic authority without the
  appropriate record;
- establish new native authority without a normative contract and tests;
- let Godot presentation silently redefine inherited gameplay or topology
  semantics;
- leave the authority map inconsistent with a terminal record.
