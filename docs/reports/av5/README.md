# AV5 rendered fixture evidence

Godot 4.7.2, Metal Forward+, Apple M1 Pro; 1280 × 720, vsync disabled. Reproduce with `tools/capture_survivor_falling.gd` and the AV4 render acceptance protocol. This run covers the named fixtures, not broad device or maximum-density acceptance. Native binaries were freshly built from the AV5 source. Native state hashes stayed unchanged during every animation.

| Fixture | Off median / p95 ms | On median / p95 ms | Peak instances |
| --- | --- | --- | --- |
| clear_2d_5 | 5.80 / 9.58 | 5.09 / 10.22 | 68 |
| clear_3d_2_5 | 5.43 / 9.61 | 6.07 / 9.57 | 324 |
| clear_4d_2_5 | 4.54 / 9.52 | 4.62 / 7.43 | 900 |

Focused windowed tests passed: 697 AV5, 4379 popping, 154 audio, 987 geometry and 995 native/app assertions. Expected malformed-JSON diagnostics exercise rejection paths.

Raw samples: `frame_metrics.json`. The fixture protocol has bounded warmup/sample/deadline values. Survivors interpolate exact native endpoints; the cleanup-only native fixture has no survivors, while the 3D and 4D corpus fixtures show falling.
