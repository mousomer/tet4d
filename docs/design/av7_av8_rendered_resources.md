# AV7/AV8 rendered resource evidence

Implementation contract: `docs/architecture/av7_av8_boundary_lifecycle.md`.
This is measured synthetic render load and automated lifecycle evidence, not
owner visual approval or broad device/platform acceptance.

## Method and provenance

Godot 4.7.2, Metal Forward+, Apple M1 Pro. The production game scene and newly
built pinned native extension render the unchanged AV0 corpus generated from
`contracts/board_extent_contract_v1.json`: default dense, maximum-extents dense,
extreme-aspect dense and maximum-extents sparse boards in 2D/3D/4D. Each fixture
runs in an independent process with an isolated HOME. Every fixture runs mixed,
confined and escape in Concept A at 1440x900 and Concept B at 1280x720. The app
loop is stopped and the release is advanced explicitly with the fixture's fixed
step; these are synthetic rendering costs, not gameplay/input or GPU latency.
The ordinary board is rendered in the off phase. No source identities are
sampled or replaced, and no new board limit is imposed.

Protocol: `godot/Tet4D.Godot/tests/fixtures/av78/resource_protocol.json`.
The final complete-corpus run uses the current 60-second per-phase measurement
ceiling and 900-second process safety deadline. Every runtime/source fingerprint
recorded for that run matches the branch files. Captures were made before the
implementation commit: provenance explicitly records the base revision, dirty
inputs and source/extension hashes rather than attributing frames to the base.

An earlier 20-second/180-second run timed out on maximum-dense 4D after two
undersampled rows. That failure and its isolated longer-budget retry remain in
raw evidence, but neither supplies the final accepted summary. Earlier captures
also preceded a settings-row reorder and the final hidden-board guards; the
measured registry is archived for audit. The final corpus repeats all fixtures
with the final settings order, camera guards and protocol. Accepted statistics
below come only from that complete final run.

Accepted evidence contains 72 mode/layout rows and 216 repeated begin/cancel
cycles. Each accepted off/on row meets both sampling requirements. All cycles
returned to their before-cycle live-node count with zero field cells/batches
retained. All native gameplay hashes remained unchanged. This is bounded
observed cleanup evidence, not a proof of every possible leak or interaction.

## Observed frame intervals

Nearest-rank p95 ranges across the three modes and two layouts, milliseconds:

| AV0 fixture | Source cells | Release p95 ms |
| --- | ---: | ---: |
| Default dense 2D | 150 | 9.00–9.39 |
| Default dense 3D | 270 | 8.68–9.33 |
| Default dense 4D | 600 | 20.78–22.61 |
| Maximum-extents dense 2D | 360 | 9.26–9.43 |
| Maximum-extents dense 3D | 1,800 | 31.79–33.94 |
| Maximum-extents dense 4D | 20,736 | 751.62–777.33 |
| Extreme-aspect dense 4D | 1,728 | 57.87–60.22 |
| Maximum-extents sparse 4D | 286 | 11.18–12.07 |

The first bounded implementation pass measured default dense 4D at about
37–44 ms p95, before native bulk packing and lightweight ordinary-cell proxies.
The final observed range is 20–23 ms; desktop/CPU/GPU contention is uncontrolled,
so this is not a universal speedup or frame-rate guarantee.

**Maximum-density 4D is still slow.** Its allocation failure from AV0 was not
reproduced: all six final workloads ran, including confined mode retaining all
20,736 cells. Observed RSS reached approximately 1,041 MiB, versus the historical
AV0 allocation failure near 1,988 MiB. Those are different revisions/workloads;
RSS includes allocator/driver caches and is not per-board retained memory or
GPU memory. Rendered maximum density is 75% occupancy by the unchanged AV0
fixture, not a full 27,648-cell rendered acceptance claim. Native regression
checks independently construct every cell at all three contract maxima, retire
known IDs, advance finite positions and cancel without hidden caps.

Stable resource counts and finite motion do not establish acceptable frame
quality at maximum density. Further maximum-board rendering/throughput tuning
and an agreed frame budget remain open for AV9; no sampling/LOD fallback is
silently enabled to hide that cost.

## Artifacts and reproduction

- [Raw samples, protocols and provenance](evidence/av78/rendered_samples.json.gz)
- [Accepted per-workload summary](evidence/av78/rendered_summary.json)
- [Artifact hashes](evidence/av78/manifest.json)
- [2D confined](evidence/av78/2d_default_dense_0_confined.png)
- [3D escape / Concept B](evidence/av78/3d_default_dense_1_escape.png)
- [4D mixed](evidence/av78/4d_default_dense_0_mixed.png)
- [Maximum-dense 4D confined](evidence/av78/4d_maximum_dense_0_confined.png)

The owner-restored centred game-over banner obscures much of the field in these
full-interface captures. It is unchanged by AV7/AV8; appearance/readability needs
owner review. Actual windowed buffer readback checks independently verify mesh
transforms, per-instance alpha and resize geometry against the existing Godot
transform path, alongside AV4 popping and AV5 falling/cleanup regressions.

```bash
# Use the governed interpreter; build this checkout's native extension first.
SCONS_JOBS=2 ./scripts/build_godot_tet4d_core.sh
PYTHONPATH=src "$PYTHON_BIN" -m tools.benchmarks.run_av78_resources \
  --godot /Applications/Godot.app/Contents/MacOS/Godot \
  --output /absolute/new/evidence-directory
```

Use a new output directory. `--boards 4d_maximum_dense` repeats only that fixture.
The command records raw process results. Validate and regenerate accepted rows
with the checked-in acceptance summarizer:

```bash
PYTHONPATH=src "$PYTHON_BIN" -m tools.benchmarks.summarize_av78_resources \
  /absolute/new/evidence-directory --output /absolute/new/summary.json
```

The summarizer rejects failed processes, missing mode/layout coverage,
undersampling, nonfinite intervals, changed hashes and incomplete cleanup. A process exit alone does
not establish performance acceptance. No owner sound/motion approval is claimed.
