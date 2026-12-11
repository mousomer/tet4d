# AV9 integrated acceptance — first slice

Owner: `docs/plans/gameplay_audiovisual_feedback.md#av9--integration-and-acceptance`
and `docs/architecture/gameplay_feedback_transition_contract.md`.
Base: merged design `e893b1f5` (AV1–AV8 and completed Claude fixes).
Branch: `codex/av9-recovery`; checkout `/Users/omer/.codex/worktrees/av9-recovery/tet4d`.

Recovery notice: the old temporary repository and raw results were lost after
reboot. This source is reconstructed from the session record; fresh acceptance
is recorded in `av9_recovery.md`. Old timings are historical, not current proof.

## First-slice acceptance

Add a reproducible fixture-owned integration runner, not new gameplay, physics,
rendering or audio policy. Use the existing AV0 native lifecycle trace and real
product bootstrap. Compare identical native hashes command by command with the
feedback provider attached and disposed. Disposal is a test-only provider-off
path, not a new product setting or a Reduced Motion substitute. Enabled runs
exercise actual event routing, release rendering and bounded audio resources.

The fixture defines 48 contexts: 24 baseline combinations of dimensions 2/3/4,
layouts A/B, 1440x900/1280x720 and fresh/saved Settings; 12 accessibility cases
(High Contrast/Reduced Motion, saved, standard window); 12 boundary cases
(confined/escape, fresh, compact window). This is a declared slice, not the full
Cartesian product. Each context runs effects off/on with isolated runner data.
Saved Settings are serialized before actual bootstrap and verified after load;
fresh Settings start without that file. Native setup/seed are explicitly pinned.

Check event identities for duplicate delivery, one terminal event, no replay on
snapshot refresh or post-terminal commands, release start/full source count or
Reduced Motion static board, native hash equivalence and synchronous reset
cleanup. Record actual window size, profile values, observed node/audio pool
counts, finite frame intervals, source/binary/protocol fingerprints and errors.
The runner's Dummy audio driver tests routing/resources without audible output;
it does not prove listening quality or real audio-device latency. Manual fixed
presentation stepping measures synthetic fixture rendering, not real input
latency or a frame-rate promise. Checkpoint node maxima are observed counts,
not an assertion that every transient allocation was sampled.

Require complete fixture coverage and finite adequately sampled output. A
nonzero process, missing row, changed hash, duplicate event, missing terminal,
leaked field/batches/voices or changed cleanup node count fails the slice.
No sampling/LOD, new source-cell cap, hidden constant tuning or authority change.
Native code/binary are reused only after matching the verified preview sources.

## Playable acceptance checklist

1. A/B at both window sizes: readable HUD, responsive sliders, opacity control.
2. Fresh profile then saved profile: persist preferences and native setup.
3. Clear one layer, then several: bubble-wrap cue, pop order and survivor landing.
4. Clear the complete board: special sound/bonus/visual exactly once.
5. Guide open: gravity frozen, manual clears and terminal effects still run.
6. Mixed/confined/escape in 2D/3D/4D: intact cells, movement, readable score/restart.
7. Pause/focus/menus/restart repeatedly: no stale sounds, cells or overlays.
8. High Contrast/Reduced Motion/mute: readable static cues and no queued playback.
9. Camera/basis/replay/live transitions; ordinary then maximum-load performance.

Human answers and platform acceptance remain open. The protocol's `uncovered`
list stays in every result; passing this slice never marks AV9 complete. The
historical maximum-density 4D measurement (~752–777ms p95) remains a demonstrated
AV9 performance issue, not an accepted budget. Further profiling/optimization
must retain all source identities and existing motion/gameplay semantics.

## Reproduction and evidence boundary

```sh
eval "$(./gov env)"
PYTHONPATH=src "$PYTHON_BIN" -m tools.benchmarks.run_av9_acceptance \
  --godot /Applications/Godot.app/Contents/MacOS/Godot \
  --output /absolute/new/av9-headless
```

Add `--rendered` for real window/frame-post-draw sampling. `--cases` accepts
explicit comma-separated case IDs; subset evidence always has `full_slice:false`.
Every run requires a new output directory and includes provenance, raw per-case
results/logs, an integrity manifest and a validated summary. The profile uses a
Dummy audio driver; listening remains a separate human step. Headless results
prove integration assertions, not rendered performance. Fresh Settings cases
keep Guide open; saved cases verify serialized values during actual bootstrap.
Auxiliary application data remains inside the runner-owned HOME for each case.

The 12-frame teardown allowance is fixture-owned so the audio mixer can release
queued playback objects before the next phase/process exit. Engine errors and
teardown leak warnings fail the runner; they are never suppressed. Rejected
post-terminal commands may emit new rejection feedback, but must not replay old
terminal/clear effects. Trace/hash coverage, deterministic field initialization,
finite physical coordinates, confined bounds, identity retention and synchronous
reset cleanup are checked separately from timing and visual approval.

The runner pins windowed mode/resolution and redirects HOME, XDG and Windows
profile variables per case. The Godot harness refuses any fixture write unless
`user://` resolves beneath the explicit case-owned root. Freshness is checked
before bootstrap: normal window notifications may legitimately autosave later.
Mute/rate limiting, pause/focus/navigation and settings changes in every matrix
context remain separate acceptance work beyond this terminal/reset slice.

## Maximum-density 4D continuation

Acceptance for this continuation: profile the approved AV0 maximum-density
fixture, remove measured repeated presentation work, preserve every source cell
and its existing physical/motion state, and rerun the declared integration and
resource checks on the outgoing build. Gameplay cadence, fixed physics step,
velocities, boundary response, pop/fall durations and slice-transition policy are
unchanged. No sampling, LOD, source cap or identity replacement is permitted.

The first same-device profile retained all 20,736 confined cells. Repeated
GDScript projection/grouping and per-part Dictionary decoding dominated the
frame; native integration was a small fraction. Godot now prepares the projection
descriptor once per draw; a native adapter evaluates that descriptor and packs
all mesh parts from typed positions/weights. The deterministic simulator is
unchanged. Diagnostic snapshots remain available, but frames query activity and
advance in place instead of exporting every physical cell to Dictionaries.
The retained Godot projection and single-part native packing API are the
conformance oracles, including signed bases, singleton slices, all transition
styles, viewport retirement, source order and identical packed buffer bytes.

`tests/fixtures/av9/density_profile.json` and `tools/profile_av9_density.gd`
provide a short opt-in cost diagnostic. `tools.benchmarks.run_av78_resources`
provides the longer AV0-corpus rendered comparison, with 60 samples and at least
one second per phase, two declared layout/window pairs, three boundary modes,
three cleanup cycles, native hashes and source-identity assertions. Its isolated
profile guard refuses writes outside its evidence root. Sampling and provenance
are recorded; synthetic fixtures do not establish reachable-play or input latency.
The two layout/window pairs are A/1440x900 and B/1280x720; the integration runner
separately covers both layouts at both sizes. Invalid/undersampled, identity-loss,
engine-error and unstable-cleanup evidence must fail instead of being accepted.

A/B, accessibility, settings, endgame and effects-off/on integration uses the
complete 48-context slice above. Focused Godot regressions additionally own
mute/rate limiting, rapid clears, exact survivor endpoints, complete cleanup,
pause/focus/navigation, Guide, camera/basis and trace/live transitions. Passing
those regressions is bounded automated evidence, not proof of every such action
in every Cartesian-product context. Human sound/appearance approval and other
platform/device acceptance stay separate; AV9 completion cannot be inferred
from timing improvements or a green automation result alone.
