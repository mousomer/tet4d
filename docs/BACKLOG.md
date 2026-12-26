# Tet4D Open Work

- [x] Integrate #277, #278 and #279 under K1. Share 58 VIEW commands across
  six contexts, including 3D Play Look and Zoom, with clickable controls,
  stable default disclosure and single history recording.

## Post-0.10.0 delivery · 15 December 2026

Follow the [manifest](plans/post_010_delivery_manifest.json) and
[delivery inventory](plans/audits/designer_session_closeout.md).
Update both when dependencies or evidence change.

- [x] Controls K2: Explore VIEW layout, 2D gestures, platform key labels and guide texts from the K1 table. K3 changes the keys; K4 adds the 2D camera keys.
- [x] Explore 3D/4D Piece and Space pages use the free helper-column height before they scroll; `test_explorer_page_height.gd` covers both reference windows.
- [x] Controls K4: free 2D camera, 90° steps, Front/Back, pan keys, held view keys, inspection everywhere, exact view turns in Explore 2D/3D.
- [x] Controls K5: free pitch, 90° steps, Plan/Bottom, measured depth cues and saved views in Explore 3D/4D.
- [x] Controls K6a: View/Board movement choice in Explore, saved apart from Play.
- [x] Controls K6b: Play 3D/4D tilt without limits by default; Tilt Lock in Settings restores the limits (owner, 2026-12-25, without the timed trials).
- [x] 4D Top, Iso and Opposite Iso look down on the board, and `I`/`K`, `O`/`L` and mouse drag turn it as in 3D (owner approved); `test_tilt_direction.gd` measures the drawn board.
- [ ] Controls K7: repository, Godot, native, guide and macOS package checks passed with bounded Play tilt, before free tilt became the default ([evidence](plans/controls_release_evidence.md)). Still open: Windows and Linux, and real-keyboard checks.
- [x] Play 3D XZ turns on `1`/`2`, one VIEW option per row, and games kept when `Tab` changes dimension (owner playtest, 2026-12-25).
- [ ] Controls after K5: pan keys in Play 3D/4D (these change the locked cockpit, so ask the owner first), and room for pan in Explore 4D's VIEW panel.
- [x] `balanced_4d` is the default 4D piece set (owner, 2026-12-26; measured in `pieces/bench/README.md`). `five_cell_4d` and `standard_4d_5` stay selectable, and a saved `standard_4d_5` moves to the new default once.
- [x] `standard_4d_6` and `standard_4d_7` are selectable in 4D (owner, 2026-12-26). The bench rates both far harder than the other sets.
- [ ] Apply `20261226040000_history_piece_sets.sql` and `20261226190000_history_large_piece_sets.sql` in `supabase/migrations` to the hosted database before releasing a build with those sets. Where the backend is installed, also run `backend/tools/install.mjs --update`; both steps are tested locally only.
- [ ] Piece Lab in the game: a pieces screen, then playing a set file from the lab ([plan](plans/piece_lab_in_godot.md)).
- [x] K1 (#283) Check Play and Explorer defaults independently across all six contexts and correct Explorer soft-drop rejection metadata. Retire duplicate Z/X registrations while preserving the cockpit snapshot.
- [x] TD-A baseline merged in #268.
- [x] P0 Integrate #269, #270 and #271.
- [x] P0 Diagnose #271 failed gates (unassigned macOS runner, not code) and
  reconcile Claude's Faint candidate with the numeric policy (c3f36a10, 0c0b48fa).
- [ ] P0 Review sidecars and retire eligible branches and worktrees under
  the [cleanup plan](plans/cleanup_master_plan.md).
- [x] P1 Incorporate independent audio evidence #272 in #288; device follow-up remains under AV9 acceptance.
- [x] Reviewed #276 against AT-0001. Generator budgets stay in the piece module.
- [ ] P1 Record [Game and Designer acceptance](plans/game_designer_acceptance.md)
  including Mac controls, camera, settings, presets, audio and baseline sheets.
- [ ] P1 Obtain Claude's [Concept C review](plans/gameplay_focused_cockpit_c.md).
  Decide on a prototype, test VIEW opacity widgets and retain A/B until a decision.
- [ ] P2 Close remaining TD-B through TD-G evidence in the delivery inventory,
  including scanner coverage, duplication, serialization, platform performance
  and integrated baseline approval.

## Playable game goal (owner, 2026-12-25)

- [x] Deal a new piece order every game, add a short lock delay, slim the guide
  so the first screen shows a bigger board, and replace developer wording.
- [x] Move the engine baseline to Godot 4.8 ([audit](plans/audits/godot_4_8_upgrade_2026-12-25.md)).
- [x] Rerun the Windows export on the 4.8 templates and package the game, not
  only the Designer, as one test folder (`build_windows.sh --product godot_game`).
- [ ] Run that folder on a Windows PC and record the result.
- [ ] Rerun the Android and iPadOS exports on the 4.8 templates.
- [ ] On those three builds, check by hand that Android Share writes the picked
  archive and that a Windows save blocked by another program keeps the old
  file. Headless tests cover both with stand-ins only.

## Numeric governance

- Open shared harness enforcement and fleet evidence per [handoff](plans/harness_numeric_ownership_handoff.md). Tet4D covers camera limits and opacity propagation locally.
- [x] Locked-opacity invalid-config cases derive from the registry spec and
  test range and order separately (b4cddd5b).
- [x] Preferred-view saves enforce the byte budget the reader applies (3339b912).

## Reference cleanup follow-up

[Remaining production cleanup](plans/cleanup_master_plan.md#remaining-production-cleanup) is planned. Reconcile the 813 historical matches against current symbols before stage 1.

Keep regression inputs and expected constants in `test/configuration/`. Retain native compile-time checks and independent test expectations.

Keep Playbot policy positions compatible and menu row identities independent of user-supplied copy. Preserve separate piece budgets and trail controls.

Topology Lab uses runtime binding snapshots directly. HUD weights are validated on load and endgame ranking uses the canonical cell key.
Shared selectors, probe frame validation, bot evaluation and native clear tiers
now have common implementations. Menu copy and replay emission use existing configuration owners. Retain the public compatibility arguments.
Review remaining layout and palette literals with the visual owners before
changing defaults. Keep the separately maintained governance pack upstream.

## Bot planning budget

Decide whether the editor (2–220 ms in steps of two) should offer every
stored budget (integer ≥1 ms). Mode defaults vary. Preserve both contracts
and planner timing pending a product decision.

## AV9 acceptance and review

- [ ] Recheck [abrupt WAV teardown](design/audio_lifecycle_evidence.md) on an
  audio-enabled device and after Godot upgrades. Headless warning reproduced
  without Tet4D. Settled playback references did not accumulate over 90 drops.
- Owner sound/appearance acceptance remains open.
- Other-device acceptance remains open; same-device automated evidence does not
  establish acceptance on other hardware.
- PR #262 is merged into design (`5aa0283f`) and ships in 0.10.0.
- Scope and evidence limits: `docs/design/av9_recovery.md`.

## Post-0.10.0 technical debt

- [x] Extract the independent piece module (PR 0, #276): move ND shape data,
  debug recipes and catalogue ownership into `pieces/` (AT-0001); retain runtime parity fixtures.
- [ ] Complete static piece configuration unification (PR 1): externalize the
  remaining duplicated classic 2D shapes, debug spans and set metadata, and
  make Godot setup discover supported sets from the runtime capability owner.
  Preserve gameplay and language-independent data before new piece families;
  follow the [programme](plans/professional_godot_game_programme.md#configuration-independence-and-static-piece-catalog-debt)
  and [binding governance](governance/CONFIG_AND_GENERATED_DATA.md#constants).
  Retire obsolete adapters only after their actual compatibility obligations end.
- [ ] Continue [Game-first Designer separation](architecture/live_presentation_designer.md).
  Game owns shared cockpit placement. Designer adds a panel host, explicit
  Arrange mode and Play Preview. Review panel ergonomics on target devices
  before extending configuration and presets.
- [x] Remove the four-extractor cycle and guard the [C1 dependency direction](plans/audits/td_foundation.md)
  with a transitive graph test and all-family frame coverage.
- [ ] Independently review B1 prompts and [TD-A scoring key](plans/audits/post_010_technical_debt.md),
  then run paired trials before considering retrieval automation. Retain the
  E1 restore evidence and explicit named-ref recovery procedure.

Updated: 2026-12-15
Scope: active work, explicit deferrals, and near-term acceptance boundaries.

- Owner playtest: confirm restored level progression and gravity acceleration
  in ordinary 2D/3D/4D games. The native calculation follows the Python leveling
  oracle. Godot uses it for the current-level HUD and cadence. Configuration
  shipped under Game Setup → Advanced Game (#250, #266). Learning stays separate.

Git branch/worktree cleanup follows the sanitation exemption in
`docs/governance/VERIFICATION.md`. The pre-push hook exempts branch-deletion-only
pushes; accompanying content changes retain their normal gate. Recovery copies
preserve unfinished work and agent logs outside tracked source.

Replay-spacing acceptance compares each host with canonical geometry for its
own board extents, while retaining the live/replay/live restoration checks.

Branch creation/reuse and publication require a distinct purpose note under
`docs/governance/CHANGE_GOVERNANCE.md`. Permanent reasons live in the README;
temporary reasons stay in PR/task records after branch deletion. Review reason
notes alongside scope and closure conditions instead of inferring purpose from
branch names, routes or work types.

Branch-note enforcement uses shared Git creation/push hooks installed by
`scripts/install_git_hooks.sh`. Missing/incomplete notes and normalized duplicate
scope/reason pairs block the affected creation or push; deletion stays exempt.
Keep the installed snapshot current after hook changes. Semantic paraphrases
and GitHub web/API branch creation remain outside this client-side check.

Completed chronology is recoverable from Git, merged PRs, CI, and
`docs/history/`. Programme sequencing and long-horizon intent live under
`docs/plans/`; this file does not duplicate either layer. Earlier detail is in
`docs/history/backlog_archive_2026-07-30.md`.

## Current Authority

- Product programme: `docs/plans/professional_godot_game_programme.md`
- Spatial-learning study plan: `docs/plans/spatial_intuition_research_plan.md`
- Product behaviour: relevant `docs/rds/*`
- Architecture: `docs/ARCHITECTURE_CONTRACT.md` and
  `docs/architecture/authority_map.md`
- Authority transfer: `docs/architecture/authority_transfer_protocol.md`
- Forward Explorer topologies: `docs/rds/RDS_EXPLORER_TOPOLOGIES.md`
- Legacy Python Topology Playground: `docs/architecture/topology_playground_current_authority.md`
- Human governance: `AGENTS.md` and the six owners under `docs/governance/`
- Machine governance: `config/governance/project.json` (routes, execution
  profiles and scenarios) and `config/project/policy_pack.json` (unmigrated
  facts)

## Active Work

- Keep the [combined preview checklist](design/combined_av1_av8_preview.md)
  for outstanding playable checks. Integration landed in 81ad6e2b and #262.
  Preserve mixed/confined/escape behavior, cleanup, source identity and audio
  checks under the [AV plan](plans/gameplay_audiovisual_feedback.md).
  Compare [AV7/8 workloads](design/av7_av8_rendered_resources.md) with
  [recovered AV9 evidence](design/av9_recovery.md) before further tuning.
  Visual quality, capacity on other hardware and GPU timing remain unproven.
- Design reconciliation (owner 2026-12-06): A default and B selectable are
  approved for this stage; supersede the old 190/200 decision. Review legacy
  requirements and adapt acceptance under the graphical adoption plan; no
  blanket legacy 56H/56I gate.
  Individual review is now recorded in
  [the legacy audit](plans/audits/design_ab_legacy_requirements.md) (L/H/V/E/C IDs);
  adapted baseline sheet S1–S6 remains unexecuted. C01/C02/C04/C05 visual
  dispositions and C06 configuration disposition remain open; C03 Designer
  snapshot refresh stays outside ordinary Play/P5 unless that path is touched.
  Audit completion does not close AV0 or claim human/runtime acceptance.

- Review Concept B at 440 × 330 points with larger five-slice labels and the
  keyboard-accessible board and objective details.

- P3 compact cockpit: review the small-window grouped Concept A legend and
  verify navigation, status actions and helper scrolling on small displays.
  Include live camera fitting in flicker regression coverage.

- P3 Settings: cover saved-theme reselection through the real dropdown after
  Apply Live changes the presentation.

- [x] Reconcile P4 with K1. Retain W slices, board-first sizing and the
  shared VIEW controls. Explorer keeps the chosen page across dimensions.
- [ ] Playtest Space visibility and compact VIEW controls on physical devices.

- P3 review: recover board height, lock standard-window legend visibility,
  highlight Start and retain full-size Ready and seeded midgame evidence for
  both layouts, with vertical spatial key pairs and inline glyphs in A, board-first brightness, and the
  grouped legend in B.
  Preserve live-only tighter W spacing and the 1280 × 720 3D allocation
  floor when integrating the reviewed cockpit refinements.

- Graphical language P3 is implemented on design: review direct cockpit launch,
  fresh Play · 2D, restored Play/Explore mode and dimension, explicit Start,
  and both Concept A/B layouts against the real captures and adoption plan.
  Explorer 2D shared-mapper reconnection is integrated; manual review remains.

- Visual cleanup and branch reconciliation: follow
  `docs/plans/visual_cleanup_completion.md`: records are reconciled and master is
  integrated into design. Stage 59 and remaining baseline defects, human acceptance and
  delivery. P4 is experimental implementation pending owner playtest, not an
  accepted replacement for W-slice identity. Preserve Tron elements as a future
  graphical language (owner direction 2026-12-03); Luminous integration and
  retirement of the old `tron` theme ID do not retire that direction.

- [x] Adopt canonical distribution 1.8.4 / runtime 1.0.4 (release manifest
  `356b35d2`), the reviewed successor to 1.8.2: durable operation identity and
  start receipts, scoped run accounting across entry points, conservative recovery
  from damaged records. Governance-only bytes; the unchanged full product gate
  still applies.
- [x] Adopt canonical distribution 1.8.2 / runtime 1.0.2 as the reviewed successor
  to 1.8.1: wrapped/Glob probes, cross-profile duplicate identity, argument-role
  run matching and mandatory remote head binding. Publish governance-only bytes;
  require the unchanged full product gate and preserve fleet audit/trust gaps.
- [x] Adopt canonical governance distribution 1.8.4 / runtime 1.0.4 for Tet4D through the guarded registry and installer.
- [x] Extract the Explorer cockpit owner in Phase 3. Compare all visible control rectangles across the four reference layouts.

- [x] Share Godot operation result construction and storage directory creation across presentation and Design Lab.

- [x] Share plain native session lifecycle and hash serialization while preserving the dimension-specific gameplay and trace contract.

- [x] Consolidate Godot native live-session bindings across dimensions. Keep the plain 2D and ND core paths and their trace contracts.

- [x] Share Godot live-mode lifecycle, command and snapshot routing. Preserve configured board extents on snapshot parse errors and save validated setup through shared file replacement.

- [x] Remove confirmed unused code and superseded test-only adapters. Cover pause routing, overlay rendering, numeric editing, presentation profiles, and Explorer storage and export through their current paths. The Unity replay spike is retired.

- [x] Install canonical distribution 1.8.1 / runtime 1.0.1 through guarded
  direct-checkout receipts. The unchanged full product verifier gates acceptance;
  supervised completion v3 uses profile-owned operation handling.
- [ ] Preserve fleet audit gaps, desktop hook trust and live Claude/Codex
  enforcement as separate acceptance duties; repository installation and tests
  do not establish these claims.

- [x] Adopt no-autonomous-polling completion policy (distribution 1.6.2 / runtime 0.9.2): `synchronous-completion-v2`, pack-managed Claude/Codex PreToolUse guard, `gov ci-status`, local vs remote evidence separation.
- [ ] Owner: trust the Codex project hook (`/hooks`) so Codex enforces the guard; untrusted hooks are skipped.
- [x] Align shared MOVE projections and signed ROTATE helper axes with camera-relative dispatch in every Explorer dimension; mapped-vector, signed-axis and per-input flash regressions plus full repository verification pass.

- [x] Unify camera-relative rotation defaults and keyboard/button mapping across all Explorer dimensions. Every 3D/4D plane/sign passes keyboard/button native-pose checks after camera/basis changes; Explorer, cockpit lock and full repository verification pass.

- [x] Route 2D Explorer keyboard/button rotations and glyph directions through the shared camera-relative mapper; front/back keyboard/button regressions, cockpit lock and full repository verification pass.

- [x] Repair Explorer camera-relative movement: remove the 2D descriptor/helper bypasses, route clickable moves through the shared dispatcher, and map Y through the existing signed vertical axis; retain explicit rotation-plane controls. Explorer/cockpit, 322-case Live translation regression and full repository verification pass.

- [x] Repair Explorer 2D using shared compact menu sizing and camera-projected MOVE/ROTATE helpers; remove duplicate Up/Down guidance while retaining Z/X keyboard aliases. Automated Explorer fit, cockpit lock and full Godot verification pass; owner visual acceptance remains pending.

- [x] Adopt shared completion policy (distribution 1.5.0 / runtime 0.8.0): manifest binding, resolver provenance, canonical skills and regression protection; preserve fleet exclusions and deferred telemetry.

- [x] Correct the aggregate input-map regression to validate declared Shift modifiers and reject plain-key aliases for Explorer view actions.
- [x] Repair Windows release interpreter binding: explicit Bash environment export and setup-python `PYTHON_BIN` for the initial native build, covered by the packaging contract test.
- [x] Publish 0.9.2: [GitHub release](https://github.com/mousomer/tet4d/releases/tag/v0.9.2) is published (2026-11-04 00:38 UTC), targeting `84d5b70781b09470e2082c5742453b4d1c89ac40`, with seven package assets and the release manifest. Publication metadata and asset inventory rechecked on 2026-11-14; this check does not repeat historical byte validation or real-platform acceptance.

- [x] Desktop visual acceptance (owner confirmed): Alt+Enter or F11 toggles fullscreen/windowed from menus
  and 2D/3D/4D gameplay, restores window size, and persists the selected mode.
  Large-window menus retain normal text size instead of magnifying up to 2×.

### Topology-first 2D surface fix

- [x] Implement RDS §2.5: normal Sphere selects `sphere_adjacent_positive` (single
  square, positive adjacent pairings); retain historical `sphere_2d` bytes and
  disk-double compatibility. Klein and RP² use their prescribed opposite pairs.
  Remove probe piece-integrity traversal gates. Acceptance is existing quotient
  witnesses and Godot bidirectional seams only; both pass. Human review remains separate.
  No geometry repair, new renderer, multi-domain expansion or 3D/4D change.
- [x] 2026-11-15 move rule (RDS §2.5 amendment): cells step in their own frames
  so straddling pieces stay rigid; turns walk across seams; only overlap and
  open edges refuse an action. Probe mode, round-trip inverse checks and
  `rotation_undefined` refusals are removed.
- [ ] 2D Explorer board resize (critical for Sphere, which needs a square board).
- [ ] 2D Explorer control legend on the shared 3D/4D structure and glyphs.

### Spatial-intuition research priorities

The bounded Godot Explorer MVP is implemented; the new forward Explorer
topology contract now includes 2D, directly accessible non-bounded presets and
a secondary visual boundary builder. First-class topological **games** and
general simulation remain separate later work. Sequencing/gates:
`docs/plans/professional_godot_game_programme.md`; measurement and data
requirements: `docs/plans/spatial_intuition_research_plan.md`. Stage 54G's
accepted `PROFESSIONAL_CORE_GAME_READY: YES` remains valid. This is a
documentation/priority decision, not approval to deploy a study or backend.

- [ ] P0: finish bounded confirmed user-facing corrections; preserve accepted
  Stage 58B scale, layout locks and deterministic movement semantics. Keep
  existing Designer/replay, Stage 58C/59 and camera-relative-motion issues in
  their current owning workstreams instead of duplicating them here.
- [x] P1 scope: bounded **Godot practice Explorer MVP** and automated
  3D/4D regression coverage. Contract:
  `docs/architecture/bounded_practice_explorer.md`; implementation/QA plan:
  `docs/plans/bounded_practice_explorer.md`. Main Menu → Explorer (`E`)
  opens gravity-free Sandbox with native-query object movement/rotation,
  independent camera/basis/slice inspection, a View-first player-facing rail,
  exact Retry and a fresh bounded Play transition.
  The lower helper deck keeps its Explorer rows; raw debug readouts are hidden; automatic entry/slice dots
  are removed and targets are marked explicitly.
  Z/X provide compact-keyboard Y movement; object commands update readouts
  in place without restyling or reparenting the side panel.
  Camera/basis/reset and W-key order updates retain helper-row instances.
  Dimension changes retain Explorer tab/control instances.
  View exposes all six exact 4D planes, including XY/YZ/YW; ordinary Play
  retains its +Y-fixed view basis. VIEW unifies clickable helper keycaps and
  keyboard dispatch, including Shift+1–6 Y-plane bindings, without a lower
  duplicate. The lower object helper remains; Piece controls are secondary.
  Rejected-action feedback uses a bounded scrolling slot so action text cannot restart HUD
  fitting; frame-by-frame geometry/scale regressions cover both dimensions.
  Native-catalog piece selection and Replace piece (Enter) preserve view and game
  queue; Retry restores the selected replacement.
- [x] Compact Settings and presentation Designer preference menus: use the
  scoped compact typography/padding, smaller Designer list and popup fonts,
  and retain reflow, keyboard access and theme/rebuild behavior.

- [ ] P1 acceptance: run the plan's novice tasks and supported-window visual
  review; `EXPLORER_LEARNING_READY` remains pending. No learning-study or
  participant-backend readiness is implied by the implementation.
- [ ] P1T — Explorer Topologies RDS (`docs/rds/RDS_EXPLORER_TOPOLOGIES.md`): **T1** establishes catalog identities, certification and transport contracts; **T2** covers five working 2D presets and formal scoped transfer; **T2S** covers square S²/RP² with persistent directed seams, native cellwise/injective/atomic movement and snapshot Undo. Latest §2.5 governs current availability and movement; formal transfer remains open. **T3** 2D builder; **T4/T5** higher-dimensional transport/builders; **T6** optional multi-domain spheres; **T7** integrated human acceptance. Legacy `sphere_2d` keeps its historical Klein identity; normal Sphere is `sphere_adjacent_positive`.
- [x] P1T / T1 Session 2 design: `docs/architecture/explorer_topology_piece_transport_contract.md` specifies stable cell IDs, signed local frames, global-axis translation, recorded inverse operations, restricted coherent rotation, atomic revision-bound application, native reuse and exact conformance examples. Documentation only; review disposition and remaining runtime gates are recorded below.
- [x] P1T / T1 Session 3 design: `docs/architecture/explorer_topology_catalog_certification_contract.md` owns identities, catalog/status schema and independent quotient evidence; `tests/fixtures/explorer_topology/` owns the representative data and transport specifications; `docs/architecture/explorer_topology_t2_transfer_preparation.md` owns the nonterminal bounded transfer package. No runtime or certification promotion.
- [x] P1T / T1 Correction 4A: owner accepted PR #176's stable-ID pivot correction and authorized integration of #172 → #173 → #174 → #175 → #176 on 2026-11-06. Independent adversarial review findings are reconciled for this merge: P1 resolved; remaining P2 issues explicitly deferred as nonblocking. No new schema refactor or review cycle is required for this integration. T1 mathematical regression evidence only; runtime conformance remains unrun.
- [ ] P1T / T1 Correction 4B — deferred, nonblocking P2: legacy sphere-like catalog label/status, reachable L-tromino collision evidence, enumeration evidence claims and bounded schema/data duplication findings from PR #175 review. Owner accepted these deferrals for stack integration; no profile-meaning or historical-golden changes implied.
- [ ] Explorer cockpit unification: Phases 0–3 are implemented on design (behavior lock, shared descriptor, Explorer-owned actions, unified dispatch and independent held-key lifecycle). Focused key/rebinding/repeat/GUI/Play-isolation evidence passes against the reviewed baseline fixture. Phase 3 extracts the cockpit owner; remaining phases complete shared View, Piece and Space structure. Follow `docs/plans/explorer_cockpit_unification.md` for the remaining visible changes and human acceptance.
- [x] 2D Explorer interaction follow-up: shared 3D-subset X/Y bindings and R/T rotation; piece-only refresh; primary topology selector with candidate native cylinder/torus translation and the then-unavailable twisted seams/non-bounded rotation. The successor surface slice implements those capabilities; terminal transfer remains open.
- [x] Bounded Explorer dimension access: expose 2D alongside 3D/4D using the existing flat renderer, native classic catalogue and bounded geometry queries; retain gravity-free input and Retry/Play isolation. T2 topology presets and authority transfer remain separate open work.
- [ ] P1T / T2 implementation acceptance: T2A/T2B translation remains the baseline. The owner-authorized 2D surface slice (`docs/architecture/explorer_surface_runtime.md`) adds native Möbius/Klein and experimental projective transport, coherent rotations, recorded Undo, native neighbors and the compatibility two-chart S² preset. RDS §2.5 brings the single-square positive adjacent-edge Sphere into normal selection and removes rigidity/physical-inverse traversal gates while retaining destination injectivity. Full T2B/T2C acceptance, external state serialization, mathematical certification review, human acceptance and terminal scoped transfer remain open. AE-0056 establishes only the new closed disk-double mechanics; inherited transfer remains open. General multi-domain T6 and S³/S⁴ remain separate. Historical Python comparisons and legacy sphere IDs are preserved.
- [ ] P2: commission and execute a professional UI/comprehension review,
  including contrast hierarchy, occlusion/depth, active/inactive slice
  distinction, key discoverability, cockpit density and responsive text.
  Implement only evidence-backed corrections through bounded reviews.
- [ ] P3: specify pre/post and held-out transfer assessments, a feasible
  comparison/control, retention, reproducible items and scoring before
  designing participant events. Build the smallest assessment task slice.
  Review the [draft measurement contract](plans/assessment_measurement_contract.md)
  and synthetic scoring fixtures alongside the existing P4 storage contract.
  Use the [research proposal](plans/tet4d_research_proposal.md) for calibration
  and power planning. Decide before registration whether to validate visual
  transfer separately. Keep the coordinate study independent of that extension.
  E3 defaults and record boundaries approved. Calibration thresholds remain
  provisional. Review the [E4 logical assessment storage contract](plans/e4_assessment_storage_contract.md)
  and synthetic conformance for the local assessment slice. The approved
  defaults are implemented in [local PostgreSQL](plans/e4_local_postgresql.md).
  [Client journal and sync defaults](plans/e4_client_journal_and_sync.md)
  are approved and exercised by a synthetic recovery and audit-count slice.
  Godot integration, identity-provider integration and deployment remain open.
- [ ] P4: implement pseudonymous research identity, optional player accounts,
  local event buffering, versioned storage, idempotent ingestion, privacy,
  export/deletion and independent session reconstruction. The non-technical
  overview is `docs/plans/participant_data_platform_overview.md` and the full
  proposed PR sequence/gates are in
  `docs/plans/participant_data_platform_implementation.md`. Depends on P3,
  which owns the assessment design that P4's assessment PRs implement.
  Supabase Ireland is the leading hosting candidate for a separate provider
  decision after the storage contract is approved; no provider is provisioned,
  no server is claimed, and no participant collection is authorized by these
  documents.
- [ ] Educational onboarding and personal conversion, revised
  2026-12-25 in `docs/plans/login_landing_plan.md`. Local pilot implemented in part, on a
  portable backend (`docs/architecture/portable_backend.md`). Synthetic accounts only until its real-player gate is complete.
  `docs/plans/backend_activation_plan.md` orders the remaining work, starting with one class using class codes.
- [ ] Statistics export for one class. `backend/tools/statistics.mjs` exports the whole database, without a class filter.
- [ ] Login landing screen, a separate UI task (session 4b of that plan): build the approved design in Godot. The
  forms work but the design is not implemented.
  Reference images, source and gap list: `docs/design/graphical_language/login_landing/README.md`.
- [ ] P5: run a consent-compliant instrumentation/usability pilot and only
  then a controlled learning study; report negative or inconclusive results.
- [ ] P6+ / deferred: research Windows/Linux distribution if recruitment needs
  it, then full challenges, first-class topology **games**, additional advanced lab capabilities,
  Android tablets, physics integration, commercialization, public
  distribution and iPadOS, in programme order.

- [ ] Deferred learning display: prototype one authoritative 3D game as labelled
  2D slices, then teach the analogy to 4D gameplay shown as 3D slices. Compare
  the same paused state in volume and slice views; distinguish cross-sections
  from whole-board projections and preserve full-board gameplay/clearing rules.
  Axis/navigation choices, owning RDS updates and human acceptance precede
  implementation. This does not block the first study. Programme owner:
  `docs/plans/professional_godot_game_programme.md`, spatial-learning path.

P3 can overlap P1/P2; P4 implementation depends on a measurement contract.
The bounded MVP remains the learning-acceptance baseline. The integrated T2B
candidate additionally exposes native 2D cylinder/torus translation. Its surface
successor adds twisted seams, coherent rotations and S²; terminal transfer remains open. The forward
RDS requires non-bounded Explorer profiles and native conformance independent
of conflicting Python Explorer goldens. Historical Python artifacts remain
available for compatibility until formal transfer. Each
feature requires its own approved stage, RDS/architecture changes where
appropriate, and corresponding test and human evidence.

### Baseline sanitation reference review

- [x] Review intentional baseline path references with exact, counted exceptions.
  Contract and fleet validation limits:
  `docs/architecture/sanitation_reference_review.md`.

### UI and cockpit follow-up

The orchestration repair and R1/R2/F1–F5 were accepted after owner review on
2026-10-31, with known issues retained. Acceptance/evidence:
`docs/history/ui_cockpit_owner_acceptance_2026_10_31.md`; implementation plan:
`docs/plans/ui_cockpit_orchestration_repair.md`. Publication and merged-master
checks are tracked on PR #162; acceptance does not assert historical PNG parity.

- [ ] Designer text sizing: owner reports that text is too large. Reproduce
  effective font/control scale in windowed/fullscreen Designer, then plan a
  bounded proportional reduction with readable controls and reachable actions.
  Preserve gameplay viewport, board geometry and the accepted cockpit result;
  do not mix this follow-up into the accepted orchestration repair.
- [ ] Replay toolbar at 1280×720: rendered controls extend beyond the root
  image in capture evidence `tet4d-window-capture-pp_xdorx`. Assess against the
  historical baseline before a bounded responsive repair; toolbar construction
  is unchanged by orchestration work. No scale/framing retuning in this batch.
- [ ] Main-menu intrinsic-content fit invalidation remains an unconfirmed
  review concern; establish a normal-user trigger before promoting a defect.

### P1 fullscreen panels, live helpers and menu responsiveness

- Helpers fit before they scroll: settings, setup, Designer, Design Laboratory,
  guides and the live cockpit give content its room, compact gaps, then scale
  text and content together (cockpit floor 0.6, Main Menu floor 0.5).
- Owner-accepted and locked on 2026-10-25 by
  `godot/Tet4D.Godot/tests/test_locked_shell_layouts.gd`: the Live 2D/3D side
  rail, the Live 4D split and small-window deck, and the single-list Main Menu
  with Play 2D/3D/4D. Changing them is a product decision.
- [x] Live 4D lower helper deck missing after 2D/3D play (2026-10-27): a
  metric signal reparented the deck during visibility propagation and Godot's
  refused add left it parentless. Deferred, coalesced metric checks fix it;
  `test_live_cockpit.gd` reproduces the engine refusal. Owner-confirmed in play.
- Stage 58B allocation now measures the drawn board; see
  `docs/design/stage_58b_readability_evidence.md`. Windows, Linux and handheld
  devices still need their own rendered evidence.

### Owner workflow adoption

The `video-game-development`, `decision-worksheet` and `text-editor` agent
skills live in `tools/agent-skills/`; `.claude/skills/` and `.agents/skills/`
hold discovery pointers only. They are project workflow, not governance-pack
skills. tet4d is an original native game, so the playbook's reverse
engineering, oracle and fidelity register do not apply.

- Mapping: the plan stays in this file, handoff in `CURRENT_STATE.md`, product
  answers in `docs/rds/*`; owner decisions are numbered and recorded in the RDS
  or architecture document they change. No `BUILD_PLAN.md` or decision register.
- QA sheets name a local launch recipe and seeded settings instead of a published
  build: no Web export exists. Owner review sizes are macOS windowed
  1280×720/800 and fullscreen.
- [x] Phase 0: skills committed on a branch from `master`.
- [x] Phase 1: the [Tet4D Board](https://claude.ai/artifact/H8A1LZV69hzv5B9SBN2Gbe)
  in the default Vector Arcade palette. `tools/artifact-board/items.json` lists
  the cards (slices, owner tasks, artifacts); `sync.cjs` turns it into the
  board's database writes. Card statuses and owner notes belong to the owner.
- [x] Phase 2: dropped. Stage 58C closed without a worksheet: the owner
  accepted it in PR #154 on 2026-11-02.
- [ ] Phase 3: QA sheet for the Stage 56H playability checkpoint. P1 panels are
  already owner-accepted and locked on macOS.
- Text editor only when the owner asks to edit copy.

### Stage 56H spatial scaffold acceptance

Cumulative NONE/BORDER/FULL roles now require cached edge geometry rather than
filled cell shells. Border is the fresh-session default; Designer Advanced
Settings owns the three compatible persisted opacity parameters. Corrective
regressions and the regenerated AFTER 54-case matrix verify rear-only
subdivisions, unique internal lattice lines, material isolation, save/load,
piece/ghost hierarchy and movement cache retention. Pinned Godot and repository
gates pass; evidence is in the external scaffold correction report. User manual
review accepts the board-lattice renderer correction. Renderer work is closed;
opacity, colour, scale, camera and depth tuning belong to later stages.

P1 Luminous review follow-up in PR #202 covers transparent edge compositing
and screenshot write failures. Owner visual acceptance remains open.

### Stage 57 gameplay ergonomics

- [x] 57A: retain compact mode-specific gameplay guidance, resolve effective
  configured bindings and update it after rebinding without opening Settings.
- [x] 57B: direct restart and another-game actions across playing, paused and
  game-over in 2D/3D/4D; preserve canonical setup, seed policy and presentation.
- [x] Automated state/routing coverage and manual control-discovery/replay review.
- Manual macOS review: mode-specific references remain visible during 2D/3D/4D
  play without Settings; configured restart and direct New Game return to play
  without setup navigation. Final pinned Godot gate passes 83 scripts and 59
  topology cases. Repository gate passed before the final zoom-label correction;
  its rerun timed out only in secret scanning, which passed separately with a
  600-second bound. External logs: `/private/tmp/tet4d-stage57-godot-final.log`
  and `/private/tmp/tet4d-stage57-secret-scan.log`.
- Deferred from repository review: replacing the currently shown Designer A/B
  snapshot updates its stored value without refreshing the displayed preview.
  Keep this in backlog unless Stage 58 touches that code path; add a shown-slot
  replacement regression when fixed.
- [x] P3 documentation mismatch: `live_presentation_designer.md` now follows the
  accepted cumulative scaffold contract and shared maximal-line generator.
  Renderer behavior is unchanged.

### Stage 58 3D/4D board readability

- [ ] Human visual acceptance: repeated 4D hard drops at 1280×720 keep the
  right helper column steady; restored preview-gap preservation has a
  frame-by-frame regression test.

- [x] Publication CI correction (2026-10-14): clear ready-PR handoff state and
  give the complete Godot replay/style suite a separate bounded 30-minute
  watchdog after hosted Linux reached test 78/84 at the old 15-minute limit.
  Retain all test assertions and shorter watchdogs for other steps.

- [x] 58B widened scope (implemented and verified 2026-10-12): increase gameplay allocation;
  measure before/after; select slice layouts by usable scale in the real viewport;
  canonicalize spacing; render at displayed resolution; verify style invariance,
  unclipped geometry, Stage 57 and manual 3D/4D play. Agent acceptance passed;
  scale/framing is frozen and depth/contrast moves to 58C. The 4D board-area
  floor is 35% so the whole gameplay legend fits at 1280×720.
- [x] Live 4D legend deck: the whole measured legend shows unscrolled at 1280×720 and
  above; shorter windows or an open guide compact the deck, which then scrolls.
- The historical 1440×900 Live 3D rail-scroll follow-up was implemented by
  `574f8900` on 2026-10-25. Master guards no scrolling at 1440×900 and 1280×720;
  design's A/B test asserts no scrolling at 1440×900. Close the stale board card
  after the verified record cleanup; review the 1280×720
  design fallback separately under `docs/plans/visual_cleanup_completion.md`.

- [x] 58A audit (2026-10-12): production shell renders of canonical 3D
  `[6,10,6]` and 4D `[5,10,4,4]`/`[5,10,4,7]` boards across fresh defaults and
  all six built-in styles, Border/Full, default/oblique/near-axis/front-back/
  zoomed-out views and 4D active-slice end/middle, at the fresh 1280x720 pt and a
  near-fullscreen window. Measured in canvas points; Python reference geometry
  computed with its own fit code. Interactive 3D/4D review is recorded in 58B.
- 58A P1/P2/P3 findings addressed by 58B: reclaimed gameplay allocation,
  viewport-driven scale scoring, native display pixel rendering with 4× MSAA,
  canonical slice spacing and theme-independent header metrics. Controlled pitch
  changes: 3D 27.785 → 34.785 pt; default 4D 15.017 → 23.230 pt; seven-slice
  4D 7.672 → 13.793 pt. Full evidence and incremental attribution:
  `docs/design/stage_58b_readability_evidence.md`.
- [x] 58C hierarchy (implemented 2026-10-15, owner-accepted 2026-11-02): on
  live 3D/4D boards, active pieces share one material; settled cells recede with
  camera depth and, in 4D, with slice distance (slice scaffold too); board
  scaffold composites beneath the active piece; replays are unchanged. Evidence,
  measurements and rejected candidates:
  `docs/design/stage_58c_spatial_readability_evidence.md`.
- [x] 58C.7: owner confirmed macOS/Metal review complete and accepted the
  documented blue-piece, far-slice and dense-rebuild tradeoffs. Acceptance and
  limits: `docs/history/stage_58c_owner_acceptance_2026_11_02.md`.
- P2 (58C residual): dark active hues (blue, then red and purple) keep the
  smallest lightness margin over same-colour settled cells; a uniform active
  lift trades chroma for lightness and was not adopted.
- P3: historical rotated 4D views detached and clipped W labels up to 20 pt
  (Stage 59 slice identity). Reproduce on the integrated design build; existing
  anchor/identity tests do not establish projected-text clipping acceptance.
  Review Tron Grid Flow's background through the board separately from retaining
  Tron as a future graphical language. Catalog `display.grid_mode` values are
  inert because grid mode is style-independent; reconcile those declarations
  without silently making styles control grid choice. Work and acceptance:
  `docs/plans/visual_cleanup_completion.md`.
- Acceptable: no board-geometry clipping in any case; deterministic 4D slice
  placement independent of the active piece; Border lattice subordinate to cells;
  style does not change grid mode; orbit/zoom recover through Fit View.


### Godot editor diagnostic follow-up

Recheck the isolated macOS ObjectDB profiler snapshot-storage advisory when the
pinned engine or temporary-path strategy changes; see the Godot 4.7.2 and 4.8 audits.

### Governance repair outcome comparison

Matched-task follow-up for the bounded repair: `docs/plans/governance_repairs_2026_10.md`.

### Governance-manifest quality calibration

Safety ceilings, including the machine-policy 80 KiB advisory and 96 KiB hard
ceiling, are provisional rather than experimentally optimal. Physical LOC is a
reviewability proxy, not a reason to compress normative authority. A
manifest/harness experiment must vary bytes, rules/authorities, depth,
concentration, and context burden; measure retrieval, selection,
reconstruction, isolated mutation, contradiction detection, and performance;
then set targets from quality degradation, never capacity alone.

Stage C1's non-authoritative instrumentation, frozen baseline, and historical
corpus result are complete; its PR118 identity evidence and limitations remain
in `docs/experiments/governance_manifest_quality_stage_c1.md`. C1 changed no
threshold, route, scenario, resolver, authority, or active surface. Production
post-mortems (`docs/experiments/governance_postmortem.md`) precede targeted
experiments. Candidates needing explicit approval: grouping human-turn segments
into engineering tasks (`task_group_id`); C1 encounters for `./gov` output,
injected instructions, and quoted Codex `exec` commands; and review of
phrase-sensitive fallback routing, observed for natural Stage 56G wording.

The postmortem correction classifies `CURRENT_STATE.md` and `docs/BACKLOG.md`
as edge-state files and records their distinct operational roles. Backlog is
conditional routed open-work authority; current-state is restart/staged-handoff
context. Raw size is descriptive rather than a task-quality penalty. The
backlog has no size limit: it is measured and reported, and items leave it when
completed or obsolete. `CURRENT_STATE.md` has a 200-line handoff-usability
guard to leave room for restart details. Claims about actual agent-context
pressure still need real task trajectories with resolver and bounded-read
evidence.

The PR118-baseline migration-bundle check separately reproduces stale generated metadata,
including the old `da6e2dd6...` policy digest. Regeneration also adds governance
config inputs and refreshes authority-document hashes, so that broader generated
artifact repair remains deferred from C1. The bundles' `codex_ci_lanes.json`
digest is likewise stale since iPadOS left hosted CI; that repair refreshes both.

### Governance pack, telemetry and work-type rollout

The owner's 2026-10-31 harness repair request extends
`docs/plans/policy_kit_logging_and_meta_testing_repairs.md`. Distribution 1.4.0 /
runtime 0.7.0 was a historical milestone covering bounded Make parser helpers, mandatory
runtime source-style checks in the immutable kit gate, explicit retired-store
absence observations, reviewed native bindings and preserved mutable owner
files. Candidate/frozen gates and guarded adoption are retained privately.
Fresh approved execution evidence and current fleet outcomes belong to the
private audit; source integrity and installation never establish product proof.
Unrecoverable Git metadata, unavailable product contracts, protected scan gaps,
and IQA's model-download hold remain open. RMBG verification follows the reviewed
temporary-input repair; current results belong to the private collector.
The owner limited this follow-up to the harness and existing offline checks.
External product source/synthetic lanes preserve model, GPU, corpus, dependency-pin and
human acceptance boundaries; new product contracts remain separate work.

**Status (2026-10-04): all-repository implementation reactivated by the owner.**
The rollout is `docs/plans/all_repository_governance_rollout.md`; distribution
is `docs/architecture/workspace_governance_distribution.md`. The 56H evidence
and independent family review gates below remain required. Earlier approval
covered the
bounded pre-56H repair (routing default, handoff and authority text), then
Stage 56H as the first instrumented coding task, with P1a telemetry enabled on
the working machine and the raw agent transcripts retained. A task-scoped
post-mortem of 56H informs the owner's decision on whether P1b, P1c and P6
continue. The owner has reactivated P2–P5 through the all-repository implementation request.
Each family retains its explicit scope and independent-review requirements.
P1b/P1c/P6 still require the 56H post-mortem continuation decision.

Authorities: `docs/architecture/work_type_classification.md` (work-type ontology, G1) and `docs/architecture/workspace_governance_v0_1.md` (pack ownership; its "Planned: portable agent telemetry" section, accepted 2026-09-25, owns P1). Done: pack `0.2.0` work-type schema; pack `0.3.0` / `v0.3-role-resolution-1` role resolution, project role-declaration checks, pack bootstrap roots and write-compatibility table, and the project `role_bootstrap` declaration; the G1 log-only observer (record schema 2) judging writes by the treatment captured at segment start.
**P0** (planning, recorded in those authorities): the pack records generic agent activity and experiments interpret it; capture is passive; per-run labels never live in `project.json`; snapshots are evidence, not attribution; raw-transcript retention is separable from telemetry retention. **P1a** (done in pack `0.4.0` / `v0.4-telemetry-core-4`): the pack's Tet4D literals are gone and guarded against, and the frozen project-independent observation envelope has immutable observation identities, source and persistence times, command phases, and opt-in first-hand `gov` observations with workspace-keyed private identities. **P1b**: capture sources that all emit the one observation model and differ only in source and provenance: first a Codex transcript importer moved out of the C1 experiment without its policy lookups, then a Claude transcript/session importer and a filesystem-snapshot source. Claude hooks are not assumed; add them only if a real consumer needs evidence unavailable in transcripts. Snapshots establish observed state changes, not reads or attributed writes. **P1c**: generic reconstruction of segments, read/write timelines and invocation results, correlating observations only on explicit evidence with a recorded confidence and never merging them by resemblance.
**P2**: consolidate `scripts/resolve_bootstrap_python.sh` into the pack. **P3**: move project values into `project.json` (canonical owner set, the toolchain commands behind `verification.full`, routing requirements and workflow modifiers) and register the work-type decision as a routed authority. **P4**: unify `governance_surface.document_roles`, `governance_surface.file_classifications` and artifact roles within the human-reviewed Tet4D role migration, which must also classify `CURRENT_STATE.md`, `docs/CONFIGURATION_REFERENCE.md` and the work-type decision. **P5**: move the governance-surface mechanism into the pack and its limits into `project.json`. **P6**: move C1 calibration, the G1 outcome and postmortem analysis onto the telemetry interface as outside consumers. P3 and P5 extract policy families, so each waits on the independent review required under Explicit Deferrals.
Still deferred behind an evidence checkpoint and explicit approval: the non-self-relaxation comparison, stratified validation, and any separate Manifest change enabling blocking. `dispatch_paths` remains context metadata and never implies Manifest membership.

### Policy kit logging and manifest meta testing repairs

The accepted repair contract and historical executions are retained in
`docs/plans/policy_kit_logging_and_meta_testing_repairs.md`. Tet4D currently consumes
distribution 1.8.4 / runtime 1.0.4; earlier releases and observations remain
immutable. Actual collector records bind fresh tool bytes, source state and
execution policy; historical passes are never retagged after an executable or
input changes.

Remaining work is substantive acceptance: project-specific product contracts,
held execution decisions, missing Git metadata, inaccessible roots and complete
sanitation coverage. Existing safe offline checks may establish only their
explicit behavior boundary. Mutable human documents and project tests receive
owner migrations instead of continuing installer postimages. P1b/P1c/P6 retain
their separate continuation gate. Ambient TERM matching, system-Python bootstrap
policy and portable default tool paths retain separate kit decisions; no
undeclared logging or blocking policy is activated.

### Camera and relative-control contract

Unify the Godot presentation contract for exact camera basis turns, slice
orientation, and Relative translation without changing native gameplay,
deterministic identity, or accepted 4D resolver behaviour. Issue #74 requires
2D screen-left/right and 3D screen-left/right plus Forward-away/Back-approach
to agree across resolver output, camera basis, direction helpers, and help.

Acceptance boundary:

- exact camera pairs are XZ `1/2`, XW `3/4`, and ZW `5/6`; the public and
  tutorial progression remains XW, ZW, XZ;
- `LiveInputContract` owns shared piece/camera rotation descriptors and 4D
  keeps the existing `B + Q(L.local_yaw)` resolver semantics; `O/L` preserve
  local-yaw decrement/increment without rotating the outer camera rig; and
- coordinate/framing changes are limited to the Stage 55B exact-basis fit
  contract and need independent mapper-oracle coverage.

Cockpit allocation, NEXT/HOLD redesign, grid/spacing polish, and issues
#69/#70 remain separate PR3–PR5 work. Stage 55 semantic export is available
only as reproducible, non-authoritative investigation tooling. Its compact
projection retains runtime provenance when generated wrappers are elided; it
is not a canonical design workflow and its generated captures remain untracked.

### Stage 56 cockpit completion

Legacy task contract: `docs/tasks/live_4d_cockpit_convergence.md`. For design,
review applicable acceptance requirements under the graphical adoption plan;
Stage 56 chronology below is retained as evidence, not a serial gate.

Complete the accepted cockpit direction through serial green stages. Stage
56A repaired the Live-4D orientation rosette as a passive consumer of the
existing `B + L + ControlFrameMapping` presentation snapshot. Stage 56B now
provides deterministic viewport-aware, activity-independent slice tiling and
records bounded repair 56B-R for settled HUD viewport ownership and manual-fit
preservation. The 56B regression now waits for viewport settlement before
checking that a real piece drop leaves tiling unchanged. Stage 56C now renders PIECE and VIEW as shared passive semantic
rows whose labels are injected from `LiveInputContract` across all densities.
Stage 56D extracts the Header, PrimaryBoardSurface, and three-module
ControlDeck allocation into the authority-free `LiveCockpit` shell. Stage 56E
has now migrated Live 3D with a larger primary board and dimension-filtered
PIECE/VIEW rows. Stage 56F has now migrated Live 2D and has implementation and
automated evidence complete; its regression evidence is independent of
machine-local onboarding preferences while preserving the profile-owned
guidance setting. Stage 56G-R now supplies one apparent-size responsive policy
across all live dimensions, real-window acceptance from 1728×1080 to 720×600,
active-resize coverage, bounded ordered deck flow, and repaired visual evidence.
Stage 56H owner decision 11: the 2D Standard board is now 10×20 instead of
6×6 (Large moves to 12×24), set in the board extent contract and regenerated.
Tests recorded on 6×6 (native plain-2D cases, the Stage 41 live-loop parity
case) now state that board explicitly; Godot reaches it through the
`live_2d_configure_fixture_board` fixture seam, which keeps the fixed piece order.
Stage 56H-R1.1 now routes ordinary Game bootstrap, player-facing quick entry,
and Tab 2D→3D→4D through validated configured sessions, while preserving the
explicit replay/fixture seam. R1.2 now prevents held blocked soft drops from
starving the normal native gravity tick/lock across Live 2D/3D/4D. R2.1 now
pauses ordinary Live 2D/3D/4D play on focus loss without auto-resume. R2.2 is
complete (PR #144, `1ec9ffa756f8748eacd7fc0107d813405b4cfc9d`), suspending
live timing while visible onboarding owns attention. R2.3 is complete (PR #145,
`cb6860f9daaa4aef81eb2365549f37aee8d9ae53`): Shift is canonical/displayed for
Live 3D/4D soft drop while Ctrl remains undisplayed compatibility. R2.4 is
complete (PR #147, `86de82f18f38b6e5511eaf908308363ddd57e15e`): a fresh or
recovered shell profile now opens at a display-scale-aware live-shell size,
while valid remembered window sizes retain the existing restore path. A real
fresh-profile launch showed that fix was bypassed: the shell's first deferred
resize persisted the raw 1600×960 viewport before startup applied settings, so a
2× display still opened at 800×480 pt. The R2.4 startup-order follow-up gates
window-size persistence on applied shell settings; the real 2× fresh launch now
opens at 1280×720 pt. Manual Stage 56H acceptance remains deferred.
Shell readability acceptance now uses 24 px body / 22 px supporting/helper text and
window-filling Main/Advanced menus with wrapping, focus-following overflow.
Menu acceptance also requires the launch title/Play action to be visible and
proportional text/control growth above 1280×720 pt (capped at 2×), including
same-aspect resizes, compact overflow, and transitions back to live play.
The unified shell retains the gameplay branch's 1280×800 pt live/replay
magnification reference alongside the menu's 1280×720 pt reference.
Helper keycaps/actions remain at least 22 px in every density; internal help
scrolling preserves NEXT/HOLD visibility. Check the larger typography during
the outstanding manual acceptance.
Stage 56H historically defined a gameplay/product acceptance checkpoint,
not a release gate. For design, the 190/200 choice is superseded by approved
Concepts A/B; review remaining polish against the current adoption plan.
Stage 56H-R3 and the R1.3 guide-state follow-up are implemented together:
NEXT/HOLD fit one unscrolled deck row at 1440×900 in 2D/3D/4D (R3.1), the
primary live line carries only player state (R3.2), the game product hides
Designer/Design Laboratory affordances and the READMEs launch the game scene
(R3.3), and the open guide reads `[ GUIDE ] Gravity paused` instead of
`[ RUNNING ]`. Manual Stage 56H acceptance remains deferred.
Stage 56H-R4A is the bounded fast-session-flow follow-up: Main Menu Play starts
the current valid/default setup directly, Restart and terminal Play Again reuse
the frozen active setup through the existing native reset boundary, and Change
Setup remains the sole explicit configuration route. Main Menu `2`/`3`/`4`
now use validated direct launch and `C` opens Change Setup; regression coverage
includes invalid drafts and modifier filtering. Replay and Designer flows
remain out of scope. Human acceptance and the unresolved product decisions
listed in the repair plan remain open.
Stage 56H gameplay-ergonomics pass (2D): measured against the Python client
(30 px cells, board 79% of a 1200×760 window), Live 2D drew 13.6 px cells
(36%) because a 220 px deck sat under the tall board and the 1.32 fit margin
discarded another quarter. Live 2D now uses a side rail with a key-first
legend and a 1.06 fit including spawn rows: 25 px cells (66%) at 1200×760 and
31 px (69%) at 1440×900. Open: the 100 px live header (its status block has no
content-driven height, so shrinking it needs a header rework); applying a
side or slimmer layout to 3D/4D; 3D/4D restart is Backspace because R rotates
there; manual playtest acceptance.
Stage 56H 3D/4D ergonomics pass: a scripted diagnostic play (real key events,
prediction before each frame) found the dominant added cost was vocabulary,
not puzzle: the deck labelled moves with axis names that contradicted the
orientation gizmo and changed after a view turn (A/D: X -> Z) while the keys'
on-screen effect did not, and rotations were bare plane names. 3D cells were
29 px against Python's 67. Now: 3D rail and spawn-aware fit (46 px, board 64%
of a 1440x900 window), a camera-measured movement compass, plane-glyph rotation
and view-turn rows, and a 4D split layout with no scrolling at 1440x900.
Trade-off: 4D cells went from 30 to 26.5 px, because the side column
narrows the width-limited slice row. Open: rotation direction (R vs T) is still
not shown; the orientation gizmo is still ~40 px with tiny labels; manual
human playtest acceptance of 3D/4D. The bounded corrective pass replaces
forced layout fitting with visible inner-render-region size/visibility-driven
refitting, restores the 3D Reset View keycap, reapplies styling on direction
rebuilds, and strengthens transition/hash regression coverage. Real-window
framing acceptance for entry/restart/resize/guide changes remains required;
automated geometry evidence alone does not close human acceptance.

### Three-product packaging gaps

The missing `product_platform_contract` package identities are future release work
under the platform priority below; transitional jobs are not support.

Acceptance boundary:

- The shared Godot tree now has explicit game and Designer bootstrap/profile
  selection; this establishes identity and startup separation only, not new
  platform support or a 0.9.0 release profile.
- Product-profile staging must reject the canonical Godot project and every
  resolved descendant as an export target; disposable staging remains outside
  the source tree and does not alter product identity or platform support.

- Godot game / Windows and Godot game / Linux need distinct distributable
  packages and acceptance; the existing Windows package is Designer only;
  Linux acceptance must cover the native core in windowed sessions: with the
  default static libstdc++ link, `live_3d_snapshot_json` crashed under Mesa's
  LLVM-based lavapipe (Stage 58C container; headless runs unaffected) and
  `use_static_cpp=no` avoided it. GPU drivers are unverified;
- Godot game / Android must replace the transitional Designer-identity tablet
  export with game identity and entry semantics (Godot game / iPadOS is a
  long-term option; see Release and platform); and
- Designer / macOS (deferred) needs a genuinely distinct application identity
  and entry contract; renaming the current `Tet4D.app` game ZIP is insufficient.

The existing Python macOS/Windows/Linux packages, Godot game macOS package, and
Designer Windows package are implemented cells and remain separate evidence
from runtime acceptance or publication. Their release filename templates must
remain bound to their product's canonical `artifact_name_token`; the
transitional tablet consumers retain Designer naming only under their closed,
named status exception.

### Platform priority and release control

- Near term: bounded Designer/cockpit and residual Stage 58C/59 corrections,
  Explorer cockpit unification and novice acceptance of the implemented Godot
  practice Explorer, followed by professional UI/comprehension review,
  experimental measurement contract and participant-data design. An initial
  research build is distinct from consumer release readiness.
- Future release priority, once release work is justified: Windows, macOS,
  Linux, then Android tablets, in strategic order with overlap allowed; this
  starts no packaging, porting, monetization, or storefront work.
- Deferred: iPadOS, until distribution nears.

`v0.9.0` was published on 2026-09-04 from `3d06bb96` with all seven registered
consumers, after the Windows Designer package identity repair. Release control
may release any validated subset of those consumers without changing the
ten-cell product target matrix: the manual candidate workflow records the
selected bytes in a v2 manifest before it creates a draft, and a separate
manual workflow publishes only that inspected, byte-validated draft.

This operational readiness does not close any missing target cell. Godot game
Windows/Linux/Android/iPadOS and Designer macOS remain separate package and
acceptance work. The transitional Designer Android artifact and transitional
Designer iPadOS artifact remain technical evidence under their machine
identifiers; they do not become supported Designer platforms or game packages.

## Accepted Next Product Boundaries

- Stage 54F-6 default style selection/polish must consume reviewed human Design
  Laboratory evidence. See
  `docs/plans/design_evaluation_laboratory_acceptance.md`.
- The bounded Godot practice Explorer MVP is implemented under
  `docs/architecture/bounded_practice_explorer.md`; novice and supported-window
  acceptance must establish `EXPLORER_LEARNING_READY`. Cockpit unification
  follows `docs/plans/explorer_cockpit_unification.md`. Forward Explorer
  topologies follow T1–T7 in `docs/rds/RDS_EXPLORER_TOPOLOGIES.md`; T2
  acceptance and scoped native authority transfer remain open. Experimental
  instruments and participant data require their own versioned designs and
  privacy/reconstruction acceptance. First-class topology games, the full
  laboratory, challenge campaigns and simulation remain separate future stages.
- Path-sensitive CI Slice C may map evidence to explicit lanes only after
  duplicate push/PR execution is measured and removed; retain a conservative
  full-gate fallback.

## Explicit Deferrals

### Workspace governance extraction

- v0.1 retains `config/project/policy_pack.json` as authority for unmigrated
  Tet4D-specific facts. Future extraction should migrate one bounded fact family
  at a time with generated/validated compatibility output.
- General prompt classification, runtime execution graphs and general execution
  orchestration, migration engines, and planner/runner redesign remain deferred.
  The authorized local governance distribution
  implements bounded plan/apply/audit/undo/verify without activating those programmes.
- Round 2 hardens bootstrap diagnostics, canonical-owner coverage, field-use
  mutation evidence, and executable contradiction fixtures. The reviewed additive
  renderer pilot covers the two declared configuration references; broader
  generated-artifact migration and the Godot-namespaced gate pointer remain deferred.
- The v0.1 integrity repair makes project routes canonical and retains legacy
  routes only as a parity-validated facade. The repaired portable contract received
  independent review recorded in `docs/architecture/workspace_governance_distribution_review.md`;
  each later policy-family handoff still requires its own review and parity evidence.
- The canonical local package is `workspace/policy-kit`, distribution 1.2.0,
  with immutable retained release bytes and consumer locks. External Git publication
  is not established; package identity is never inferred from mutable Git remotes.

### Release and platform

- Clean-machine Windows and iPadOS runtime acceptance remain real-platform
  evidence, not claims inferred from macOS or package structure.
- [ ] Restore the hosted macOS package lane, paused on 24 December 2026 because
  GitHub assigned no arm64 runners ([steps](architecture/godot_ci_execution.md#macos-package-lane)).
- No hosted CI platform lane is active. `platform_macos`, `platform_windows`,
  `platform_linux`, `platform_android`, and `platform_ipados` are declared
  manual in `config/project/codex_ci_lanes.json`: a change to those packaging
  paths reports outstanding platform evidence instead of borrowing another
  platform's job. Adding those hosted lanes needs their own scope and runner
  contract.
- iPadOS is a long-term option, not an immediate goal: the Godot game/iPadOS
  target (godot-cpp static-link composition, simulator architecture), Design
  Laboratory iPadOS acceptance, hosted CI evidence, and release scope. Packaging
  code, its unit tests, and the manual release job remain so it can resume;
  resuming restores the hosted CI job, routing tests, and gate wiring.
- macOS public distribution is second in release order but starts only with
  release work: Developer ID enrollment, signing, notarization, stapling, Apple
  release automation. macOS stays a development, playtest, and CI platform.

### Product and presentation

- First-class topology games, the **full** Godot Topology Lab/Explorer,
  the general challenge/campaign runner, and unified gameplay-to-simulation
  flow remain later stages in `docs/plans/`. The bounded practice Explorer
  alone has moved to near-term priority; no general topology activation or
  full editor port is implied.
- Multi-piece next preview, configurable preview depth, ghost style/opacity,
  multiple/buffered Hold, gamepad, audio, and broad remapping require separate
  product slices.
- Non-blocking polish remains for Live-4D volume legibility, the pause badge,
  narrow-window clipping, replay-list keyboard access, very-small windows,
  HiDPI defaults, and window size/position persistence.

### Migration and compatibility

- Piece-record and migration/config-bundle readers require owning-format
  evidence and focused acceptance tests.
- Settings recovery requires stored-schema review and named adapter evidence.
- Stage 53E candidates with active callers, product/policy roles, benchmark
  roles, or released compatibility obligations remain retained.
- `codex/explosion-architecture-inventory` remains a manual-review candidate
  under a separate authorized task because it may contain unique changes.

### Engineering debt

- `TD-0001`: Godot presentation/trace constant advisories. Trigger: before
  strict config-authority mode.
- `TD-0002`: duplicate bridge/native trace-export helper-name advisories.
  Trigger: before strict utility-reuse mode.
- `TD-0004`: reproducible clang-format, clang-tidy, and
  `compile_commands.json`. Trigger: before strict native tooling in CI.
- Python movement-graph persistent caching remains deferred until a native
  representation decision or representative latency evidence; current
  diagnostics show no cold-start benefit.
- `docs/history/DONE_SUMMARIES.md` compaction is a separate history-hygiene
  batch.

## Governance Watchlist

- Keep one semantic objective per PR and use scope matrices for cross-layer
  integration.
- Never weaken tests, deterministic identity, replay/schema compatibility,
  sanitation, or explicit deferrals.
- Keep authority records aligned with actual ownership; do not manufacture
  Python mirrors for new authority.
- Keep generated outputs tied to their source and generator.
- Keep invalid topology-profile storage non-saveable through ordinary updates.
- Record new warnings separately from known advisories.

## Completion Boundary

Work is complete only when acceptance passes, authorities are current, required
checks are green, publication state is reported, and the worktree is clean. A
branch or draft PR alone is not completion.

- [x] Stage 56H corrective implementation: orthogonal FULL/BORDER/NONE grid modes and full-Designer panel Move/Resize handles with panel recovery; geometry is owned by current design and included in saved designs. Regression coverage exercises actual inner-region refits, style/grid/native-hash independence, and normal-mode input gating. Human playability remains separate acceptance. Legacy profile input keys are declared and checked only at their migration owner.
- [x] Stage 56H grid-mode × style composition: Actual built-in style selection composes through `PresentationProfile.with_style_of` and preserves grid. Complete saved-design load, Revert and A/B preview restore each snapshot's saved grid and geometry. `test_style_grid_mode_composition.gd` derives every catalog style and asserts rendered lattice/boundary topology and style materials for style × FULL/BORDER/NONE in Live 2D/3D/4D, transition orders, library round-trip, and A/B slots.

- [x] Designer current-design migration: one editable current design, complete Save/Save As/Load/Revert, base-style provenance, shared frozen A/B preview, external toggle and explicit adoption; existing panel handlers and grid renderer coverage retained.
- [ ] Human interaction acceptance of CURRENT DESIGN, saved geometry restoration and immediate A/B comparison.


### Explorer square-surface review repairs (2026-11-15)

- [x] Couple Sphere/RP² board size as N, reject rectangular native admission,
  preserve selected space on resize, and restore independent extents on exit.
- [x] Draw persistent native-derived seam pair letters, colours and arrows;
  reserve Fit space and retain nodes through normal commands.
- [x] Use generic chart typography compatible with the separate chrome cleanup;
  correct the contradictory coincident-occupancy acceptance sentence.
- [ ] Owner checks directed seam legibility in normal/narrow/fullscreen Explorer.

- [x] Explorer arrow-focus repair (2026-11-15): movement bindings claim input
  before GUI navigation; real event regressions cover focused tabs in 2D/3D/4D,
  OS echo, exactly-once movement and modal ownership.


### Current 2D Explorer movement authority (2026-11-15)

RDS §2.5 — Correct Topology, Free Cellwise Traversal — supersedes material-frame
translation and rigidity-preservation expectations. Every cell independently
receives the same board-axis action; enforce defined/injective/atomic results.
- [x] Apply expanded profile admission, explicit S²/RP² 8×8 trajectories,
  deforming multi-cell traversal and exact snapshot Undo conformance.
- [x] Run focused native/Godot, quotient, gameplay-isolation and full gates.


### Combined RDS and chrome integration (2026-11-15)

- [x] Reconcile remote RDS replan `49220832` with latest cellwise §2.5 authority;
  retain T2S square/seam requirements, stable identities and optional T6 scope.
- [x] Integrate Claude removal `235921d9`: remove spawn-entry label and gizmo
  centre ball; retain the active-piece origin cube and generic board typography.
- [x] Regenerate/review typography baseline: exactly two Live 2D spawn-label
  removals. Focused checks and pinned Godot gate passed; fresh post-migration
  full-verifier evidence is recorded in the typography integration note.
- [ ] T2S human square/aspect/seam comprehension and formal T2 transfer remain open.

### Shared no-polling governance migration

- [x] Install the owner-allowlisted distribution 1.6.2 / runtime 0.9.2 bindings
  with the unchanged native verifier and environment. Preserve current product
  work, mutable product authorities, telemetry decisions, external/blocked
  locations and execution holds. Product acceptance requires fresh snapshot-bound
  full-verifier evidence, retained separately from installation receipts.
- [ ] Review native hook trust and live runtime enforcement on each supported
  harness; installed configuration and synthetic checks cannot establish it.

### Explorer topology selection recovery (2026-11-16)

- [x] Remove the post-Möbius seam selection dead end: select the destination
  atomically using compatible cells or the stored Retry baseline, display recovery,
  and preserve rejected requests. Cover dropdown events and repeated switches.


### Explorer PR reconciliation

- #181 integration retains bounded Variant conversion and hostile-container
  regressions while preserving #184's Explorer implementation. Requirement
  dispositions for #170/#181/#182/#183 are recorded in
  `docs/history/pr_170_181_182_183_reconciliation.md`.
- [ ] Preserve outstanding novice, supported-window/fullscreen, physical-key,
  adjacency and T2/T2S/T7 acceptance from those PRs under the existing learning
  and topology gates; closing a superseded PR does not satisfy these duties.
- Governance #178 is integrated separately; fleet-wide adoption/evidence and
  owner hook trust remain distinct from repository merge verification.

- AV3 exact completion geometry: native provider already delivered in AV1; add
  detached single-transition presentation model, lifecycle invalidation, current
  signed-basis projection and fixture/native/app acceptance. Carry owner-tuned
  bubble-wrap gains from Claude; AV4 popping and AV5 falling remain separate.

- AV4 sequential popping: implement config-owned travelling intact-cell overlay,
  pre-clear survivor hold and destination suppression, synchronized bounded
  wavefront bubble audio, reduced-motion/lifecycle handling and rendered/tests
  evidence. AV5 animated survivor falling remains a separate next phase.

- AV5 survivor falling: implement post-pop canonical transverse fall wave with
  configured timing/easing, exact native source/destination paths and pooled
  transforms. Add distinct complete-board cleanup celebration and consistently
  port the existing configured1500-point cleanup bonus to native2D/3D/4D.
  Preserve other scoring exclusions and animation-independent native state.

- Add opt-in Large Debug Blocks in native 3D/4D Change Setup: board-sized slabs and mixed cuboids, config-owned recipes, setup validation and actual clear regression coverage.

- Current-build renderer: reuse ordinary cell geometry and batch compatible mesh parts; preserve speed/animation/appearance and measure debug-block refresh regression.

- AV6: native fixed-step N-D board-confined release, cell-extent swept boundaries and separate continuous signed-basis point mapping; batched intact cells and terminal/lifecycle integration. Escape/topology transport, pairwise collisions and broad capacity/device acceptance remain deferred.

- AV6 owner correction: preserve endgame cell speed by default and verify all-axis extent-aware game-space containment.

- P1 Designer configuration workspace — verify task navigation, detached Game Setup, versioned combined presets and history across 2D–4D. See [contract](architecture/live_presentation_designer.md#p1-configuration-workspace).

- Game settings redesign — section navigation, responsive picker, Game-only preferences, keyboard access and persistence. See [settings contract](architecture/godot_shell_settings_persistence.md#game-settings-navigation).

- Game Settings follow-up — verify in-play Reset View, controls persistence, Visibility and Motion. Playtest [Fit Board and temporary inspection](plans/game_camera_actions.md) on dense boards. Check preferred view save, replace, recall and clear across dimensions and viewport sizes. Playtest indicator clicks and drags in both cockpit layouts. Keep Help in sync with all player controls and check Mac key labels on each input change.

- [Gameplay-focused Concept C](plans/gameplay_focused_cockpit_c.md) is with Claude for review. Keep A/B available. Compare slider and presets inside always-accessible VIEW before choosing a widget. Track the remaining [session handoff](plans/audits/designer_session_closeout.md).

## Optional game history sync

Verify schema 6 aggregate retries, account isolation, offline deletion and
explicit upload consent with synthetic profiles in local and packaged builds.
Keep production collection disabled. See docs/architecture/game_history_sync.md.

The synthetic development migration and local export are implemented.
Keep detailed camera and tutorial coverage, hosted sign-in acceptance,
and real-user consent review separate from the development smoke checks.

## Development account lifecycle

Verify packaged sign-up, confirmation, password recovery, account linking,
macOS Keychain restoration, logout and sync against synthetic identities.
Exercise self-deletion only on disposable local Supabase. Keep production
deployment and real-user enrollment disabled.

Hosted password login, owner isolation, restart and offline synchronization
passed in the development package. Ordinary signup, confirmation, recovery
and self-deletion passed locally. Hosted Auth rejected reserved synthetic
email domains. A deliverable, controlled test mailbox remains necessary
for the hosted mail path.

- Game history ownership constraints validated. Check the storage monitor before synthetic batches and weekly during testing. See docs/architecture/game_history_sync.md.

### Production readiness for game history

Keep production collection disabled until these items are reviewed.

- Verify hosted registration, confirmation and password recovery with a
  controlled, deliverable test mailbox. Keep administrative provisioning
  separate from ordinary signup acceptance.
- Approve player consent, data retention and deletion procedures before
  enrolling real users. Reassess limits against representative gameplay
  under an approved collection plan.
- Assign storage alert ownership and evaluate automated warning and
  intervention notifications. Continue the documented manual checks.
- Bound malformed request traffic before database validation. The current
  submission counter limits successful transactions only.
- Investigate macOS Keychain writes stalling with a substituted HOME.
  Use the normal Keychain environment with isolated test data in the interim.

- History review acceptance requires cockpit transition, wire conformance,
  UI lifecycle, credential policy and disposable backend regression checks.
