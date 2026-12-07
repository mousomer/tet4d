# Design A/B legacy requirement audit for PR #252

Role: audit
Status: requirement reconciliation complete; applicable runtime and human acceptance pending
Audit input: PR #252 at `533f1902`, based on design `0d32cc44`
Owner decisions: 2026-12-06, recorded in [Graphical Language Adoption][adoption]
Source of truth: [adoption sequence][adoption] and [A/B target][target]; this audit owns only requirement dispositions and evidence gaps

## Scope and evidence boundary

Review the Stage 56 task, all fourteen Stage 56H gameplay findings, all seven
presentation recommendations, Stage 57 ergonomics, Stage 58/59 readability,
and each remaining visual-cleanup item. A is the default and B is selectable;
layout approval applies to the current development stage. It does not assert
that every state, viewport, accessibility combination or platform has passed.
The old 190/200 choice is a different historical comparison, not another name
for Concept A/B. It is superseded, with no winner to choose.

This is document and source inspection, not a new game playtest. Existing
implementation/test records below are evidence references, not rerun results.
No runtime defect is newly reproduced or closed here. AV0's native event,
fractional-4D geometry and resource audit is still implementation preparation;
this legacy audit does not satisfy it. No authority transfers, numerical
parity, platform acceptance or blanket Stage 56/58/59 closure are claimed.

Disposition vocabulary:

- **Keep:** binding behavior/invariant, retain with its existing owner.
- **Adapt:** preserve the purpose; replace obsolete placement or measurement with A/B acceptance.
- **Supersede:** a named newer owner decision replaces the old requirement.
- **P5:** approved work owned by AV0–AV9; implementation and acceptance pending.
- **Defer:** outside this P5 scope; retain the named backlog/decision, not a prerequisite.
- **Decision:** unresolved product choice; preserve current behavior until decided.

IDs below identify individual obligations; grouped test runs in the sheet must
still report each cited ID separately. “Recorded” means historical evidence is
available; “pending” identifies the precise current acceptance gap.

## Stage 56 task and responsive contracts

Source: [Stage 56 task][task], acceptance criteria 1–6 and stages A–G.
Replacement owners: [A/B adoption][adoption], current input/camera/geometry
contracts named by that task, and [responsive panel contract][responsive].

| ID | Legacy requirement | Disposition and current A/B requirement | Evidence retained / remaining acceptance |
| --- | --- | --- | --- |
| L01 | AC1: horizontal W1–W4; activity never reorders/resizes slots | Adapt: stable semantic slice membership/order and activity-independent geometry remain; four horizontal slots are not a universal rule for custom slice counts or adaptive tiling. Ordinary W-slice matrix remains default. | Task 56B and 58B records; inspect five/seven slices and signed bases in both layouts; P4 is independent. |
| L02 | AC2: bottom deck ordered PIECE, VIEW, PIECE STATE | Supersede fixed placement: A has right previews/stats and controls footer; B has header stats and side controls. Keep board/control non-overlap and reachable actions. | Adoption P3 as-built/captures; applicable A/B viewport review pending. |
| L03 | AC3: Piece/View distinct passive contract-derived guidance | Keep semantic distinction, passive keycaps and authoritative bindings; adapt arrangement to A/B and current View disclosure. | Task 56C injected-contract evidence; verify guidance/rebinding without inventing actions in each dimension. |
| L04 | AC4: HOLD/NEXT adjacent shared thumbnail consumers; explicit empty Hold | Adapt placement to approved preview cards (including B's paired 3D/4D previews); keep shared queue/Hold geometry, empty state and readable captions. | Task 56D–F and P3 records; empty/occupied Hold and NEXT visible at 1440×900 in A/B. |
| L05 | AC5: Designer and gameplay/input/camera/queue/hash/replay unchanged | Keep isolation; later separately approved progression changes are the baseline, not a regression to the older level cap. | Existing deterministic/Designer contracts; no new execution in this audit. AV9 must compare effects on/off. |
| L06 | AC6: 190/200 captures and a final human winner | Supersede winner and fixed heights. Keep real-window, constrained, occupied-Hold and Designer-isolation coverage using current A/B. | Owner approves A/B direction; applicable runtime acceptance remains separate. |
| L07 | 56A: rosette follows exact B/L/control-frame snapshot; no independent camera/input/native owner | Keep in 4D; retain camera-driven 3D path. | Task 56A record; signed-basis/view operations remain regression obligations. |
| L08 | 56B: scale-maximizing deterministic tiling, monotonic assignment, stable fit invalidation | Keep behavior; supersede universal expected row counts and the at-most-two-row preference with 58B's actual-viewport scale scorer. | [58B evidence][58b]; unchanged geometry for active-piece/style changes, resize settlement and correct fit remain required. |
| L09 | 56C: same semantic action rows across densities; no parallel binding inventory | Keep dimension filtering and binding authority; adapt visible arrangement/disclosure to approved P3 legends. | Task 56C; current View header closed in Play/open in Explore per adoption, remembered separately. |
| L10 | 56D: shared cockpit, no rendering/input authority; 42/33/25 deck allocation | Keep shared ownership; supersede fixed ratios, bottom deck and historical measured rectangles. | Adoption P3 and current cockpit owner; A/B selection is independent of color theme. |
| L11 | 56E: 3D controls have no W/4D actions; existing renderer and camera ownership | Keep dimension-truthful controls and state isolation; historical viewport-area gain is evidence, not a new rectangle lock. | Task 56E and 58B drawn-board floor; current A/B review. |
| L12 | 56F: 2D move/drop/rotate and Fit/Reset only; onboarding survives; styling must not refit camera | Keep contracts; adapt deck location. No invented depth/pointer/4D controls in 2D. | Task 56F/56F-R; fresh onboarding and theme/layout changes must preserve view. |
| L13 | 56G: no overlap, reachable modules, responsive resize, readable guidance | Keep outcomes; supersede universal 22px helper text, 220px deck rows and fixed bottom ordering. Use current typography/accessibility and measured A/B fallbacks. | Adoption P3 + responsive owner; no truncation or inaccessible actions at supported sizes/scales. |
| L14 | 56G-R: real window/stretch/HiDPI coverage, useful board fit | Keep physical/logical size distinction; retain historical matrix as evidence, add current A/B reference and compact cases. | Recorded 56G-R captures do not certify new layouts; sheet S4/S5 below. |
| L15 | 56A→…→56I serial completion, 56H before 56I and 190/200 | Supersede for design sequencing. Apply individual rows and adoption order; do not reopen historic stage implementations. | No blanket stage gate; baseline and AV acceptance remain distinct. |
| L16 | 56H-R bounded cross-layer exception | Keep exact repair scope and authority boundaries as historical contracts. P5 is separately approved; it does not broaden 56H-R. | AV3 may require reviewed native transition metadata, not changed gameplay rules or Godot clearing logic. |

## Stage 56H gameplay findings, one by one

Source numbers refer to [pre-review Part 1][review]. Repair implementation
records are in [56H-R][repair]. “Keep” retains the corrected behavior; it does
not require redoing an implementation recorded complete.

| ID | Original finding | Disposition / current requirement | Evidence retained / remaining acceptance |
| --- | --- | --- | --- |
| H01 | 1: quick entry runs fixture sessions | Keep ordinary validated sessions, real catalogs and tuned speed; adapt launch to fresh Ready Play·2D/restored selection, explicit Start. | R1.1 + adoption P3; `test_ordinary_live_entry.gd` exists; fresh/saved S1 pending. |
| H02 | 2: NEXT/HOLD below fold/cut off | Adapt obsolete deck order to A/B preview placement; retain no-scroll visibility at 1440×900 and legible empty/occupied state. | R3.1/P3 records; compact policy is C02, not implicit 1280 acceptance. |
| H03 | 3: held blocked soft drop prevents locking | Keep lock progress under held blocked drop without changing successful-drop semantics. | R1.2 + `test_blocked_soft_drop_locking.gd`; S2/S3 retain floor-held cases. |
| H04 | 4: grounded movement does not extend lock | Decision, not an automatic bugfix: preserve current native locking. A lock-delay/reset change requires a separate product/native contract. | Pre-review marks question; no new delay approved by A/B or P5. Does not block unrelated AV work. |
| H05 | 5: level never increases | Supersede obsolete defect/default: merged progression uses persistent per-mode toggle, default 20 clears and uncapped earned levels, separate configured speed curve. | PR250/251 and [setup contract][setup]; AV1/2 level cue consumes derived level, never owns progression. S6 acceptance pending. |
| H06 | 6: restart keys differ and no confirmation | Keep contract-derived effective keys and frozen setup/prefs; decision on a universal binding/confirmation stays separate. Do not silently remap R or Backspace. | [Stage 57 ownership][cockpit] and setup contract; S2/S3 test key + button, playing/paused/terminal. |
| H07 | 7: Ctrl+arrows triggers macOS Spaces | Keep owner-approved OS-safe binding from R2.3/current LiveInputContract; no new keymap from this audit. | R2.3 + `test_live_soft_drop_binding.gd`; real simultaneous-input test S3. |
| H08 | 8: gameplay advances after focus loss | Keep automatic pause and deliberate resume; AV must not keep obsolete sounds/motion active through suspension. | R2.1 + `test_live_focus_loss_pause.gd`; baseline S3, AV9 interruption test. |
| H09 | 9: source command opens Designer/dead authoring actions | Keep explicit game_bootstrap entry and product boundary; Designer retains authoring. | R3.3, README + `test_product_bootstraps.gd`; game launch sheet S1. |
| H10 | 10: guide runs a lethal background game and teaches only camera | Keep onboarding suspension and existing gameplay/control guidance; A/B placement must not consume board floor. | R2.2, adoption small-window notes + onboarding tests; S1/S4 fresh guide. No wholesale tutorial redesign required. |
| H11 | 11: 6×6 2D default | Supersede question: approved Standard 10×20, Large 12×24; explicit custom dimensions remain supported. | Repair decision + setup contract; inspect fresh Standard and retained custom preference in S1. |
| H12 | 12: RUNNING badge while paused | Keep truthful Ready/running/paused/onboarding/terminal state from app flags; effects cannot change session status. | R1.3 + `test_live_pause_status.gd`; S3 including guide/focus states. |
| H13 | 13: same default seed/order | Decision: fixed/generated policy and Restart/New Game semantics follow current setup owner; do not change defaults to solve sound/animation. | Setup contract and Stage 57; S2 records effective seed policy. Randomness choice is not an AV gate. |
| H14 | 14: Retina opens below supported envelope | Keep usable initial logical size/HiDPI path, adapt containment to A/B rather than old deck rectangles. | R2.4 fresh-launch images; S1/S4 record window points/backing scale, no new platform claim. |

The pre-review's unverified Esc, long sessions and feel are not established
defects. Keep Esc/control discovery and sustained play in S2/S3; human feel
remains a human result. No historical screenshot proves current acceptance.

## Presentation recommendations and Stage 56I polish

Source numbers refer to [pre-review recommendations][review]; broader polish
remains bounded by [programme UI review][programme] and approved adoption.

| ID | Recommendation | Disposition / replacement | Evidence or remaining acceptance |
| --- | --- | --- | --- |
| V01 | 1: board-first, side previews, on-demand helpers, 40% target | Adapt to approved A/B, current View disclosure and 58B drawn-board measurements. Do not impose a new 40% viewport ratio or remove approved legends. | Adoption P3; board-first/current floor and legibility in S4. |
| V02 | 2: 150–250ms clear flash/collapse | Supersede proposed generic flash/timing with approved AV3–AV5 exact-cell sequential pop then survivor fall. | AV0–AV9 plan; values remain config-owned provisional tuning, Reduced Motion static cue. |
| V03 | 2: hard-drop impact and lock flash | P5: AV1 event routing and AV2 sound; restrained visuals only within approved feature scope. | Once-per-transition, no duplicate drop/lock cue; AV9 review. No unrelated camera shake inferred. |
| V04 | 2: game-over card, score, restart | Keep existing terminal banner/access; P5 AV6–AV8 adds persistent intact cells without delaying Restart. | Existing live_game_over_banner owner; AV9 terminal/restart tests. |
| V05 | 3: small sound set and mute | P5 AV2, including Hold, rejected-action and level cues in approved plan. | Existing `config/audio/sfx.json` is reference; “project has no audio” means historical Godot live gap, not absence of Python audio. Listening/persistence/mute acceptance pending. |
| V06 | 4: player-facing copy, prominent score, no fixture/debug vocabulary | Keep R3.2 and approved A/B stat roles; no developer event names leaked by AV feedback. | R3.2 + `test_player_facing_copy.gd`; human current S1/S2. |
| V07 | 5: new title/attract screen | Supersede mandatory front door with approved direct cockpit Ready launch; title art/attract mode deferred independent work. | Adoption P3; no title build required for P5. |
| V08 | 6: opaque cells, lighting/AO, cross-slice pulse | Supersede blanket opaque replacement with owner-approved full-hue transparent Luminous cells; preserve 58C hierarchy. Extra lighting/AO/pulse deferred, not implied by P5. | Target tuning + accepted 58C tradeoffs; specific contrast/background defects remain C04/C05. |
| V09 | 7: 60–80ms move/rotation interpolation | Defer separate product polish. Approved P5 animates completion/endgame; event names do not authorize smoothing live input poses. | No gameplay delay or independent rotation math; requires its own presentation acceptance if adopted. |
| V10 | Score popups, logo/art, broad theme polish mentioned in Part2 | Defer beyond approved P5 unless separately approved; use current HUD and shared settings/style ownership. | No invented score popups/theme/branding acceptance gate. |
| V11 | Stage 56I as a general polish bucket | Supersede blanket prerequisite; preserve only individually mapped defects/approved features above. | Applicable baseline sheet precedes P5; future polish stays separately tracked. |

## Stage 57–59 and remaining cleanup obligations

Sources: [Stage 57/58/59 backlog][backlog], [cockpit architecture][cockpit],
[58B evidence][58b], [58C acceptance][58c] and [cleanup rows][cleanup].

| ID | Legacy requirement / open item | Disposition / current A/B requirement | Evidence retained / remaining acceptance |
| --- | --- | --- | --- |
| E01 | 57A effective configured guidance, no Settings trip | Keep shared LiveInputContract and InputMap binding display, including Unbound and refresh while paused; adapt placement to A/B. | Backlog records implementation and macOS review; current layout discoverability S2/S3. |
| E02 | 57B Restart/New Game from playing, paused, terminal | Keep immediate actions, canonical frozen setup/prefs, current seed policy and retained view. | Stage 57/setup record; P5 may not wait for terminal animation before enabling actions. |
| E03 | 58B maximize drawn board, style-independent geometry | Keep current drawn-board floor/height-limited3D fit; supersede old viewport-share metrics and fixed shell rectangles. | 58B Oct25 amendment: floors 0.18/0.32 at 1280×720 are recorded drawn-board checks, not new constants to copy into AV code; S4 uses owning tests/config. |
| E04 | 58B scale-first adaptive tiling and canonical gaps | Keep responsive scorer, semantic assignment, source extents and no active-piece-dependent layout. P3 live tighter gutters are approved; replay spacing stays canonical. | 58B + adoption P3; asymmetric/signed/five-seven slice S5. |
| E05 | 58B native-resolution render, logical-vs-backing size, MSAA | Keep rendering-resolution contract and existing config ownership; no AV node count or line-width workaround. | 58B recorded platform evidence; current measurement remains implementation/acceptance work, not run here. |
| E06 | 58C hierarchy and accepted blue/far-slice/performance tradeoffs | Keep recorded macOS acceptance; adapt materials to newer Luminous hue/transparency decision. Do not reopen 58C wholesale or use old measurements as new Luminous results. | Nov2 owner record; dark-hue residual C04 remains open. |
| E07 | Grid modes/occlusion and gameplay/camera recovery | Keep cells above scaffold, style-independent grid preference, no geometry clipping, Fit/Reset distinction and replay isolation. | Cockpit/visual owners; AV overlays must preserve those semantics. |
| C01 | Stage59 rotated W-label identity/detachment/clipping | Keep open baseline evidence gap. Labels derive signed semantic axis/slice identity, stay associated, fit viewport and avoid neighbours. | Existing anchor tests do not prove projected-text bounds; S5 real captures at default/oblique/near-axis/front/back/zoom,5/7 slices. P4 tags do not close this. |
| C02 | Legend scrolling at 1280×720 vs 1440×900 | Adapt: retain 1440×900 A/B no-scroll assertion. Historical 1280 no-scroll cannot be claimed for design without current evidence; current P3 permits constrained helper fallback. | S4 records size/scale/guide/density and whether full legend fits. Any conflict at the supported reference size needs named owner disposition; preserve 1280 3D board floor. |
| C03 | Shown Designer A/B snapshot replacement does not refresh preview | Keep named deferred Designer defect; isolate it from ordinary Play unless AV tooling touches that path. These snapshot slots are not cockpit Concepts A/B. | Backlog Stage 57 + [Designer contract][designer]; shown-slot replacement regression and actual displayed refresh required to close, not a P5 baseline gate. |
| C04 | Dark active blue/red/purple vs same-hue settled cells | Keep bounded comparison open; do not undo accepted hue/tradeoff or assume A/B approves contrast in every state. | Current Luminous/surviving-style captures/measurements and owner disposition S5; no unconditional opacity/emission rewrite. |
| C05 | Tron Grid Flow background competes through board | Keep bounded current-style review, separate from future Tron language. | S5 with background on/off and High Contrast; fix only demonstrated competition or record acceptance/explicit deferral. No old theme restoration. |
| C06 | Inert catalog display.grid_mode declarations | Keep reconciliation task; grid is an independent preference. Explain/remove inert preset fields through owning config path; do not make styles override grid. | Config trace/documented disposition required before claiming resolved; runtime/config edit outside this PR. |

## Adapted applicable-baseline playability sheet

This replaces the obsolete 190/200 choice in the repository's legacy human
session checklist. It is a runnable checklist definition, not an executed
sheet, an external artifact update or a new human acceptance claim. Preserve
old sheet answers and recipes; map results by the IDs above rather than
silently rewriting historical outcomes. The external sheet, if reused, must
carry these IDs and revision-specific design launch instructions.

For every run record commit/build, device/OS/renderer, client size in logical
points and backing scale, layout A/B, dimension/extents/seed policy, profile
fresh/saved, style, UI scale/density, High Contrast, Reduced Motion, relevant
IDs, observation, evidence link and result (pass/fail/not run/deferred).
Deferred results name the owner decision and next action; no blank means pass.
Use game_bootstrap from the revision being accepted. Design opens Ready;
do not import master's menu-first or removed-worktree launch recipes.

| Sheet row | Procedure | Individual obligations / pass boundary |
| --- | --- | --- |
| S1 Entry/setup | Fresh profile: Ready Play·2D, no falling until Start, Standard 10×20; saved profile restores selection/dimension only. Start, guide, setup change, invalid draft recovery; inspect game/Designer boundaries and Retina launch. | H01,H09–H12,H14,V06,V07; no fixture/dead controls, truthful states, usable guide and actions. |
| S2 Sustained gameplay | In A then B, play2D/3D/4D through repeated locks/clear, move/rotate/drop, empty/occupied Hold and NEXT, key+button Restart/New Game while playing/paused/terminal. Record current seed/ground-lock behavior without changing it. | H02–H06,H13,L03–L05,E01/E02; sustain play/discover actions, retain frozen setup/view; unresolved product choices are recorded separately. |
| S3 Lifecycle/input | Hold blocked soft drop at floor; macOS simultaneous movement+soft drop; pause, focus away/back, guide, Esc/menu, Restart/Play Again. Rebind applicable actions where supported and inspect displayed guidance. | H03,H07,H08,H10,H12,E01/E02,L07/L09/L11/L12; no silent simulation/resume, truthful keys/status and dimension-filtered actions. |
| S4 Responsive A/B | A/B,2D/3D/4D at 1440×900 and 1280×720, then supported constrained sizes, large UI scale, guide open/closed, empty/occupied Hold, fresh/saved settings. Resize during play; repeat4D hard drops with steady helpers. | L02/L04/L06/L10–L14,H02/H14,V01,E03/E05,C02; board floor, controls/previews/actions reachable, no flicker/overlap; record no-scroll/fallback policy separately. |
| S5 Spatial/readability | Standard/compact A/B, signed bases and asymmetric5/7-slice4D boards; default/oblique/near-axis/front/back/zoom-out. Blue/red/purple active vs settled; background comparison; High Contrast/Reduced Motion. | L01/L07/L08,E04/E06/E07,C01/C04/C05; semantic labels and projected text contained, board legible. Historical tradeoffs retained; current acceptance needs evidence. |
| S6 Progression | Fresh default enabled/20, disabled and custom threshold, save/reload; earn level > 10; Restart retains active prefs and next Start uses changed preferences. | H05; no level10 cap, no audio/visual event changing cadence or canonical identity. AV cue acceptance waits for AV implementation. |

## Execution consequences

Requirement reconciliation is complete for the declared source set; applicable
baseline acceptance is **not** complete. No new layout selection, universal
bottom deck, old fixed heights/ratios or blanket Stage 56H/56I closure is needed.
Resolve only reproduced baseline defects or obtain explicit acceptance/deferral
for the named rows. Do not silently classify untested rows as fixed. In
particular C01/C02/C04/C05 need current visual dispositions; C06 needs its
configuration disposition; C03 remains explicitly outside ordinary Play scope.

After the applicable baseline rows are accepted or explicitly deferred by the
owner, follow AV0–AV9. Preserve native semantics, authoritative transitions,
input cadence, camera/basis, accessibility and persistent settings. AV0 still
establishes exact event geometry/provider ownership. AV9 adds effects-on/off
hash identity, once-only delivery, cancellation/pause/focus/mute behavior,
resource/frame-time evidence and human sound/appearance acceptance in both
layouts. P4, future Tron, move interpolation, new lock policy and unrelated
Designer repairs do not become prerequisites. Deliver accepted scope to master
only through its separately reviewed integration; this audit changes no runtime.

## Verification scope for this documentation update

The owner explicitly requested only manifest integrity checks and no canonical
verifications. Run `./gov check` against the final documentation checkout;
resolve manifest provenance with `./gov resolve`. No repository full gate,
Python/Godot/native suites, rendered captures or platform checks are run or
claimed for this audit. Runtime/AV implementation keeps its normal evidence
obligations; this exception belongs only to PR #252's documentation audit.

[adoption]: https://github.com/mousomer/tet4d/blob/design/docs/plans/graphical_language_adoption.md
[target]: https://github.com/mousomer/tet4d/blob/design/docs/design/graphical_language/README.md
[task]: https://github.com/mousomer/tet4d/blob/design/docs/tasks/live_4d_cockpit_convergence.md
[review]: https://github.com/mousomer/tet4d/blob/design/docs/plans/stage_56h_playability_review.md
[repair]: https://github.com/mousomer/tet4d/blob/design/docs/plans/stage_56h_repair_plan.md
[cleanup]: https://github.com/mousomer/tet4d/blob/design/docs/plans/visual_cleanup_completion.md
[backlog]: https://github.com/mousomer/tet4d/blob/design/docs/BACKLOG.md
[cockpit]: https://github.com/mousomer/tet4d/blob/design/docs/architecture/godot_vector_arcade_cockpit_overhaul.md
[responsive]: https://github.com/mousomer/tet4d/blob/design/docs/architecture/godot_shell_layout_stabilization.md
[setup]: https://github.com/mousomer/tet4d/blob/design/docs/architecture/editable_board_setup_and_persistence.md
[designer]: https://github.com/mousomer/tet4d/blob/design/docs/architecture/live_presentation_designer.md
[58b]: https://github.com/mousomer/tet4d/blob/design/docs/design/stage_58b_readability_evidence.md
[58c]: https://github.com/mousomer/tet4d/blob/design/docs/history/stage_58c_owner_acceptance_2026_11_02.md
[programme]: https://github.com/mousomer/tet4d/blob/design/docs/plans/professional_godot_game_programme.md
