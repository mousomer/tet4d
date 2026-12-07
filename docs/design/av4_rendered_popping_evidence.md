# AV4 rendered popping evidence

Date: 2026-12-07. Scope: bounded 2D/3D/4D clear fixtures, not full-capacity or
cross-platform effects acceptance. Source fingerprints: [provenance](evidence/av4/provenance.json).

## Reproduction

Run Godot 4.7.2 on an imported isolated project with separate user data and the
unchanged verified native binary:

```sh
"$GODOT_BIN" --path "$PROJECT_COPY" --script tools/capture_completion_popping.gd -- "$OUTPUT_DIR"
```

[Protocol](https://github.com/mousomer/tet4d/blob/681ddff03bd53f9367983d137307a014954e76d3/godot/Tet4D.Godot/tests/fixtures/av4/render_acceptance.json)
requests 1280×720, matching observed pixels. It supplies 12 warmup frames,
at least 90 samples and 1 second per off/on workload, and a 20 second deadline.
The real Metal 4/Forward+ window runs on Apple M1 Pro; shared desktop/GPU
contention is uncontrolled. The 2D clip is an actual native/app hard-drop clear;
3D/4D use reviewed nonadjacent-clear geometry through the actual app/renderer.
All measured native hashes remain unchanged during rendering.

## Observations

Cells remain intact, expand/brighten and disappear along the board-coordinate
wave. Source survivors stay visible until popping finishes; duplicate final
survivors are suppressed and then settle immediately. No AV5 falling animation
is claimed. The renderer reuses pooled MultiMesh instances of existing cell
parts/materials; no per-frame mesh/node reconstruction and no cell-dropping cap.

| Fixture | Cleared cells | Off p50 / p95 ms | On p50 / p95 ms | On max ms | Peak overlay nodes / mesh-part instances |
| --- | ---: | ---: | ---: | ---: | ---: |
| 2D | 4 | 5.79 / 12.23 | 4.00 / 17.10 | 20.55 | 17 / 68 |
| 3D | 16 | 5.73 / 13.28 | 8.09 / 16.47 | 21.82 | 126 / 324 |
| 4D | 48 | 5.89 / 13.81 | 5.98 / 11.65 | 22.42 | 126 / 900 |

Raw intervals and configuration are retained in [compressed samples](evidence/av4/rendered_samples.json.gz),
with [summary](evidence/av4/rendered_summary.json). Each workload met its sample
count and duration target. Off means no active effect, with warmed pooled resources
retained. On repeatedly replaces the completion as needed; resource reuse is
also asserted in tests. P95 differences here do not establish that effects are
faster; the 4D on workload’s largest interval was 22.42 ms. Frame intervals are not
GPU execution-time measurements or physical input latency. Dense/default/maximum
board resource and performance acceptance from AV0/AV9 remains open; its existing
maximum-density failure is not repaired or hidden by this bounded fixture run.

## Captured frames

| Dimension | Start | Travelling wave | Finished |
| --- | --- | --- | --- |
|2D|[start](evidence/av4/2d_start.png)|[mid](evidence/av4/2d_mid.png)|[end](evidence/av4/2d_end.png)|
|3D|[start](evidence/av4/3d_start.png)|[mid](evidence/av4/3d_mid.png)|[end](evidence/av4/3d_end.png)|
|4D|[start](evidence/av4/4d_start.png)|[mid](evidence/av4/4d_mid.png)|[end](evidence/av4/4d_end.png)|

The frame sequence is captured at configured 60 Hz presentation steps; native
state is paused only in this evidence tool. Ordinary gameplay/input/gravity
continue while the product effect runs. The preview is silent; actual wavefront
AudioStreamPlayer wiring is separately covered by the windowed app tests.

## Verification boundaries

The headless suite checks timeline, intact-cell identity, source/destination
suppression, pooling/replacement, lifecycle and audio policy. Headless/dummy
RenderingServer does not provide MultiMesh transform readback, so those additional
assertions run in the actual windowed suite. This is a declared environment
boundary, not a passing GPU claim from headless tests.
