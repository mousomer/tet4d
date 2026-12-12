# AV0 gameplay feedback: technical inventory and candidate contract

Role: audit
Status: AV0 complete — contract reviewed, reproducible fixtures checked, rendered baseline measured with explicit failures
Baseline: design `27031f74` (merged PR #252); runtime inherited from `0d32cc44`
Scope owner: [P5 AV0–AV9](https://github.com/mousomer/tet4d/blob/design/docs/plans/gameplay_audiovisual_feedback.md)
Design sequence: [approved A/B adoption](https://github.com/mousomer/tet4d/blob/design/docs/plans/graphical_language_adoption.md)
Legacy dispositions: [individual audit](design_ab_legacy_requirements.md)

## Completion boundary

AV0 is complete as an implementation-preparation audit. The
[reviewed contract](https://github.com/mousomer/tet4d/blob/design/docs/architecture/gameplay_feedback_transition_contract.md),
reproducible fixtures and [rendered baseline](https://github.com/mousomer/tet4d/blob/design/docs/design/av0_rendered_performance_baseline.md)
provide its exit evidence. Missing receipt/mapping implementations and measured
resource failures are explicit AV1/3/6 requirements, not claimed fixes. Runtime
behavior/settings/golden schemas remain unchanged. Review is Codex source and
fixture review; Claude was coordinated and invited, not credited with approval.
No native authority transfer or visual/platform acceptance is claimed.

Coordination before inspection: agent-board claim
`m-20261207T001322Z-codex-5aaf1f` names Codex as sole writing session and
notifies Claude of the scope and separate checkout. No conflicting claim was
open. Claude read-only contract review is requested; no acknowledgement or
review approval is inferred. Do not fork overlapping implementation work.

## 1. Complete live-mutation entry inventory

Paths below are repository-relative. Shared app refers to
`godot/Tet4D.Godot/scripts/app/trace_replay_app.gd` at the pinned baseline.

| Entry | Current owning path / observed behavior | Required feedback boundary |
| --- | --- | --- |
| Initial keyboard/controller dispatch | `_dispatch_live_command` routes `_live_command`; it returns true when dispatched, not native acceptance. Relative move/rotation intents use ControlFrameMapping first. | Preserve source intent and canonical command separately; accepted/rejected comes from provider, never the dispatch bool. |
| Held movement and soft drop | `_process_live_input_repeat` → `_process_live_repeat_action` → shared dispatch. Initial key action and repeat are separate attempts. | At most one receipt per actual attempt; keep repeat origin for audio throttling. Automatic soft-drop repetition stays silent per AV2. |
| Automatic gravity | `_process` → `_live_command(mode,"tick")`; guide/pause/game-over guards already own simulation timing. | Same mutation observer; source=gravity. Moving ticks silent, genuine lock/clear/terminal events still observable. No second tick from feedback code. |
| Hard drop | ND `play_command` invokes GameStepperND, then lock/clear/spawn; 2D owns its equivalent. One call can produce several effects. | One transaction with ordered drop/lock/clear/terminal information, audio precedence avoids duplicated drop+lock cues. |
| Hold | Native shared lifecycle `hold` swaps/spawns, sets availability, can end in blocked spawn. | Native accepted result; no sound on rejected repeated Hold. Include terminal transition if spawn fails. |
| Tick locking | `PlainSessionLifecycle::tick_lifecycle` tries soft drop; failed drop locks/spawns. Tick status can become game_over. | Cannot treat status=accepted as the complete event inventory. Need actual lock outcome and terminal edge, even when active shape repeats. |
| Reset/Restart/Play Again | `_reset_native_live_session` → bridge.live_reset, or random-policy `_reset_live` → `_start_configured_live_game` and checked configure. | Both paths invalidate the previous generation and all sounds/effects. Respect current random/fixed seed policy and frozen progression preferences. |
| New setup/mode Start | `_start_configured_live_game` → live_configure_checked; progression envelope removed before native validation. | Cancel old generation before attempting replacement; successful configure creates generation, failure leaves no stale effects and follows existing session behavior. |
| Legacy/diagnostic session initialization | Bridge `initialize_live_session`; explicit native reset/tick/apply APIs remain public. | If these paths are included later they must use the same provider capture, not a second gameplay implementation. Replay/Explorer are outside initial delivery. |
| UI refresh, resize, camera/basis, profile/settings | `_refresh_live_snapshot` reads native JSON, computes derived speed, refreshes ghost/render/HUD. These reads also occur without gameplay commands. | Read-only refresh emits no move/rotate/lock/clear sounds; settings do not replay old events. Distinguish derived level change after a transaction from initial read. |
| Pause/focus/guide/menu/parse failure/exit | Existing app/HUD owners gate simulation and input; fallback snapshot is synthesized on JSON failure. | Suspend current effects/audio per lifecycle, clear on parse failure/session destruction and on navigation to replay/Explorer; fallback snapshot never invents game_over or clear events. |

Provider chain: bridge `scripts/native/tet4d_core_bridge.gd` →
`native/tet4d_core/src/godot/tet4d_core_api.cpp` (`live_apply_command`,
`live_tick`, reset/configure and snapshot APIs) → `Plain2DSession` /
`PlainNDSession`, with `detail/plain_session_lifecycle.hpp` shared routing.
The ordinary app currently mutates through live_apply_command, including the
"tick" command; the separate live_tick API must not become an uncovered path.

## 2. What the provider exposes, and what it discards

`Plain2DSession::snapshot_json` and `PlainNDSession::snapshot_json` expose
post-transition active/locked cells, lines, score, game_over/reason, last
command/status and frame_index. ND emits empty event_lines/event_markers.
The bridge command result is a status String, not a typed effect receipt.
command_count/frame_index advances for ticks and supported play attempts but
not uniformly for unsupported/rejected-terminal commands; reset returns it to
zero. It cannot alone identify every attempted action across sessions.

At `native/tet4d_core/src/core/plain_2d.cpp`, Board2D::clear_full_lines
computes full_rows, skips those cells, shifts survivors and returns only a
count. At `plain_nd.cpp`, BoardND::clear_planes similarly computes
full_levels and compacted coordinates and returns only a count. The lock
owners insert the just-locked piece before clearing. The necessary information
exists during the operation but is discarded before the app sees it.

**Gap AV0-G1:** exact removed cells/colors/layer indices and survivor
source→destination mapping are absent. Post-clear occupancy subtraction cannot
recover them when survivors occupy removed-cell coordinates. Identical next
piece geometry is also not a reliable lock indicator. Do not infer this data
in GDScript or modify gameplay order/RNG to expose it. Capture at the existing
native lock/clear seam, while preserving old return/status/hash behavior.
Terminal rendering starts from actual final native locked cells, including
existing out-of-bounds/failed-spawn behavior; do not assume every failed lock
inserted a whole piece or correct unrelated native behavior in this work.

## 3. Provider/consumer review disposition

The [reviewed contract](https://github.com/mousomer/tet4d/blob/design/docs/architecture/gameplay_feedback_transition_contract.md)
resolves the draft below: detached latest-receipt accessor, explicit native
revision plus app generation/attempt identity, all-survivor coverage, failure
semantics and cancellation. The original inventory bullets are design inputs;
the reviewed contract controls the next implementation slice, not a shipped API.

- Native captures one detached, read-only receipt for each attempted native
  mutation at the owning session path. Existing String APIs and snapshots
  remain compatible. A candidate latest-receipt accessor is idempotent on
  repeated reads; it does not apply or drain commands. Capture must include
  direct tick/reset/configure paths as well as apply_command.
- App wraps receipts with an app-owned session generation and attempt ordinal,
  plus input origin (direct, repeat, gravity, lifecycle). Neither ordinal nor
  receipt participates in canonical gameplay serialization, hash, RNG or replay
  identity. Command count is an observation, not the unique receipt ID.
- Common fields: dimension, command, authoritative outcome, pre/post terminal
  state/reason, optional drop displacement and explicit lock/hold outcome.
  A single command may have several outcomes; do not reduce it to one name.
- Completion payload: gravity axis, ordered completed layer indices, exact
  canonical pre-clear cells with color IDs after insertion of the locked
  piece, and survivor records with source, destination and color/identity
  local to the transition. Include newly locked survivors where applicable;
  unaffected cells may be omitted only if the contract says so explicitly.
  IDs need not become persistent gameplay-cell IDs.
- App-owned presentation feedback owner routes once by generation/attempt/event
  ordinal after the authoritative result. Derived level cue compares previous
  and current configured progression result for that transaction; disabled
  progression, initial reads and preference edits do not create false cues.
- Existing renderer/cell material owners render detached overlays. Suppress
  corresponding final-state duplicate survivors only for the active overlay;
  never alter the native board. Cancel/finish stale effects before later
  transitions; bounded queues, no input/gravity delay. Session reset invalidates
  all prior receipts/overlays even if native frame_index restarts at zero.
- Initial consumer scope is ordinary live2D/3D/4D only, shared across A/B.
  Replay and Explorer are excluded by mode, not by guessing trace contents.
  Unsupported commands get no gameplay sound; rejected-action feedback must
  follow AV2 throttling. Native parse failure clears rather than fabricates.

Provider/consumer acceptance must establish identical state/hash/queue/RNG
for legacy API vs feedback-enabled paths, including clears, terminal failure,
reset and invalid commands. New metadata carries no gameplay authority. Review
native memory bounds/ownership: values with bounded lifetime, no leaked core
pointers or append-only event history. Ordinary reads must not mutate receipts.

## 4. Audio, settings and endgame reuse

| Source inspected | Reuse / bounded gap |
| --- | --- |
| `config/audio/sfx.json` | 16 existing definitions, not the preliminary 15 estimate: menu_move/menu_confirm, move/rotate/drop/lock/clear/game_over, endgame_crack/pop/boom and five explosion bounce/collision/seam cues. No authored hold, rejection or level-up definition yet. Review additions through this config, not constants. |
| `src/tet4d/ui/pygame/runtime_ui/audio.py` | Existing cached sine synthesis and master×effects×mute model are reference. Do not copy pygame mixer calls or its numeric defaults into Godot code. Listening/envelope tuning remains AV2. |
| `tools/migration/export_config_bundle.py`, bundled config | audio_defaults category already exports `config/audio/sfx.json`; source_files contains it. Reuse bundle machinery; no second hand-maintained audio copy. |
| `godot/Tet4D.Godot/config/shell_settings_registry.json`, `scripts/ui/settings/settings_store.gd` | High Contrast and Reduced Motion already persist; no audio/mute/volume entries found in the registry. AV2 must add only missing preferences to this owner and preserve profile migration/scroll behavior. |
| `scripts/ui/accessibility/accessibility_policy.gd` | Reuse current policy; Reduced Motion static terminal/clear cue, no displacement/bright flash; mute must stop voices promptly without changing gameplay. |
| Python `endgame_animation.py` and `locked_cell_explosion/{model,simulation,audio}.py` | Reference lifecycle, canonical cell ordering, seeded N-D initialization and boundary concepts. Separate gameplay RNG. Do not copy old shatter/fade, sampling, relic presets, seam or pairwise collision behavior into approved intact persistent cells. No full simulator parity claimed. |
| `scripts/rendering/{cell_renderer,trace_scene_renderer,particle_renderer}.gd`, `scripts/ui/replay_visuals.gd` | Reuse cell shape/material path. ParticleRenderer uses shell/core spheres and optional cylinder/history meshes; it is not the intact-cell renderer. Current replay particle interpolation is not native completion metadata or live endgame simulation. |
| `scripts/ui/live_game_over_banner.gd` | Preserve final score and immediate restart access; do not wait for release animation to enable lifecycle actions. |

All new envelope, wave, fixed-step, restitution, damping, voice/resource and
rate-limit tuning belongs in the relevant validated configuration/export owner.
The plan's eight voices, timings, 1/60 s and 512 cells are provisional; this
inventory does not install code constants or silently approve new limits.

## 5. Geometry blocker: fractional 4D and escape

**Gap AV0-G2:** `scripts/rendering/trace_coordinate_mapper.gd` calls
SliceBasis4D.presentation_coordinate for 4D, even from its non-strict point
mapping. `scripts/presentation/slice_basis_4d.gd::_valid_coordinate` requires
integral in-range values on every axis; `_coordinate_for_signed_axis` returns
an int. ProjectionLayout returns Vector3.ZERO when decomposition fails.
Thus the inspected path does not establish continuous fractional 4D motion or
out-of-board escape support. Replay's lerp between already mapped endpoints
does not prove this capability and can mask invalid input at the origin.

Preserve strict cell mapping for gameplay/inspection. Design a separate
presentation-point path with finite real N-D coordinates, signed-axis reflection
and continuous transition between displayed slice anchors, including asymmetric
extents. Specify boundary behavior separately for board-confined and escape;
a viewport edge is not a physical 4D boundary. Existing adaptive slice rows
make anchor interpolation a presentation contract needing explicit fixtures;
no proposed interpolation may change slice membership or canonical cell layout.
Review orientation changes and clean cancellation with the current mapper owner
before implementation. No mapping fix or render acceptance is claimed here.

## 6. Resource inventory and baseline measurement gap

Authoritative capacity source: `contracts/board_extent_contract_v1.json`.
Do not confuse maximum board capacity with actual occupied cells at game over.

| Mode | Default shape / capacity | Maximum extents / capacity |
| --- | --- | --- |
| 2D | [10,20] /200 | [16,30] /480 |
| 3D | [6,10,6] /360 | [10,24,10] /2,400 |
| 4D | [5,10,4,4] /800 | [12,24,8,12] /27,648 |

**Gap AV0-G3:** provisional 512 independent cells is below even default 4D
capacity. Do not cap the supported board, discard cells or substitute spheres.
Measure actual terminal occupancy and batching/pooling costs; retain identities
when rendering with reduced simulation detail. Owner review remains required
for any sampling/low-detail fallback under AV8. Naive pairwise collisions at
maximum capacity are outside the first delivery; boundary bounce is separate.
Current trace renderer recreates particle nodes on snapshot render; blindly
reusing it for a persistent field would add churn and multiply meshes.

**AV0-G4 disposition:** the [rendered baseline](https://github.com/mousomer/tet4d/blob/design/docs/design/av0_rendered_performance_baseline.md)
now records fifty sampled combinations, six under-target redraw cases and an
independently reproduced maximum-density allocation failure. GPU timing is
explicitly unavailable on this Metal build. The prior source-only measurement
gap is closed as an audit; no performance pass or maximum-density support is
claimed. Reuse its exact fixture/process protocol for effects-on/off comparison,
including A/B, reference sizes, default/extreme/max boards, profile states and
native-input vs synthetic redraw distinctions.

## 7. Fixture inventory and reproducible follow-up cases

Existing immutable inputs, relative to `migration/golden_traces/gameplay/`:

| File | SHA-256 | Reuse boundary |
| --- | --- | --- |
| gameplay_plain_2d_hard_drop_lock.json | a3aa630b39b2bed6684c7ae720475930b23ba8d56ab98cea6789179cb96067aa | Single hard-drop/lock reference state; not a new live receipt fixture. |
| gameplay_plain_3d_plane_clear_short.json | aaa33e2347dd293dbae51c8f0fc09040fdb8f9465a99da9bd2deca255a090848 | Native/Python plane-clear reference. |
| gameplay_plain_4d_plane_clear_short.json | 5940c24f4fb302f5f5a4081211a13d3a9187f4540cc9e45e5cc7e0036302d810 | 4D plane clear, retained canonical axes. |
| gameplay_plain_4d_spawn_blocked_game_over.json | bbb13e7eb76a9da0f26f1277e62332e1656d48fb556a54c212d3d862b3d607f7 | Terminal transition; actual final locked cells must drive release. |

These have commands/initial/frames/final and reference results/hashes, not the
proposed full receipt. Reuse owning generators and native test fixture builders;
do not edit golden schema or pretend this audit generated new conformance data.
Existing endgame traces and `tests/unit/endgame/` supply deterministic seeding,
energy/boundary/transport/export references; optional topology behavior stays
outside first live delivery.

| Case to make reproducible before implementation acceptance | Exact assertion needed |
| --- | --- |
| No-clear lock; hard drop and gravity lock; accepted/rejected Hold; repeated identical piece | Explicit lock/hold flags, one receipt per attempt, no geometry-difference lock inference. |
| Single, multiple and nonadjacent clears in 2D/3D/4D | All removed coordinates/colors include just-locked cells; survivors have exact endpoints, no occupancy-subtraction reconstruction. |
| Unsupported/rejected, terminal, reset/configure, same-seed repeated session | Old native results/hash unchanged; unique app generations and no stale or duplicate feedback. |
| Asymmetric signed 4D bases; fractional fourth coordinate across adjacent anchors and row break; escape | Finite continuous point mapping, strict cell mapper unchanged, no fallback-at-origin artifacts; boundary mode accepted separately. |
| Rapid clears, pause/focus/guide, failed snapshot, resize/basis/settings and replay switch | Bounded cancellation/suppression, native cadence untouched, no event on read/redraw. |
| Default/max supported capacity and persistent terminal field | Recorded frame-time/resources, no silent identity loss, immediate Restart, no unbounded nodes/voices/history. |

## 8. Scope matrix and next handoff

| Layer | Owner / allowed next work | Evidence needed before claiming delivery |
| --- | --- | --- |
| Native provider | Existing lock/clear/session owners capture metadata; thin Godot adapter exposes values | Reviewed receipt API, exact normal/boundary/invalid fixtures, legacy API/hash/RNG compatibility |
| Godot app feedback | Presentation owner observes all mutation/lifecycle entries once; maps intent/origin and derived level | Once-only generation/attempt tests; no new native actions or timing |
| Godot geometry/render | Existing strict geometry/material owners plus reviewed presentation-point extension | Signed/asymmetric fractional/escape fixtures, exact endpoints, A/B/accessibility captures |
| Audio/config/store | Existing audio config/export and shell settings owners | Missing events/settings added once, mute/volume persistence, exported assets and listening review |
| Endgame simulation/resources | Bounded N-D presentation model, separate seed, configured tuning | Reviewed boundary/lifecycle contract, finite deterministic initialization, measured batching/resource baseline; no premature parity claim |

AV0 exit evidence is complete: reviewed provider/consumer and presentation-point
contract, twelve reproducible clear primitive fixtures, eight positive geometry
cases plus invalid/nonfinite cases, 51 native compatibility transitions, and
50 real rendered measurements with the independently reproduced maximum-density
allocation failure retained. Six redraw samples are under-target and GPU timing
is unavailable; neither is reported as passing performance acceptance.

The [baseline report](https://github.com/mousomer/tet4d/blob/design/docs/design/av0_rendered_performance_baseline.md) establishes
batch/pool and linear-state requirements for later effects; no 512 identity cap
or silent sampling is approved. AV1 implements the reviewed routing/receipt seam;
AV3 supplies exact completion integration, and AV6/7 implement continuous point
mapping and intact-cell rendering. These remaining runtime changes are not AV0
exit blockers. Baseline S1–S6, P4/future Tron and human sound/visual approval remain
separate. Master and learning are unchanged.

Verification: manifest integrity and the directly requested fixture/probe/render
checks are recorded in the baseline report. No full canonical verifier or full
product-suite result is claimed under the owner's earlier restriction. Future
runtime implementation retains normal evidence and human acceptance duties.
