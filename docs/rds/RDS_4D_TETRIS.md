# 4D Tetris RDS

Status: Active v0.9 (Godot Stage 54E-2d reconciled 2026-08-10; reviewed green)
Author: Omer + Codex  
Date: 2026-02-18  
Target Runtime: Python 3.11-3.14 + `pygame-ce`; Godot 4.8 product shell

## 1. Scope

Define requirements for `(x, y, z, w)` gameplay mode implemented by:
- `front4d.py`
- `src/tet4d/ui/pygame/front4d_game.py`
- `src/tet4d/engine/gameplay/game_nd.py`

## 2. Current Intentions

1. Provide a playable 4D ruleset with practical visualization.
2. Render 4D state as multiple 3D `w`-layer boards.
3. Keep controls separated into gameplay and view/camera groups.
4. Implement 4D automatic playbot logic as a configuration layer over shared ND playbot core (see `docs/rds/RDS_PLAYBOT.md`).

## 3. Board and Rules

1. Coordinate system: `(x, y, z, w)`.
2. Gravity axis: `y`.
3. Typical setup defaults: `6 x 18 x 6 x 4`.
4. Dedicated tutorial board profile: `8 x 20 x 7 x 6`.
5. Exploration mode uses a fixed compact board profile: `8 x 9 x 7 x 6`.
6. Clear rule: full `x-z-w` hyperlayer at fixed `y`.
7. Lock and game-over semantics are shared with ND engine rules.
8. Setup exposes topology preset:
9. `bounded` (default),
10. `wrap_all` (`x`/`z`/`w` wrap; gravity `y` remains bounded),
11. `invert_all` (`x`/`z`/`w` wrap with mirrored non-gravity axis mapping).
12. Shared Settings includes `Random type` and `Topology advanced` controls for all modes.
13. Setup includes `topology_profile_index`, hidden unless shared `topology_advanced` is enabled.
14. Advanced profiles may apply per-edge inversion/wrap behavior including `w` edges.
15. Rotated candidate acceptance must be decided by topology-aware legality after mapping, not by raw board-edge checks.

## 4. Piece Set

1. Default set in the Godot game: `balanced_4d`, four four-cell and three five-cell pieces, all connected and distinct (owner, 2026-12-26).
   The Python reference engine, golden traces and tutorials keep the original five-cell bag, `standard_4d_5`, which stays selectable in the game.
2. Optional set: dedicated true 4D six-cell piece bag, `standard_4d_6`. Also in the Godot game, for experts.
3. Optional set: dedicated true 4D seven-cell piece bag, `standard_4d_7`. Also in the Godot game, where clearing a layer is rare.
4. Optional set: dedicated true 4D eight-cell piece bag.
5. Optional set: embedded 3D pieces (`3D->4D` lift).
6. Optional set: embedded 2D pieces (`2D->4D` lift).
7. Optional set: `random_cells_4d` (connected random cells).
8. Optional set: `debug_rectangles_4d` (simple hyper-rectangles for progression testing).
   Optional set `five_cell_4d`: seven connected, distinct five-cell pieces. It is harder than the default.
9. Native 4D piece definitions currently cover 5-cell, 6-cell, 7-cell, and 8-cell bags with variation on all axes (`x,y,z,w`).
10. Definitions are in `pieces/config/piece_sets.json`.
11. Setup menu must expose piece set source selection (`standard_4d_5`,`standard_4d_6`,`standard_4d_7`,`standard_4d_8`,`embedded_3d`,`embedded_2d`,`random_cells_4d`,`debug_rectangles_4d`,`balanced_4d`,`five_cell_4d`).
12. Setup menu must expose bot planner algorithm (`AUTO/HEURISTIC/GREEDY_LAYER`), planner profile (`FAST/BALANCED/DEEP/ULTRA`), and planner budget (ms).

## 4.1 Lower-dimensional set embedding requirements (4D)

1. 3D coordinates `(x, y, z)`embed into 4D as`(x, y, z, 0)` by default.
2. 2D coordinates `(x, y)`embed into 4D as`(x, y, 0, 0)` by default.
3. Optional embedding hyperplane selection is allowed; defaults are deterministic.
4. After spawn, embedded pieces must support full 4D movement/rotation rules.
5. Embedding must preserve deterministic replay behavior under fixed seed.

## 4.2 Random-cell generator requirements (4D)

1. Generated coordinates must form a single connected component (8-neighborhood in 4D axis-adjacent space).
2. Default cell count is `5`, configurable range`4..8`.
3. Coordinates are normalized before spawn to maintain stable positioning.
4. Duplicate generated shapes in the same bag cycle should be avoided when feasible.
5. Generated piece bounding boxes must fit board `x/z/w` dimensions at spawn.
6. Spawn-invalid random pieces must be rejected and regenerated.

## 4.3 Debug piece set requirements (4D)

1. Provide simple hyper-rectangles such as `2x1x1x1`,`2x2x1x1`,`3x1x1x1`.
2. Set is intended for fast hyperlayer-clear and scoring validation.
3. Debug set must remain deterministic under fixed seed.

## 5. Inherited Python/Pygame controls

This section retains the Python/Pygame runtime contract. It does not define
Godot `InputMap` bindings; see §5.1 and `RDS_KEYBINDINGS.md` for explicit
runtime scope.

Gameplay (default small profile):
1. Move `x`: Left/Right
2. Move `z`: Up/Down
3. Move `w`:`Q`/`E`
4. Soft drop: LShift/RShift
5. Hard drop: Space
6. Rotate `x-y`: R/T
7. Rotate `x-z`: F/G
8. Rotate `y-z`: V/B
9. Rotate `x-w`: Y/U
10. Rotate `y-w`: H/J
11. Rotate `z-w`: N/M

View controls:
1. Exact XZ `-/+`: `1`/`2` (`view_zx_*` remains the stable action ID).
2. Exact XW `-/+`: `3`/`4`.
3. Exact ZW `-/+`: `5`/`6`.
4. Continuous orientation: yaw `O`/`L`, pitch `I`/`K`.
5. Zoom: `7`/`8`; cycle projection: `9`; reset view: `0`.

View-hyperplane extension (`xz` / `xw` / `zw`) requirements:
1. Camera/view-only turns in the `xz`, `xw`, and `zw` planes are render-space only and must not mutate gameplay coordinates/state.
2. Turns are animated and deterministic (same duration/interpolation profile as other view turns).
3. Reset view also resets accumulated `xz` / `xw` / `zw` view angles.
4. Key routing remains conflict-safe with gameplay `rotate_xw` / `rotate_zw`.
5. Dedicated camera actions:
6. `view_xw_neg`,
7. `view_xw_pos`,
8. `view_zw_neg`,
9. `view_zw_pos`,
10. `view_zx_neg`,
11. `view_zx_pos`.

System:
1. Restart: `Y`
2. Menu: `M`
3. Quit: `Esc`
4. Toggle grid: `C`

### 5.1 Godot Live-4D controls and lifecycle

1. Godot normal gameplay separates Piece movement, Piece rotation, exact
   `90° Exact Camera Rotation`, Slice orientation, Framing, Drop, Session, and
   Navigation in the public help surface.
2. Piece movement uses `A/D`, `W/S`, and `Q/E`; piece rotations use `R/T`,
   `F/G`, `V/B`, `Y/U`, `H/J`, and `N/M`; `Shift` is Soft Drop (`Ctrl` remains
   an undisplayed compatibility binding; Stage 56H-R2.3) and `Space` is Hard
   Drop.
3. Exact `B` actions are `1/2` XZ, `3/4` XW, and `5/6` ZW. In every pair the
   left key is negative/CCW and the right key is positive/CW. `0` Reset View
   restores `B + L + V/P` without changing native gameplay.
4. Shared continuous `L` yaw/pitch uses `O/L`, `I/K`, and left drag. Only
   `Q(L.local_yaw)` joins exact `B` for relative command resolution; pitch is
   visual-only in the admitted `[-40°, +60°]` gameplay domain.
5. Outer `V/P` owns right-drag pan, wheel or `-/=/+` zoom, double-click/the
   visible Fit View action, canonical orthographic projection, and the fitted
   reflection. Fit View first completes any pending requested orbit, then fits
   framing at that orientation. It does not reset the requested orientation,
   exact `B`, or native gameplay; presented-yaw consumers update after the fit.
6. `Backspace` Restart Game reconstructs the frozen current native setup and
   also resets `B/L/V/P`. Reset View is presentation-only. The internal
   basis-only reset changes only `B` and dependent layout/bounds.
7. Live-4D entry, new/random launch, Restart Game, and Reset View use fresh
   presentation defaults. Change Setup, main-menu return, and mode transition
   synchronously discard ephemeral presentation nodes/state before re-entry.
8. Normal Live-4D gameplay registers and advertises no roll. Generic
   low-level roll remains available for future Explorer/free inspection.
9. `B`, `L`, anchors/bounds/fit reference, focus/pan, zoom, projection, and
   reflection are excluded from settings/setup, native snapshots/hashes,
   deterministic identity, and replay identity. Frame preferences and accepted
   shell display/camera preferences retain their established persistence.

Layer-view policy:
1. 4D mode renders all basis-derived layer boards; there is no manual slice selection control.
2. Gameplay rotations and movement are independent from view-layer panel ordering.
3. In Godot live play, the exact signed presentation basis and coordinate map
   are governed by `docs/architecture/game_safe_4d_slice_basis.md`.
4. Godot `view_xw_*`, `view_zw_*`, and `view_zx_*` actions rotate the exact
   presentation basis while leaving canonical gameplay state and free-camera
   orientation unchanged. XW/ZW may reconstruct slice membership; ZX rotates
   the visible X/Z frame through the same signed-basis composition.

Viewer-consistent translation requirement:
1. Movement intents are interpreted in viewer space for `x/z` translation.
2. `Left/Right` always move screen-left/screen-right.
3. `Up`means away from the viewer,`Down` means closer to the viewer.
4. After yaw turns, `x/z` translation remaps to board axes to preserve viewer consistency.
5. `Q/E` remain dedicated `w-` / `w+` movement intents in live 4D and must not be treated as quit/back aliases.
6. Under basis-driven 4D decomposition, `w`-movement intent remaps to the active layer axis:
7. identity view -> world axis `w`,
8. `xw` view -> world axis `x`,
9. `zw` view -> world axis `z`.
10. Compact profile uses `Q/E` for `w` movement.

Rotation reliability requirements (4D `z-w`):
1. `rotate_zw` (`V/B`) must be conflict-free with view/system keys.
2. Rotation attempts must not get stuck due to input routing conflicts or stale state.
3. Repeated `V/B` input should either rotate or fail cleanly with no control deadlock.
4. Seam-straddling pieces in `invert_all` must remain translatable across `w` boundaries when destination occupancy is valid.

## 6. Rendering and UX

1. 4D state is shown as a grid of projected 3D boards, one per layer of the
   current signed slice axis (canonical `W` at identity).
2. HUD shows active basis metadata (axis/count), not manual slice indices.
   Hard-drop NEXT/HOLD refreshes preserve settled helper-column spacing and scale
   when geometry and available room are unchanged.
3. Grid can be toggled on/off for all layer boards.
4. When grid is off, each layer board still renders a board shadow.
5. Hyperlayer clear animation uses transient ghost cells across affected layers.
6. Pitch turns must remain 90-degree relative view turns while preserving a non-flat 3D board perception.
7. Piece rotation uses a soft eased visual tween (`120-180 ms` target) instead of instant snap.
8. Rotation tween is render-only; 4D collision/lock/scoring remain deterministic and discrete in engine state.
9. Rapid chained rotations (including `V/B`) must retarget/queue without visual jitter or control deadlock.
10. Exploration mode must render the same rotation tween behavior as normal mode.
11. Overlay tween cells and active-piece cells must use the same topology mapping policy (bounded/wrap/invert parity).
12. Projection cache keys must include full layer-view context (basis orientation, layer index, and full dims) to prevent stale cross-config cache reuse.
13. Per-layer zoom fit must be calculated from basis-derived board dims so all decomposed layer boards remain in-bounds under `xw`/`zw` turns.
14. Quarter-turn `xw` / `zw` view turns must update the rendered 4D basis for board decomposition, not only per-cell projection.
15. Board decomposition is axis-driven:
16. identity view: layer axis=`w`, board dims=`(x,y,z)`, layer count=`W`,
17. `xw` quarter-turn view: layer axis=`x`, board dims=`(w,y,z)`, layer count=`X`,
18. `zw` quarter-turn view: layer axis=`z`, board dims=`(x,y,w)`, layer count=`Z`.
19. All per-layer render paths (frame, label, grid/shadow, helper marks, cells, clear animation) must use one shared basis-derived coord map.
20. Example invariant: dims `(5,4,3,2)` under `xw` quarter-turn must render `5` boards of size `(2,4,3)`.
21. Exploration-mode rotation overlays must preserve fractional tween coordinates (no integer quantization in render path).
22. When layer count decreases after view changes, previously drawn extra layer panels must be fully cleared before redraw.
23. Within each projected 3D layer board, board gridlines and board-box edges must resolve against the active piece per projected fragment from screen-space overlap plus projected depth; global whole-pass ordering is not sufficient.
24. When a projected board line crosses the active-piece projection inside a layer board, the renderer must split it into under-piece and over-piece fragments before the final layered draw pass.
25. Active-piece animation must consume a frozen per-layer board-presentation snapshot for the full tween; basis-derived layer mapping, helper marks, projected grid primitives, layer-board anchor, zoom fit, and locked-cell projection must remain stable while only active-piece geometry changes over tween time. The renderer must build that frozen per-layer presentation once per move/tween start and reuse it across tween frames instead of rebuilding stable layer presentation work every frame.
26. Shared render-only projection-guide modes must exist in 4D: `bottom_boundary` projects the active piece onto the canonical gameplay floor plane, and `all_boundaries` projects it onto all relevant rendered board planes/layers for the current basis.
27. 4D projection guides must derive from active-piece render state against the frozen per-layer presentation, follow animated piece motion in gameplay and explorer rendering, and must not trigger per-frame stable layer-presentation rebuilds or change explorer non-safe traversal legality.
28. Terminal game over must enter `endgame_shatter` and then `endgame_relic_field`, keep the current basis/layer decomposition fixed, kill visible shell/frame fragments in a finite rupture, and hand visible locked cells to the dedicated seam-aware explosion subsystem as full-4D cell particles before projection without mutating live gameplay state. The frozen endgame basis may only affect the final projection/layer-board mapping, not the underlying ND particle motion state; connected seams must transform both position and velocity, non-connected boundaries must obey `boundary_response` (`escape` / `bounce`), and particle-particle resolution must obey the separate `particle_collisions` (`off` / `on`) axis.

Implementation structure for view `xw` / `zw`:
1. Introduce a 4D camera orientation state in renderer/view layer (separate from gameplay state).
2. Maintain a discrete signed-axis basis for quarter-turn `xw`/`zw` view controls.
3. Derive layer axis/index and board-local 3D coords from that basis for every 4D coord.
4. Preserve per-board 3D yaw/pitch controls after basis mapping.
5. Keep view transforms independent from piece movement/rotation simulation logic.
6. Keep dry-run/headless paths unchanged (view-only code excluded).
7. Base render sequence:
8. map board coord `(x,y,z,w)` -> `(layer_index, cell3)` via basis,
9. map `cell3` to centered 3D world coords for that layer board dims,
10. apply existing 3D yaw/pitch projection path.

### 6.1 Godot Stage 54C acceptance boundary

1. The presentation basis is an exact signed permutation with `+Y` fixed in
   the visible vertical slot; floating-point orientation is not semantic state.
2. The shared mapper is bijective for every admitted board shape, including
   asymmetric boards and `W=1`.
3. Locked cells, active cells, lesson markers, grids, frames, labels, and
   active-layer emphasis use the same canonical-to-presentation map.
4. Slice labels expose signed semantic axis and coordinate; reversed stacks
   do not masquerade as ordinary positive ordering.
5. Basis state is excluded from native snapshots, hashes, replay identity,
   gameplay configuration, topology, scoring, and persistence.
6. Replay presentation remains identity-based. Stage 54C applies only to live
   4D play.
7. New games, gameplay restart, and Reset View restore identity. Reduced
   Motion snaps directly to the exact destination basis.
8. Live ghost destination cells use this same mapper for every reachable
   signed basis. A basis turn redistributes cached canonical cells across the
   new slice axis without changing native state or re-querying hard drop.
9. Every authoritative destination cell appears exactly once; asymmetric,
   `W=1`, and large-W admitted boards use the same mapping path.
10. Tet4D provides exact presentation-only 90-degree view rotations in the
    `XW`, `ZW`, and `ZX` planes. `XW`/`ZW` may exchange the slice axis with a
    visible non-gravity axis; `ZX` rotates the visible X/Z frame without
    independently changing slice membership. The signed basis, board, grid,
    cells, movement helper, and axis indicator use one mapping; `+Y` remains
    the fixed gravity axis.
11. Live 3D and 4D setup exposes independent Translation and Rotation frame
    preferences: `relative` (default) and `absolute`. These are local UI
    preferences, persisted with the Godot setup selection, and excluded from
    native setup, snapshots, hashes, replay, and deterministic identity.
12. Relative controls must correspond to the player's local visible 3D frame
    after the exact signed presentation basis has been applied. Local X is
    left/right, local positive depth is Forward/Away, local W is the signed
    current slice axis, and local Y remains canonical gravity. Relative
    rotations resolve local planes and canonicalize both axis order and
    direction before calling native commands; absolute controls continue to
    emit canonical command names unchanged.

    Historical Stage 54D-2 consumed yaw from the combined camera rig. Stage
    54E-2 replaces that coupling: rendering consumes continuous shared `L`,
    relative controls consume exact `B + Q(L.local_yaw)` with Python-compatible
    ties-to-even, anchors remain layout-only, and outer `V/P` cannot enter
    command resolution.

    Mandatory Live integration acceptance uses fixed specification data for
    canonical commands and active-cell displacements after production input
    events. It covers all cardinal L yaws with identity and signed XZ/XW/ZW
    exact B turns, slice movement, framing, lifecycle and held repetition.
    Broken outer-yaw, B/L and Absolute-dispatch mutations must be detected;
    mapping-unit or HUD-legend agreement alone is insufficient.

    The following are durable presentation invariants:

    - a slice-local 3D Y rotation changes internal X/Z orientation consistently
      across every slice without moving or reordering slice anchors;
    - a slice-layout transformation changes slice anchors/layout without
      changing each slice's local 3D frame.

13. Camera presets (`Iso`, `Front`, `Side`, `Back`, `Top`, and `Opposite Iso`)
    are provisional Godot presentation shortcuts pending the corrected
    camera-space model. They do not change the exact BasisState, native
    snapshot/hash/replay identity, or cached Ghost destination. Stage 54E-4,
    after Stage 54E-2, must decide their transform scope, reset behaviour, and
    persistence ownership; absolute controls remain canonical.
14. Internal grid remains visibly dark/desaturated blue, while the board
    wireframe remains continuously visible but weaker. Active > Ghost/Locked >
    grid > wireframe > background is a product requirement; exact style values
    are owned by `docs/design/godot_visual_system.md`.

## 7. Scoring

Shared scoring table from general RDS:
1. 1 clear: `40`
2. 2 clears: `100`
3. 3 clears: `300`
4. 4+ clears: scaled bonus

## 7.1 Scoring verification requirements (4D)

1. Automated tests must verify score deltas for single and multi-hyperlayer clears.
2. Replay tests must assert deterministic score progression.

## 8. Coding Best Practices (4D)

1. Keep 4D rule transitions in ND engine modules, not renderer modules.
2. Keep 4D key routing explicit (game vs view).
3. Avoid copy/paste drift between 3D and 4D rendering helpers.
4. Keep per-layer draw code modular (`grid/shadow`,`cells`,`clear effect`).
5. Keep 4D bot implementation thin; do not duplicate ND planner/search/candidate code.

## 9. Testing Instructions (4D)

Minimum required coverage after 4D changes:
1. deterministic replay path,
2. movement-vs-rotation key routing checks,
3. dedicated 4D piece-set invariants,
4. scoring matrix checks,
5. random/debug piece spawn stability checks,
6. repeated `V/B` rotation reliability checks,
7. invert-topology seam traversal regression for `w` moves on seam-straddling pieces,
8. rotation-overlay topology parity checks in exploration mode and normal mode,
9. view `xw` / `zw` key-routing and animation behavior,
10. replay determinism invariance under view-only `xw` / `zw` turns.
11. projection cache-key separation when only total `W` size changes (same xyz/layer/view angles).
12. zoom-fit regression checks for basis-derived layer boards under `xw`/`zw` turns.
13. full local gate via `scripts/ci_check.sh` for renderer-affecting batches.
14. profile report via `tools/benchmarks/profile_4d_render.py` after projection/cache/zoom changes, with mitigation required if sparse overhead exceeds `15%` or `2.0 ms/frame`; record the latest report in `docs/benchmarks/`.
15. basis decomposition regression under quarter-turn `xw` and `zw` view angles.
16. dims `(5,4,3,2)` + `xw` regression asserting `layer_count=5` and board dims `(2,4,3)`.
17. dims `(5,4,3,2)` + `zw` regression asserting `layer_count=3` and board dims `(5,4,2)`.
18. coord-map bijection regression: every valid 4D cell maps to exactly one `(layer,cell3)` and in-bounds.
19. Bounded/wrap/invert kick-legality parity checks, including seam-straddling `w` cases.
20. Frozen-snapshot terminal animation coverage for shatter-to-relic-field transition, deterministic shell/relic generation, bounded long-run relic motion, basis-frozen render authority, and projected layer-board render-path regression.

Relevant tests:
- `tests/unit/engine/test_game_nd.py`
- `tests/unit/engine/test_pieces_nd.py`
- `tests/unit/engine/test_gameplay_replay.py`

## 10. Acceptance Criteria

1. 4D mode is playable from menu to game-over.
2. Hyperlayer clear behavior is correct for `x-z-w`at each`y`.
3. Dedicated 4D piece-set families (`5`/`6`/`7`/`8` cell) are selectable and validated by tests.
4. Replay/smoke tests pass.
5. Embedded 2D/3D and random-cell 4D sets are selectable and playable.
6. Debug 4D piece set is selectable and supports fast hyperlayer-fill validation.
7. `V/B` rotations are stable and not consumed by unrelated actions.
8. Random-cell set no longer causes premature game-over due to invalid spawn shapes.
9. View `xw` / `zw` turns are camera-only and never alter gameplay outcomes.
10. Changing total `W` size does not reuse stale projected grid/helper caches.
11. Outer `w` layers remain in-bounds under hyper-view turns (`xw`/`zw`).
12. Terminal animation reuses the shared projected layer-board renderer instead of a separate 4D-only effect pipeline, and the relic field remains populated without drifting into unbounded empty space.
12. Quarter-turn `xw` / `zw` view turns change board decomposition by axis basis with deterministic layer count/dims mapping.
13. Starting a live 4D session must render the configured live snapshot directly;
    a retained replay document or replay camera state must not become its first view.
14. Godot pointer controls provide left-drag shared-L orientation, right-drag
    framing pan, wheel zoom, double-click Fit, and a live orientation marker
    driven by the authoritative exact basis, continuous shared-L render basis,
    and resolved control-frame labels. Initial state, XZ/XW/ZW exact turns,
    yaw, pitch, and Reset View update that passive marker without dispatching
    gameplay commands. Left-drag and right-drag both move the rendered volume
    in the same apparent direction as the input, in every live mode. Shift
    owns soft drop, with Ctrl as a compatibility binding; no modifier key has a
    normal Live-4D camera binding.
15. Live-4D slice tiling is a deterministic function of visible slice count,
    board viewport geometry, and the stable local-board envelope. It maximizes
    projected per-slice scale using the actual allocated gameplay viewport and
    canonical fitted camera, including label/spawn clearance. Balance and
    unused area break scale ties; no row count is preferred. Slice gaps are
    canonical and style-invariant. Left-aligned row-major identity remains
    stable. Axis name, active slice, occupancy, style and per-slice content
    cannot affect geometry.
16. Live-4D PIECE and VIEW guidance is a passive semantic projection of
    `LiveInputContract`. Operations and bindings remain separately scannable,
    all supported density modes preserve the same row identities, and no
    keycap dispatches gameplay or owns a duplicate binding table.

## 11. Implementation Status (2026-02-19)

Implemented in code:
1. 4D mode renders all `w`layers as multiple projected 3D boards in`src/tet4d/ui/pygame/front4d_game.py`.
2. Grid toggle supports full projected lattice rendering per layer; grid-off draws board shadow silhouettes.
3. 4D clear animation uses ghost-cell fade overlays across affected layers.
4. `rotate_zw` (`V/B`) is conflict-safe with view/system defaults and protected from camera key override during rebinding.
5. Random 4D spawn stability improved by spawn-fit filtering and centered spawn placement in `src/tet4d/engine/gameplay/game_nd.py`.
6. Debug 4D rectangle piece set is selectable and tested.
7. Scoring matrix and random-piece stability checks are covered in `tests/unit/engine/test_game_nd.py`.
8. Camera/view hyperplane turns for `xw` and `zw` are implemented in 4D renderer/view layer (`src/tet4d/ui/pygame/front4d_render.py`).
9. Dedicated keybinding camera actions for these turns are implemented and conflict-safe by default:
10. `view_xw_neg/view_xw_pos/view_zw_neg/view_zw_pos/view_zx_neg/view_zx_pos`.
11. 4D projection cache keys include total `W` size, avoiding stale lattice/helper cache reuse across config changes.
12. 4D per-layer zoom fitting is basis-aware and computed from current per-layer board dims.
13. Black-box render-cache regression coverage exists for cross-config `W`-size changes (`tests/unit/engine/test_front4d_render.py`).
14. 4D render profiling tooling exists and is part of projection/cache change validation (`tools/benchmarks/profile_4d_render.py`), with latest recorded snapshot at `docs/benchmarks/4d_render_profile_2026-02-27.md`.
15. `xw` / `zw` view turns now use basis-driven board decomposition in renderer:
16. layer axis/count and per-layer board dims are derived from the active signed-axis basis, and all layer render paths share that mapping.
17. Regression coverage includes `(5,4,3,2)` decomposition expectations and coord-map bijection checks (`tests/unit/engine/test_front4d_render.py`).


## 12. Mode-aware topology and exploration (2026-03-08)

1. 4D advanced topology profiles are now split by gameplay mode: `normal_4d_topology` and `explorer_4d_topology`.
2. Normal 4D play keeps the gravity axis bounded; `Y+` / `Y-` seams are illegal and must be rejected by engine validation.
3. Explorer 4D may wrap `Y` and requires explicit upward traversal via the bindable `move_up` action.
4. The fixed compact 4D exploration board profile is `8 x 9 x 7 x 6`.
5. The fixed 4D tutorial board profile is `8 x 20 x 7 x 6`.
