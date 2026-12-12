# AV0 rendered effects-off baseline

Status: measured, with explicit slow cases and resource failure; not effects performance acceptance
Date: 2026-12-07
Runtime: design `27031f74` / unchanged production runtime from `0d32cc44`
Audit tools: PR #253, source hashes and fixture checksums in [provenance](evidence/av0/provenance.json)
Contract: [reviewed AV0 contract](https://github.com/mousomer/tet4d/blob/design/docs/architecture/gameplay_feedback_transition_contract.md)

## Method and coverage

Real window, Godot `4.7.2.stable.official.ed1daf0bf`, macOS 27.2.1,
Apple M1 Pro/Metal 4, Forward+, 32 GiB RAM and 2× backing scale. The game product
scene, actual A/B HUD, renderer, materials and native extension run in a copied
project with a separate user-data namespace. The original owner game was left
running and no main/learning file or preference was changed. Shared desktop/GPU
contention was not controlled; these measurements are a local baseline, not a
hardware-independent frame budget or a new layout preference comparison.

The configured matrix requests 54 combinations. Fifty produced samples; the
maximum-density 4D board failed allocation before its four A/B/static/refresh
combinations could be sampled. Both reference sizes 1440×900/1280×720 and A/B
are represented in paired combinations (not a full Cartesian cross-product).
Raw records include requested and observed physical/logical size, backing scale,
board render pixels, factory-default or saved/reloaded preference branch,
shape/occupancy, workload and actual sample count. “Fresh” means the factory-
default preference branch, not first-launch/onboarding acceptance on a new OS user.

Three workloads remain distinct:

- **Static:** actual Metal drawing of an already built production scene.
- **Refresh:** force the production snapshot-render path every frame, measuring
  worst-case rebuild pressure. Dense boards are explicit synthetic render loads,
  not claims of legally reached native games. This is not ordinary gameplay FPS.
- **Native input:** real checked native session with scripted alternating app
  commands, including snapshot/render refresh. It is not physical keyboard/OS
  latency or sustained gravity/lock gameplay acceptance.

Configuration supplies warm-up 6 frames, target at least 60 samples and 1 second,
with a 20-second sample deadline. Raw intervals, Godot process/render CPU counters,
static/video memory, node/resource counts and before/after process RSS are
retained. Percentiles use nearest-rank observations. Six redraw cases hit the
deadline short of 60 samples; their actual counts/long frames are retained and
must not be treated as passing latency thresholds.

The Metal viewport GPU-time API returned zero throughout. Summaries mark those
counters **unavailable**, not 0 ms GPU cost. No GPU execution-time claim is made.
Actual Metal rendering is established by windowed engine/device logs and captured
production scenes. CPU counters and frame intervals do not substitute for GPU time.

## Results

Default dense fixtures contain 150/270/600 locked cells in 2D/3D/4D.
Ranges below span the two recorded A/B cases with their recorded sizes; they
are not controlled layout-to-layout comparisons.

| Dimension | Static frame p95, ms | Forced refresh frame p95, ms | Scripted native-input frame p95, ms |
| --- | --- | --- | --- |
| 2D | 11.62–14.92 | 141.20–146.69 | 20.64–21.88 |
| 3D | 20.48–20.61 | 320.15–322.79 | 24.66–24.81 |
| 4D | 34.42–35.14 | 772.01–782.82 (28 samples/case) | 39.93–40.22 |

Additional bounded redraw findings:

- Maximum 3D dense redraw: 8/9 samples, p95 approximately 2.93/2.79seconds.
- Extreme-aspect 4D dense redraw: 9 samples/case, p95 approximately 2.54/3.20seconds.
- Observed peak process RSS in successful samples: approximately 2,881MiB;
  maximum node count 36,811. RSS includes prior workloads in that process and
  renderer/driver caches. It is not per-board retained memory or a leak proof.
- Capacity source remains `contracts/board_extent_contract_v1.json`: maximum
  board capacities 480/2,400/27,648; provisional 512 is not a valid universal cap.

### Independently reproduced maximum-density failure

The synthetic `[12,24,8,12]` board contains 20,736 selected cells. The first
matrix reached `ERROR: Element limit reached.` during scene creation and then
flooded repeated allocation diagnostics. That process was stopped, original
logs retained locally, and a fresh isolated process reproduced the same first
error in 12.75seconds, at approximately 1,988MiB RSS. A bounded first-error log
is [committed here](evidence/av0/maximum_dense_failure.log).

This is an observed engine rendering allocation limit, not a measured supported
maximum-density frame rate or evidence of RAM exhaustion. The error stops the
case before valid timing samples. All four dependent combinations are recorded
as blocked by this shared fixture failure, never silently skipped or passed.
Sparse maximum-extents and extreme-aspect fixtures were measured afterward in
a separate process. No game board limit, sampling, shape/color substitution or
native semantic fix is introduced by this audit.

## Resource strategy established by AV0

The current per-cell node/material rebuild path must not be used as the update
loop for persistent flying cells or pop/fall overlays. AV1 may add bounded event
routing; AV3/AV6 renderer work must batch/pool reusable cell geometry/materials,
update transforms independently from snapshot reconstruction, and keep compact
N-D logical state with linear boundary work. Preserve every source-cell identity
and approved intact-cell appearance. No hidden 512 cap, cell dropping or sphere
fallback is approved. Pairwise collisions remain outside the first delivery.

AV6/8 must profile the resulting implementation with the same fixture/process
protocol, prove stable cleanup/restart resources and show that maximum-capacity
handling is bounded. A lower-detail/sampling fallback still requires owner review.
AV9 separately accepts sound/motion quality, effects-on/off timing and all
lifecycle/accessibility behaviors. This recorded baseline failure does not
prevent completing the AV0 audit; it is an explicit requirement for later
implementation, not a successful runtime/performance acceptance.

## Reproduction

Use the repository Python environment and exact engine. Build the matching native
debug extension through its owning build script first if it is absent; the
baseline driver does not build or guess a binary. Choose a new output directory.

```bash
PYTHONPATH=src "$PYTHON_BIN" -m tools.benchmarks.run_av0_baseline \
  --godot "$GODOT_BIN" \
  --native-extension "$NATIVE_DEBUG_FRAMEWORK" \
  --output "$NEW_AV0_OUTPUT" --timeout 1800
PYTHONPATH=src "$PYTHON_BIN" -m tools.benchmarks.summarize_av0_baseline \
  "$NEW_AV0_OUTPUT/measurements/records.json" "$NEW_AV0_OUTPUT/summary.json"
```

`tests/fixtures/av0/measurement_groups.json` pins the three process groups:
primary default/max/extreme workloads through default 4D; fresh maximum-density
failure attempt; remaining 4D workloads plus native inputs. The driver stops at
the first renderer error to avoid flooding logs, records nonzero outcomes, and
continues independent groups. A fresh output/name namespace prevents altering
real preferences. Receipt/geometry probes run separately before rendered work.
No sampling duration, board density, audio/animation tuning or board cap is
hardcoded into runtime code.

## Evidence and verification boundary

- [Summary](evidence/av0/rendered_summary.json): 50 records, actual counts,
  distributions, memory/resources and the explicit failure.
- [Compressed normalized raw samples](evidence/av0/rendered_samples.json.gz):
  all samples retained; only absolute user-data path replaced by namespace.
- [Evidence manifest](evidence/av0/manifest.json) and
  [provenance](evidence/av0/provenance.json): fixture/extension/tool/data digests,
  device, process-group/source conditions and limits.
- [Concept A capture](evidence/av0/4d_default_dense_a.png) and
  [Concept B capture](evidence/av0/4d_default_dense_b.png): actual rendered fixtures,
  not aesthetic approval or a gameplay legality claim.

Direct checks: seven Python fixture/summary tests; focused tooling lint; Godot
contract probe (eight positive geometry cases, invalid data/nonfinite checks,
51 native compatibility transitions plus reset/configure/read/tick assertions);
manifest integrity. No full canonical verifier or full product suite is claimed,
following the owner's earlier broad-verification restriction. The user explicitly
requested these direct fixtures and rendered measurements. No tests were waived
to call a slow or failed benchmark case a pass. Windows/Linux/device acceptance,
GPU timing and future effects performance remain outside this local result.
