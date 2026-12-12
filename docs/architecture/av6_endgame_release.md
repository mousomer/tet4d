# AV6 endgame release

Bounded implementation of the reviewed AV0/AV6 contract, as amended by the
owner on 2026-12-08 and 2026-12-09 (see "Decision history"). Native
EndgameField owns a detached presentation simulation only; Python remains a
reference, not a full-parity claim or a transfer of gameplay authority. Godot
owns continuous projection and intact-cell batches.

## Behaviour

AV7/AV8 extends this delivery with persisted confined/escape selection, stable
bulk retirement and resource/lifecycle evidence; see
`av7_av8_boundary_lifecycle.md`. Mixed remains the default described below.

**Every final locked cell enters the effect.** Input is the once-only terminal
snapshot's exact locked cells, canonical shape and an independent presentation
seed. Each cell launches with configured speed and radial/random mix; positions
and velocities keep rank 2/3/4 (no truncation of 4D to 3D). Singleton axes stay
centred with zero velocity.

**At most 10% of board volume stays confined; the rest escapes.** After every
launch draw, the presentation seed shuffles the cells and splits them:

- confined: at most `retained_volume_fraction` (0.1) of the board's cell
  positions, rounded down;
- escaping: every other cell, and never fewer than `minimum_escaping_fraction`
  (0.5) of the cells. This floor is a Claude addition so that small boards,
  whose cells already fit under the cap, still show cells leaving; it awaits
  owner sign-off and 0 restores the pure cap.

**Confined cells keep their speed.** They bounce inside the board with
`damping_per_second` 0 and `restitution` 1, using fixed-step integration and
per-axis swept contacts against board planes adjusted by half a cell, on every
axis including W. Simultaneous contacts resolve independently per axis. Centres
stay within the extent-adjusted canonical bounds.

**Escaping cells leave and are retired.** They launch at
`launch_speed × escape_speed_scale` (2×), ignore the board planes on every axis
including W and travel in a straight line. The renderer retires an escaping cell
once it is behind the camera or outside the viewport grown by
`escape_screen_margin_fraction` (0.1); the native field also retires it beyond
`escape_retire_distance` (40) cells from the board centre, which covers cells
receding along the view axis. Retirement is deliberate and applies only to
escaping cells (`endgame_retire` ignores confined cells). The distance cutoff
is a safety condition and does not prove that the cell is off-screen. No source
cell is sampled, replaced or omitted at initialization; confined cells are not
retired by viewport or distance conditions.
Retired cells are neither simulated nor drawn.

**The selected slice style controls 4D presentation.** In the W-slice view a
release cell is never drawn in the gap between slices. The release uses
`render_continuous_layers`: a fractional slice coordinate yields weighted copies
of the same local point in both neighbouring slices, weight
`1 − |coordinate − slice index|`; missing slices contribute nothing, so an
escaping cell fades out past either end. The `slice_set.transition` setting
(Settings → 4D Slice Transition, also in the live 4D Designer) shows the weight:
`simple` draws the cell wholly in its nearest slice, `fade` (default) maps the
weight to opacity, `resize` maps it to size. Release batches use per-instance
colour on their own copies of the production materials.
`render_continuous_point` (interpolated slice anchors, a single position)
remains for other callers; the release does not use it.

**Live play uses the same setting.** On a pure slice move in live 4D (every
cell changes slice by the same step and keeps its place within the slice: the
`Q`/`E` move), the renderer draws each cell in the slice it left and the one it
entered for `slice_transition.duration_seconds` (0.12 s), weighted by progress;
`simple` jumps at once. Real cells take their new positions immediately, so
input, collision and the gameplay hash are unaffected. A refresh of the same
state keeps the transition; gravity, rotation, lock, game over, reduced motion
or an isolated slice cut it short; a new slice move restarts it from the last
real position. Rotations into W are not animated. Halos are camera-facing
sprites that ignore scale, so in `resize` they fade with their cell.

**Banner.** The game-over banner is the same in every terminal state: centred on
the board in three rows (GAME OVER; final score with layers cleared, for example
`Score 1234 · Planes 7`; restart hint), and the release plays behind it. Footer
Play Again and Backspace stay available. This changes `live_game_over_banner.gd`
and `trace_replay_app.gd`, and `replay_hud.gd`, whose game-over summary now adds
the cleared count and shares the Lines/Planes/Hyperplanes name with the cockpit
stat. The control-strip files are unchanged.

## Lifecycle and boundaries

Terminal receipt starts release exactly once; ordinary refresh does not relaunch
it; restart, navigation or session replacement cancels it. Pause, focus loss and
UI suspension stop advancement; reduced motion shows static final cells. Score
and restart are immediately accessible. Intact production cell mesh/material
parts are reused through MultiMesh batches; final-state duplicates are hidden
until cancellation. A configured per-frame step budget keeps simulation debt
rather than altering gameplay timers. Native fixed steps never call gameplay RNG
or change the final score or hash. The terminal glass sound remains routed by
AV2.

Continuous mapping accepts finite real positions separately from strict integer
cell APIs. Signed bases reflect extent−1−coordinate. A singleton W uses the
configured stride-scaled step with the existing screen-row correction, so it
follows the current layout orientation. Experimental Tesseract/P4 display modes
return explicit unsupported mapping and cancel the release cleanly; broader
projection-mode motion is AV7 work.

Invalid or nonfinite inputs and exhausted contact work return explicit failure,
never a silent clamp or teleport. Not included: pairwise collisions, topology
seams, particle sampling, automatic time-based fade of confined cells.

Establishment boundary: this native presentation field's bounded deterministic
semantics are established here with boundary fixtures and integration tests;
inherited gameplay, Explorer and Python authorities are unchanged. Full
native/core, reference-boundary fixtures, actual API/app/GPU mapping and
lifecycle tests, and the full repository and canonical Godot gates are required.
No broad capacity/device or full Python simulator parity claim.

## Decision history

- **Original AV6 delivery (Codex, 2026-12-08):** fully board-confined release;
  no escape mode, fade or cell cap; slice travel through interpolated anchors
  (`render_continuous_point`); the banner shrank to a compact top strip during
  release.
- **Owner correction (2026-12-08):** no slowdown, so damping 0 and
  restitution 1 preserve launch speed inside the board.
- **Owner follow-up (2026-12-08):** keep at most 10% of board volume as cells;
  the rest break free and disappear off screen. Implemented as the
  confined/escaping split and retirement above.
- **Owner follow-up (2026-12-09):** gradual slice movement like the Python
  explosion view (weighted copies in neighbouring slices instead of travel
  through the gaps), with a fade or shrink/grow choice in Settings; then three
  options (`simple`, `fade`, `resize`) applied to live play as well. The
  centred three-row banner was restored, with layers cleared.
- **Pending owner sign-off:** `minimum_escaping_fraction` 0.5, the 0.12 s
  transition duration, and the banner covering the release.
