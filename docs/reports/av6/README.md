# AV6 rendered acceptance

Historical baseline captured at be6d1589 before the owner requested constant-speed motion. Current defaults use damping0 and restitution1; the source fingerprints and frames here intentionally preserve the original measurement. Rerun the capture tool for current tuning.

Godot4.7.2 / Metal Forward+ / Apple M1 Pro. Actual native terminal transitions in2D/3D/4D, observed1280×720, vsync disabled. Reproduce with `tools/capture_endgame_release.gd` and `tests/fixtures/av6/render_acceptance.json`; optional `large` argument records1920×1080 at30 capture samples/second. No owner visual approval or broad device/capacity acceptance is claimed.

| Mode | Final / retained cells | Off median / p95 ms | On median / p95 ms |
| --- | --- | --- | --- |
| live_2d | 44 / 44 | 4.23 / 9.77 | 4.24 / 8.89 |
| live_3d | 20 / 20 | 3.80 / 9.35 | 6.28 / 8.40 |
| live_4d | 30 / 30 | 4.30 / 8.72 | 4.97 / 7.66 |

All native gameplay hashes remained unchanged during release. Every source cell remained after three simulated seconds; no fade, sampling or512-cell cap. Native API regression additionally retains513 cells. Frame intervals are not GPU execution time or physical latency. Shared desktop contention is uncontrolled; lower on-times do not establish a speedup.

Windowed acceptance:194 AV6 checks plus697 AV5,4379 popping and995 native/app checks pass. Boundary fixtures cover extent-adjusted contacts and multiple bounces; native tests cover simultaneous2D/3D/4D corners, fixed-step schedules/catch-up, cancellation and configured contact exhaustion. Negative snapshot tests intentionally print a JSON rejection diagnostic.

The original centered banner obscured the effect. Active release now uses a compact existing banner with final score; footer Play Again remains immediately usable. Static/reduced-motion terminal keeps the original treatment. No Claude-owned HUD optimization files were edited.

Known exclusions: escape, topology seams, pairwise collisions, spin, experimental Tesseract/P4 motion and broad dense/default/maximum capacity or device acceptance. Unsupported mapping cancels cleanly.
