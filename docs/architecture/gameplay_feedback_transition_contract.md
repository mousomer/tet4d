# AV0 reviewed gameplay feedback contract

Status: reviewed implementation contract; AV1 provider/consumer integration implemented; automated evidence recorded in PR #254
Scope: approved P5 live 2D/3D/4D audiovisual feedback; same contract for A/B
Baseline reviewed: design `27031f74`, native runtime from `0d32cc44`
Review: Codex source/fixture review, 2026-12-07; Claude notified before work and
invited to read-only review on the agent board. No Claude approval is claimed.

This contract resolves AV0 API/data/lifecycle choices and specifies the AV1
provider/consumer integration below. It does not establish new gameplay
authority, relax strict cell geometry, accept sound or motion quality, or close
the separate baseline playability sheet. Native
inherited rules and Python reference ownership remain as documented by
`authority_map.md` and the parity protocol. Presentation owners remain in Godot.

## Review findings and resolution

| Finding | Resolution for implementation | Reproducible evidence |
| --- | --- | --- |
| Dispatch success is not command acceptance; one hard drop/tick has several outcomes | Native outcome plus explicit drop/lock/clear/hold/terminal fields, never UI dispatch bool or shape-difference detection | Native lifecycle transcript, direct/routed tick and repeated identical/reset sessions |
| Frame counter resets and misses some unsupported/terminal attempts | Independent native receipt revision and app generation/attempt identity, excluded from gameplay serialization/hash | Unsupported and post-terminal transcript rows, reset identity checks |
| Board clearing discards removed geometry and survivor provenance | Capture at current insertion/clear/compaction seams; include just-locked cells before removal | Twelve clear primitive oracle fixtures, including nonadjacent layers and source/destination overlap |
| Out-of-bounds/failed-spawn paths may have different insertion state | Use actual provider outcome/final locked board; no assumption of whole-piece lock on failure | Native terminal traces and compatibility transcript; no unrelated native fix |
| Current4D point path rejects fractional/out-of-board input | Separate continuous presentation-point API below; strict cell API unchanged | Eight explicit expected point cases, invalid cases, production strict rejection probe |
| Persistent field can exceed provisional 512 objects | No board/identity cap; batching/pooling and linear N-D boundary updates, no initial pairwise collisions | Rendered baseline and capacity/resource record; performance acceptance of future effects is separate |
| Read/resize/profile refresh could duplicate sound | Read-only idempotent receipt accessor and app consumption gate; only the immediate completed transaction routes events | Repeated-read probe; lifecycle requirements below |

## AV1 first slice — routing foundation

`LiveFeedbackRouter` is the first bounded consumer implementation. It consumes
only detached typed receipts and explicit valid-snapshot observations; no native
provider, app wiring, audio, render or timing change is included in this slice.
Its generated board-capacity metadata comes from the existing extent contract.

Acceptance: fresh session/revision baseline; explicit serial attempt tokens;
source origin/intent preservation; once-only ordered event batches; immutable
payload boundaries; stale/malformed/wrong-dimension suppression; lifecycle
suspension/cancellation; external queried level metadata with no level10 cap;
and overflow disables feedback only. Tests use the reviewed AV0 clear corpus
and native compatibility transcript as inputs, not inferred production events.

Consumer wire outcomes are `accepted`, `rejected`, `unsupported`, `reset`,
`configured`, `configuration_failed`; native legacy String results stay separate.
Empty optional drop/lock/hold/completion dictionaries mean no such outcome.
A completion payload includes every surviving source, including unaffected
cells; explicit attempted/completed flags distinguish lock from shape changes.
`begin_session(dimension, native_revision)` anchors to the configure/reset receipt;
`begin_attempt` precedes one native mutation; `consume` immediately follows the
receipt and parsed snapshot. Empty feedback tokens never gate gameplay dispatch.
Native receipt capture and app integration now use this protocol. Completion
requires the provider, compatibility and app-integration checks below.

## AV1 provider and app integration acceptance

The integration slice captures owned transition geometry directly in native lock and
compaction operations. Session metadata advances once for every attempted
mutation, including checked configuration failures; reads never advance it.
Legacy command results, snapshots, hashes and RNG behavior stay unchanged.
The app observes mutation, receipt and parsed snapshot serially, preserves
origin/intent, queries progression through the existing owner and routes once.
Pause/focus/navigation/session replacement/destruction invalidate transient
feedback. The first-run guide freezes gravity only: moves the player makes
while it is open keep their feedback, including the terminal release. No audio or rendering effect is activated by this integration.

Provider/consumer scope and evidence:

| Layer | Owner / bounded change | Required evidence |
| --- | --- | --- |
| Native core | Owned session receipt and optional clear capture; existing lock/compaction operations retain rules | Reviewed 12-case Python corpus, actual 2D/3D/4D lock/clear and partial-insertion failure, core/parity suite |
| GDExtension | Thin detached Dictionary accessor; checked failure records metadata without touching gameplay | Strict native Variant types, nested detachment, idempotent reads, direct/routed tick and reset/configure revision checks |
| Godot app | Immediate mutation/receipt/snapshot transaction, external progression and provenance; lifecycle owner | Reviewed 51-transition compatibility transcript plus true native app clear, duplicate-read, pause/focus/guide/navigation/replay/disposal tests |

Legacy 2D command result Strings retain their historical accepted status for
blocked movement/rotation. Receipt outcome reports the actual native acceptance
at the existing operation seam independently. Invalid dimension access returns
an explicit detached configuration failure with no invented session; unsupported
dimensions have no consumable live revision stream. Exhausted valid session
metadata returns an empty receipt and cannot affect gameplay dispatch.

Configuration and ordinary reset cancel/reanchor the owner using their latest
receipt as a baseline; they do not replay a prior transaction as a cue. No
initial/read/settings/view refresh synthesizes an event. Future effects attach
to the app event signal and router invalidation signal; the app retains no
feedback event history. UI-owned interaction, including a full property editor or active
laboratory, suspends ordinary feedback at the app transaction/process boundary.
Designer itself does not mute gameplay. Compact tools and Play Preview retain
the same feedback rules and audio settings as ordinary Game.
The native-core and Godot CI jobs run the corpus check after building the native
test binary, so that comparison cannot silently skip in those jobs.
Provider clear geometry must match the reviewed oracle corpus; real session
lock/clear and app transaction tests establish cross-layer evidence separately.

## Native receipt API and capture timing

Add a read-only `live_last_transition_receipt(dimension)` accessor at the thin
GDExtension boundary, backed by an owned detached value in each live session.
This interface is implemented by the AV1 provider/app integration slice. Existing apply/tick/reset/configure return types and snapshot
schema remain unchanged. No caller applies a command twice to get its receipt.

Every attempted session mutation through apply_command, direct tick, reset and
checked configure must replace the latest receipt. The mutation completes before
it is observed. Native revision advances once per attempt, including unsupported,
rejected-terminal and failed checked configure calls, and is not reset by reset.
It is metadata outside deterministic state/RNG. Configure replacement also makes
an explicit reset/configuration receipt available from the wrapper/session
holder; invalid dimensions/arguments return an explicit failure receipt without
inventing a live session. At machine-counter exhaustion, invalidate/renew only feedback metadata and
suppress ambiguous receipts; never replace the gameplay session, reject an
otherwise valid command or add a gameplay cap. Use compiler-limit code tests,
not huge JSON boundary values.

The app calls mutation → reads receipt → captures snapshot/derived progression
before another mutation, on its existing serial main-thread route. A latest-value
accessor is sufficient under this transaction rule; no unbounded native history
or drain-on-read queue is introduced. If a third-party direct caller mutates
without observing, its overwritten presentation event is not replayed later.
The ordinary app path must never do this. Missing, stale, malformed or wrong-
dimension receipts suppress feedback and report a bounded diagnostic; native
command results and gameplay cadence still stand. Do not retry the mutation.

Receipt fields (versioned separately from gameplay/replay schemas):

| Field | Meaning / invariant |
| --- | --- |
| contract_version, dimension, revision | Typed finite integer metadata; dimension matches requested native session |
| command, outcome | Canonical dispatched command and explicit accepted/rejected/unsupported/configuration outcome; preserve legacy status independently |
| pre_terminal, post_terminal, terminal_reason | Authoritative terminal transition; emitted once on false→true, not on reads or later rejected attempts |
| drop | Optional canonical source/destination/displacement for an actual hard drop; zero-distance accepted drop remains distinguishable from lock |
| lock | Explicit attempted/completed outcome and actual inserted cells; failed/partial/out-of-bounds cases are explicit |
| hold | Accepted swap/spawn result and availability change; rejected Hold never gets success feedback |
| completion | gravity_axis, sorted layer indices, exact pre-clear removed cells/colors and survivor source/destination/color records |
| reset/configure | New-session disposition and actual success; no invented gameplay movement event |

Capture removed cells **after actual lock insertion and before clearing**, and
survivor mappings **inside the existing compaction operation**. Do not recover
them from post-clear occupancy subtraction. Each transition-local cell identity
is its canonical source coordinate; it is not a permanent gameplay cell ID.
Include every surviving cell, even unchanged cells, in the receipt contract;
consumers animate only source≠destination. This makes coverage/unaffected-cell
behavior explicit and permits full conservation checks. Preserve canonical
lexicographic source order and original colors. Coordinate arrays have exact
rank; the producer uses integer coordinates for cell data. Fixture JSON loaders
must validate finite exact integers before converting JSON numeric values to
Godot ints, rather than weakening native strict typing.

Receipt vectors are bounded by the validated board/actual transition; native
RAII values own their memory, with no core pointers exposed. The Godot accessor returns a detached Dictionary with copied owned arrays; no
borrowed native views or core pointers cross the adapter. Keep one latest
receipt per session holder; release on destruction. Hash/state/RNG/queue results
must match legacy operation without feedback. Capture may not change clear,
score, collision, spawn, random draws or failure semantics.

## App event identity and lifecycle

The app wraps a validated receipt with its own session generation, attempt
ordinal, origin (direct/repeat/gravity/lifecycle), semantic intent and canonical
command. Event key is generation/attempt/event ordinal. The native revision is
checked for freshness; frame_index is only an observation. Generate IDs outside
gameplay identity. Rotate/move require authoritative acceptance; gravity and
repeating soft drop have no movement sound. Genuine gravity lock/clear/terminal
still routes its outcomes. Order a transaction's presentation events as
move/drop/lock/completion/level/terminal, with audio priority selected by AV2 to
avoid hard-drop+lock duplication. Unsupported/no-dispatch events stay silent.

Derive level_changed after native snapshot and current configured progression,
comparing the previous valid transaction level. Initial reads, toggles, layout,
settings refresh and disabled progression do not invent level events. Keep
uncapped earned levels, default 20 clears and the separate configured speed curve.

| Boundary | Required behavior |
| --- | --- |
| Reset, Restart/Play Again, new configuration, mode/session replacement | Invalidate old generation and cancel all voices/overlays before observing the new session; preserve frozen preferences and existing random/fixed seed policy |
| Failed configuration or snapshot parse | Cancel stale feedback, retain existing app/native failure behavior; no fallback snapshot synthesized event |
| Guide open | Gravity is frozen; the player's own moves keep pops, sounds and the terminal release, so a game ended inside the guide still releases |
| Pause, focus loss, menu navigation | Suspend motion and stop transient voices through the owning app policy; resume without replaying missed sound or a backlog of old transitions |
| Terminal game_over | Gameplay is frozen, but valid terminal presentation may continue via its own presentation process; score/Restart immediately reachable. Focus/pause/Reduced Motion still apply |
| New transition while pop/fall active | Finish/shorten old overlay, remove duplicate suppression, then apply new one; no queue accumulation and no input/gravity blocking |
| Resize or supported basis/view change | Reproject with the current reviewed mapping or cancel cleanly; never replay events or refit from released-cell bounds |
| Replay/Explorer/editor input capture, app/session destruction | Cancel ordinary-live feedback and release resources; initial delivery has no playback/Explorer audio |
| Mute/volume/Reduced Motion/High Contrast changes | Apply immediately through settings/accessibility owners; no session restart or canonical identity change; static equivalent for reduced motion |

Clear overlays use exact receipt cells and endpoints, with the approved
transverse-coordinate wave order. They do not reconstruct clearing or move
native cells. Suppress only the final-state survivor copies owned by the active
overlay and restore them on completion/cancellation. Actual active piece, ghost,
score and gameplay remain current throughout.

## Continuous presentation-point mapping

Keep SliceBasis4D/TraceCoordinateMapper strict cell methods unchanged. A new
presentation-only finite point method accepts rank 4 real coordinates, including
fractional and escaped coordinates, and a valid signed permutation basis.
For signed axis±a and canonical point p, use p_a for positive orientation and
(extent_a−1)−p_a for negative orientation. The first three slots are continuous
visible coordinates; the fourth is continuous displayed layer scalar s.

Use the existing centered local geometry and local render orientation L for the
visible point. The single-position API adds an anchor from ordered slice anchors A_i:
for interior s, interpolate A_floor(s)→A_floor(s)+1. Across a row break the
anchor follows that segment; this is presentation travel, not a new physical
adjacency rule. Below/above the range, extrapolate the first/last segment.
For one slice, use an explicit configured presentation step consistent with the
slice stride and current layout orientation. No implicit zero-vector fallback.
Malformed rank/basis/nonfinite values return an explicit error and cancel the
effect; (0,0,0) remains a legitimate mapped point, never an error sentinel.

The owner-amended AV6 release uses weighted copies at neighbouring existing
slice anchors instead of travelling through their gaps; `simple`, `fade` and
`resize` choose how those weights appear. The single-position interpolation API
remains available to other callers. AV7 boundary selection does not invent new
slices or screen-edge physical walls; missing slices clip an escaping object.
See `av6_endgame_release.md` and `av7_av8_boundary_lifecycle.md` for current
selection, retirement and lifecycle semantics.

Coordinates/velocities stay N-dimensional. Physical board-confined bounce uses
canonical bounds adjusted for cell half-extent on every physical axis, including
W. Screen-wide escape removes physical board confinement; viewport clipping is
a rendering concern and may not become a fictitious 4D physical boundary.
The review chooses clean cancellation on unsupported basis/projection changes
for first delivery; supported resize keeps identity and remaps anchors. P4
experimental projection support is not required by this contract.

`tests/fixtures/av0/geometry.json` supplies explicit expected signed-visible
coordinates/layer/anchors, including row break, both escape directions and a
single-slice case. The executable probe is a test-only contract prototype, not
production mapping or a new Python gameplay oracle. AV6/7 must test its eventual
production implementation against these expectations and current strict-cell
invariants, then obtain visual acceptance of the trajectories.

## Reproducible fixture/evidence obligations

- `clear_receipts.json`: 12 post-lock board-clear primitive cases generated by
  the owning Python BoardND.clear_planes, with unique temporary oracle tokens
  used to follow survivors. Colors/coordinates are retained in expected data.
  These are not assertions of legal piece placement. Session/native receipt
  implementation must add true lock-and-clear integration coverage in AV1/3.
- `native_lifecycle_expected.json` and `lifecycle.json`: 51 observed native
  compatibility transitions plus read/reset/configure/direct-tick assertions.
  Expectations pin current behavior; they do not establish native authority.
- `geometry.json`: 8 positive expected cases, 5 invalid data cases and explicit
  code-level NaN/Inf checks, without serializing absurd numbers into JSON.
- Baseline recipe/config, generated-board digest and actual rendered records:
  distinguish static draw cost, synthetic redraw pressure and genuine native
  command latency. Synthetic dense boards are render loads, not reachable runs.

AV0 completion means reviewed contract, reproducible inputs/checks and a measured
rendered effects-off baseline. It does not mean missing receipt/mapping APIs
already exist or effects meet their future performance/visual acceptance.
Native implementation keeps legacy API/state/hash/RNG parity requirements;
Godot consumers keep once-only/cancellation/accessibility integration checks.

## AV2 sound implementation contract

AV2 consumes the AV1 ordinary-live app signal and router invalidation only.
It never queries/mutates native state, infers clears or uses gameplay RNG.
`config/audio/sfx.json` owns cue spectra, envelope, sample rate, event mapping,
priority, minimum intervals and the voice budget; existing config-bundle export
includes it. Cached mono PCM16 Godot streams are synthesized once at load.
No external sample download, streamed generator or per-frame synthesis is used.

Each complete transaction consumes its identity even when muted, rate-limited
or preempted. Choose one primary cue; terminal wins, then clear, drop, lock,
Hold, rotation/movement/rejection. A level-up can accompany a non-terminal
primary, so a clear that raises the level can be heard without duplicate lock
or drop impacts. Repeated soft drop and automatic movement/rejection stay silent;
genuine gravity lock/clear/terminal outcomes still sound. Rejection has its own
quiet rate limit. At capacity, only a higher-priority cue replaces a lower one;
there is no queue or later catch-up. AV3/AV6 synchronized wave/impulse hooks remain
future work; this slice plays one aggregated completion/terminal cue.

Master/effects gain and mute use the existing Godot shell SettingsStore and an
Audio category in its registry. Defaults belong to that shell registry, while
legacy Python menu defaults retain their existing owner. Audio preferences are
global controls, excluded from appearance imports/restoration; mute/zero gain
stops active voices immediately, unmute replays nothing. Settings changes use a
dedicated signal and do not rebuild layout or restart sessions. Cancellation,
pause/focus/UI/navigation/Explorer/replay/destruction stop voices.
Audio data errors disable sound with a diagnostic and cannot gate gameplay.

Acceptance: configuration/bundle availability; cached valid PCM; bounded priority
and rate policy; once-only identity including suppressed transactions; persisted
controls and old-file defaults; immediate volume/mute/cancellation; actual live
integration with unchanged native hash/receipt cadence. Listening quality and
physical silent-device policy remain owner/platform acceptance, never inferred
from headless tests. No visual effect or baseline-defect closure is claimed.

## Owner-directed texture amendment — 2026-12-07

The owner requests crunching for layer removal and glass shattering for endgame.
The clear and game-over cue mappings stay unchanged; their former tonal timbres
are superseded by cached noise bursts and inharmonic fragment resonances.
All burst times, band limits, decay/attack/release, resonance frequencies/gains,
duration, amplitude and private presentation seed live in `config/audio/sfx.json`.
The synthesizer uses a cue-local RNG only while building its cache; it never
seeds/consumes global or gameplay RNG. Peak-normalized PCM remains bounded and
has zero endpoints. Other cues and AV1 identity/lifecycle/voice policy stay intact.
Repeated configuration must produce identical bytes, a seed edit must change
texture, and invalid textures must disable audio safely. Recognizability and
listening quality remain owner acceptance through an updated crunch/glass audition.

## Owner-directed bubble-wrap amendment — 2026-12-07

The owner supersedes the layer crunch with Claude’s selected bubble-wrap recipe.
The current `layers_completed` event plays this cue once through the existing
`clear` mapping; no AV4 wavefront is needed to hear layer completion. The identical
`cell_pop` recipe is reserved for later AV4 use. Endgame glass stays unchanged.
Optional resonance `glide_to_hz`/`glide_ms` uses exponential frequency interpolation
and sample-accumulated phase. Optional paired `low_cut_to_hz`/`high_cut_to_hz`
sweeps noise-band cutoffs exponentially over the burst duration. Positive finite
glide times and frequencies below Nyquist, and ordered nonnegative cutoff endpoints,
are required. Missing optional fields preserve existing PCM byte for byte. All
parameters remain config-owned. Tests cover legacy bytes, sweep/glide audibility,
invalid fields, bounded repeatable PCM and the real clear-event mapping.
Per-wavefront pitch ladders/detune remain AV4 scope.

## AV3 — completion geometry consumer

AV1 already captures exact removed cells and all survivor source/destination/color
records inside native lock/compaction. AV3 adds a detached presentation model over
those routed outcomes, not another native clearing implementation. It retains
one latest completion with its owner/generation/attempt identity and board shape;
new transactions or router invalidation discard it. No effect queue or timer is
introduced. Repeated reads return detached values and never consume receipts.

The model retains canonical coordinates and layers unchanged, validates bounds
and cleared-cell layer membership, and projects intact cells using the existing
SliceBasis4D mapping. 2D adapts to a degenerate Z axis; 3D keeps XYZ; signed 4D
projection uses canonical extents and the caller’s current basis, preserving
slice membership and every cell’s original color. Survivor source and destination
are projected separately; no movement or clear identity is inferred by subtraction.
The app captures this model before emitting its existing feedback batch and
exposes a read-only geometry snapshot for AV4/AV5. No visible animation, new
native mutation, gameplay calculation, configuration tuning, or hash change.

Acceptance: all twelve reviewed clear fixtures, no/single/multiple/nonadjacent
layers, source/destination overlap, just-locked color conservation, asymmetric
extents and signed/permuted 4D bases; detached repeated reads, duplicate/stale
event suppression, bounds failures, lifecycle clearing and actual native/app
clear integration. AV4 popping and AV5 falling remain separate.

## AV4 — sequential intact-cell popping

AV4 consumes AV3’s detached canonical completion. Pooled MultiMesh batches reuse the existing intact-cell mesh parts/materials.
Per-frame updates change only instance transforms/colors. A single bounded overlay holds
removed cells and moving survivors at their pre-clear source coordinates. Final
moving-survivor duplicates are hidden until the effect ends, then settle
immediately; animated falling is deferred to AV5. Active piece, ghost, input,
gravity, score and authoritative native state remain current and unblocked.

Rank is the sum of canonical coordinates transverse to gravity, normalized by
the board’s transverse extents. Tied ranks pop together in stable canonical
coordinate order; completed layers share the same phase. Current projection
and local cell basis are reapplied without resetting time on view/camera/layout
refresh. Each removed cell keeps its materials, bevels, color and geometry,
briefly expands/brightens, then disappears intact. No particle substitutes.

`config/ui/gameplay_feedback.json` owns wave/pop durations, peak scale, brightness
and reduced-motion static-cue duration. Defaults are a 300 ms wave and 90 ms pop.
Reduced Motion uses an unanimated, unbrightened static cue and immediate survivor
settlement. Switching it on mid-effect finishes the effect. Pause, focus loss,
UI/navigation/session disposal cancel overlay and wave audio. The
first-run guide does not: it freezes gravity, not the player's own moves.
A new clear replaces the old effect; another lock/terminal outcome finishes it.
Ordinary active-piece movement does not restart or discard the completion wave.

Normal completion audio suppresses the aggregate clear impact and emits one
bubble-wrap voice per due wavefront. `config/audio/sfx.json` owns the cue, rising
pentatonic pitch ladder, small private-seed detune and wave rate policy. Skipped
frames burn missed waves and emit at most one current wave; there is no catch-up
queue or per-cell voice allocation. Existing voice priorities/budget, mute/gain
and lifecycle ownership remain binding. Reduced Motion keeps one aggregate cue.

Acceptance includes exact cells/color/geometry, staged travelling frames, finite
end/cleanup, multi-layer ties, signed 4D/camera stability, no duplicate survivors,
rapid replacement, mute/reduced-motion/cancellation and real app/native hash
invariance. Rendered before/mid/end evidence and measured frame samples are
reported separately from deterministic tests; broad device acceptance stays open.

Rendered AV4 evidence and measured fixture limits: `docs/design/av4_rendered_popping_evidence.md`.

## AV5 — survivor falling and complete-board cleanup

After the last pop finishes, each moving survivor follows its exact native source
to destination. The same canonical transverse phase schedules its start after
`wave_duration_ms + pop_duration_ms + fall_wave_ms * phase`; cells in the same
transverse column move together. Config defaults250ms wave and140ms movement
produce780ms total, using a configurable positive fall exponent. Unaffected
cells remain stationary. Final duplicates stay hidden until settlement; active
piece, ghost, input, gravity and native score/state remain current. Reduced
Motion settles immediately. New locked-board transitions finish/replace old
effects without a queue; lifecycle suspension cancels motion/audio.

Render paths interpolate strict mapped source/destination endpoints within the
same displayed slice, then apply existing local orientation/anchors. Ordinary
live4D bases preserve gravityY in a visible slot, so this is the exact affine
image of the canonical trajectory. Unsupported cross-slice/P4 paths cancel
cleanly; strict cell validation is unchanged. The fully general escaped-point
API from the AV0 contract remains AV6/AV7 work.

A complete-board cleanup means a native lock cleared at least one layer and the
resulting locked board is empty. The inherited Python rule adds the configured
`config/gameplay/tuning.json#/clear_scoring/board_clear_bonus` (currently1500).
Native2D already implemented this with a literal; native3D/4D omitted it. This
change ports only that bonus consistently, not unrelated ND multi-clear/assist
scoring. Generated native defaults identify canonical config and are checked by
the full verifier/build; editing tuning requires regeneration/native rebuild.
The ordinary HUD score remains the authoritative total.

Native receipts add optional `board_cleared` and `cleanup_bonus` completion
metadata; points are included through normal score/state hashing, while metadata
is observational. Existing default2D scoring/hash remains unchanged; ND cleanup
scores change intentionally to match the inherited rule. Native signed-integer
score safety saturates additions; receipt bonus reports points actually awarded.
No initial empty board, non-clear lock, reset or repeated read earns a bonus.
Godot never derives the result from visible occupancy.

The router emits one `board_cleared` event from this native flag. Audio caches a
distinct configurable sparkle/fanfare. During animated cleanup it follows the
last pop; a reduced-motion/nonanimated cleanup sounds immediately. Muting,
terminal priority, cancellation and repeated identities cannot replay a reward.
The score is never delayed by presentation.

Acceptance: exact survivor paths, continuous midpoint and endpoint positions,
multiple/nonadjacent layers and signed bases, stationary unaffected cells, no
duplicate destinations, reusable batches, interruption/rapid replacement,
cleanup/non-cleanup/zero-bonus cases in2D/3D/4D, native/reference bonus conformance,
score-boundary safety, once-only reward sound, fresh native build and rendered
evidence. Learning/master/main/Claude worktrees remain unchanged.
