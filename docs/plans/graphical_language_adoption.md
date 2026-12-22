# Graphical Language Adoption

Role: spec
Status: active
Source of truth: this file for the adoption sequence; `docs/design/graphical_language/README.md` for the target look
Supersedes: none (replaces the unmerged PR #199 proposal, which was closed)
Prepared: 2026-11-24

## Owner decisions (2026-11-23 / 2026-11-24)

- The concept images in `docs/design/graphical_language/` are the target.
  Acceptance is a side-by-side comparison of real captures against them.
- Active piece a bit more luminous than the images; locked cells keep full
  hue at higher transparency; overall closer to the images than to the
  current game.
- 4D keeps the W-slice matrix as its default. Tesseract and projection views
  are opt-in P4 experiments pending owner playtest, not accepted replacements.
- Layout: Concept A is the default (right column and controls footer).
  Concept B is selectable (header stats and side controls). Both use the
  status footer and the separate W-slice matrix. The layout preference is
  independent of color theme.
- The 2026-10-25 cockpit and Main Menu layout lock is reopened for this
  redesign. `test_locked_shell_layouts.gd` is re-baselined in the same PR
  that changes the layout (P3), never earlier and never weakened.
- The work is two layers. P1 and P2 are a **skin** (data: theme, materials,
  styles). P3 is a **structural redesign** (the Control tree and layout
  policy). Layout never depends on the theme: one cockpit serves every
  theme.

## Owner decision (2026-12-06): current design baseline and legacy reconciliation

Concepts A and B are both approved for this development stage. A remains
the default; B remains selectable. No single-layout winner or further
conceptual redesign is required before audiovisual work. This confirms
layout direction, not blanket runtime, accessibility or platform acceptance.
Fix demonstrated defects within these layouts.

This adoption plan controls design-branch implementation sequencing within
the professional programme. The older Stage 56A–56I, 57–59 plans supply
requirements, defect records and acceptance evidence for review, not an
automatic serial-stage prerequisite. The old 190/200 layout comparison and
incompatible fixed cockpit allocations are superseded for design. Preserve
gameplay, input, lifecycle, deterministic, accessibility and geometry
contracts. Review remaining legacy requirements individually; do not close
unreviewed defects or discard historical evidence.

Individual review is recorded in
[audit and adapted baseline sheet](audits/design_ab_legacy_requirements.md).
Requirement dispositions are complete for the named legacy sources; current
baseline runtime/human acceptance remains pending. AV0 technical audit remains separate.

Current delivery order:
1. Reconcile legacy requirements (record source, disposition, replacement
   authority and evidence or remaining test); adapt existing playability sheet.
2. Resolve or explicitly disposition demonstrated baseline defects using
   visual_cleanup_completion.md; accept applicable baseline playability.
3. Implement approved P5 AV0–AV9 within A/B. No blanket Stage 56H/56I
   completion or obsolete A/B selection is a gate.
4. Perform integrated gameplay and audiovisual acceptance; deliver accepted
   scope to master. Baseline cleanup can be delivered separately before P5.
P4 projections and future Tron remain independent.

## Future Tron language (owner, 2026-12-03)

Preserve elements of Tron independently of the retired theme ID. Luminous and
Concepts A/B remain the integration baseline. Follow-up B in
`docs/plans/visual_cleanup_completion.md` owns the inventory and proposed
keep/adapt/drop comparisons; specific visual choices and runtime identity remain
undecided. This planned work does not reopen P3 theme migration.

## Phases

Each P0–P4 phase is a bounded work package; P5 explicitly spans multiple PRs.

### P0 — Spec (this PR)
Commit the concept images, the graphical-language spec and this plan.
Amend the Direction section of `godot_visual_system.md`, which still
describes the older "calm instrument" look.

### P1 — Board skin
- Add a shell theme `luminous` to `config/shell_theme_palettes.json`, using
  the surface, accent, grid and frame swatches from the spec.
- Add a built-in style `tet4d_luminous` to
  `config/built_in_style_catalog.json` (theme `luminous`, a lower
  `settled_cells.opacity`, a glass-level `board.enclosure_opacity`). The
  `luminous` theme is the default.
- Cell materials in `scripts/ui/replay_visuals.gd`, gated on the `luminous`
  theme so the other themes' captures and Designer fingerprints are
  unchanged:
  - Locked cells keep their piece hue. Drop the darken-and-grey blend in
    `live_locked_cell_material` and `live_3d_locked_*`.
  - More emission on the active piece.
  - Bevel shading on 2D cells, and the existing face shading tuned to the
    concept cubes in 3D.
  - Ghost as a translucent grey outline.
- Bevel and seam geometry in `scripts/rendering/cell_renderer.gd`; bloom
  through the scene's WorldEnvironment glow, limited to the active piece.
- Glass enclosure and a bright board frame through the existing
  `board_enclosure_material` and `board_outline_material`.
- 4D slices pick all of this up through the same consumers. Slice placement
  is unchanged.
- Acceptance: captures of 2D, 3D and 4D at 1440×900 from the same seeded
  states, before and after, set next to the concept images. Gameplay and
  replay hashes unchanged. Layout lock test unchanged and green.

**P1 as built (2026-11-24):**
- Every Luminous tuning value (emission, halo, bevel, seam, ghost, edges,
  face shades) lives in `godot/Tet4D.Godot/config/graphical_language.json`
  and is read through `GraphicalLanguageConfig`. Code holds none of them; a
  missing value is reported and yields NAN. `test_graphical_language_config.gd`
  validates the shipped file and checks that the renderer uses it.
- The active-piece glow is a per-cell halo sprite in the piece's own hue,
  not Environment glow. Godot's glow threshold works on luminance, so it
  cannot bloom dark hues (purple, blue) without clipping them to another
  colour. The active piece is emission-only, so its hue doesn't depend on the
  light angle.
- Locked cube faces are unshaded; the per-face factors are the shading. This
  keeps them at or below full brightness and true to hue.
- 3D/4D locked cells render at 88% of `settled_cells.opacity`. 2D locked
  cells use the setting as-is, because transparency over a flat dark board
  only dims them.
- Everything is gated on the `luminous` theme. The `plain`, `tron` and
  `diagnostic` materials are unchanged.
- `luminous` is the default theme (owner decision 2026-11-24, after
  reviewing the captures). Fresh profiles, reset-to-defaults, invalid
  settings files and unknown theme IDs all resolve to it. Settings schema 4
  migrates a pre-4 saved `plain` (the old default, written for everyone) to
  `luminous`. Saved `tron` and `diagnostic` are kept, and `plain` chosen at
  schema 4 or later is kept.
- 4D's existing recession of inactive slices (Stage 58C) still applies.
- 2D bevel strips carry the same opacity as the cell body. The body is inset
  to the inner square so strips and body never overlap, and every pixel of a
  cell is one layer at the configured opacity.
- Board outer edges in 2D/3D/4D are a bright glass-edge material (thicker,
  at `board.boundary_opacity`) above the quiet face and interior lattice.
  Edges depth-test and blend after the cell faces. The windowed
  `tests/run_board_edge_occlusion_acceptance.gd` checks that an opaque frame
  stays in front of the slab and that the slab shows through a half-opacity
  frame. Capture commands require an existing output directory and fail if
  any screenshot cannot be written.
- Captures: `docs/design/screenshots/graphical_language_p1/`, taken through
  normal startup at 1440×900 with registry defaults (no style preset). Same
  seeded game, default `luminous` versus `plain`.

### P2 — Shell skin
- `luminous` panel styling: corner radius, soft border, lift; type scale;
  keycap chips; amber selection; stat-card styling for Score, Lines and
  Level in their *current* positions.
- Files: `scripts/ui/style/shell_design_tokens.gd`,
  `shell_control_style_applier.gd` and the theme `.tres`.
- Acceptance: side-by-side captures; layout lock test unchanged and green.

**P2 as built (2026-11-24):**
- The skin lives in `ShellControlStyleApplier._flat_box`, the one place
  every StyleBox is made. Under `luminous` (and not High Contrast) corner
  radii step up (panel 4→10, control 3→6, keycap 2→5, emphasis 6→12) and
  `grid.minor`/`grid.major` borders resolve to a soft border (elevated
  surface lightened by `luminous.shell.border_lift`). Radii and border lift
  live in `config/graphical_language.json` (`luminous.shell`). Accent, focus and state
  borders are unchanged.
- Cockpit cards that use the `ViewportFrame` variation (NEXT, HOLD, control
  strips, 4D basis panel) take `background.panel`; `GameArea` keeps the board
  fill.
- Selected and pressed buttons use a dark amber fill (`accent.soft`), an amber
  border and `text.primary`. Section titles are white (`hint.section`
  `#E6ECF5`; NEXT/HOLD/control titles take `text.primary`).
- Content margins and font sizes are untouched. `test_locked_shell_layouts.gd`
  and `test_typography_lock.gd` pass unchanged.
- Captures: `docs/design/screenshots/graphical_language_p2/`.

### P3 — Cockpit and menu redesign
- Depends on Explorer Phase 3 (`docs/plans/explorer_cockpit_unification.md`)
  being merged first, because both edit `live_cockpit.gd`, `replay_hud.gd`
  and `practice_explorer_panel.gd`.
- Launch decision (owner approved 2026-11-26): open directly into the
  cockpit. A fresh profile opens Play · 2D. Later launches restore the
  last Play or Explore view and its dimension. Play opens ready and waits
  for Start before gravity or piece actions begin. Restore the selection
  only, without restoring a previous run.
- First implementation slice: launch routing, selection persistence and
  Start. The cockpit layout and its visual acceptance follow within P3.
- Top bar (brand, Play / Explore / Settings / Help, 2D/3D/4D group); right
  column with NEXT, HOLD and stats; footer with the controls legend and the
  status line; the board as large as the window allows.
- Debug strings and the Recover / Fit View / Designer toolbar leave Play.
- One cockpit for 2D/3D/4D and Play/Explorer, implemented through the
  existing `LiveCockpit`, `CockpitLayoutPolicy` and `LiveInputContract`
  groups. Dimensions differ only in which groups and labels the descriptors
  provide.
- The owner approved both layouts on 2026-11-26 and confirmed Concept A as
  the default. Windowed comparisons for all three dimensions are in
  `docs/design/screenshots/graphical_language_p3/`.
  Concept A uses the stacked right column and full-width
  controls footer. Concept B uses the same previews with header stats and a
  scrollable controls rail. Both keep the status footer. The Designer retains
  its editing layout. On narrow windows, A uses the existing deck fallback.
- Re-baseline `test_locked_shell_layouts.gd` in this PR with the
  owner-accepted rectangles, keeping its reachability, no-clipping, focus and
  small-window checks.
- P3 review checks cover the projected well outline without spawn headroom
  and complete legends at the standard capture window. The owner confirmed
  compact footer controls with inline movement arrows and rotation-plane
  glyphs for A. Stack each spatial key pair vertically beside its cue. During Play,
  give the board full brightness, then the helper, previews and finally chrome.
  Preserve full contrast in accessibility mode. Use the
  grouped legend with MOVE compass and rotation-plane glyphs and labels for B. Concept B pairs NEXT and HOLD
  across one row in 3D/4D to fit the legend at standard scale.
  Full-size ready and seeded midgame captures show both layout choices.
  Caption checks cover paired preview cards, and inline arrow sizing lives
  in graphical-language config. Canonical labels read W slice 1, W slice 2,
  and so on. Other basis orientations retain their signed axis.
  The game gives more space to the well and narrows the live 4D slice gutters.
  Replay keeps canonical spacing for its own board extents; raw gaps from
  differently sized live and replay boards are not directly comparable.
  The 3D well retains the Stage 58B
  allocation floor at 1280 × 720.
  Smaller windows may scroll the helper deck.
- Retire the `plain` and `tron` themes; keep `diagnostic` and High Contrast.
- Owner playtest, 2026-12-01: the View toggle moved out of the status footer and
  into the header of the view-controls panel. It now appears wherever camera
  controls exist: in 3D and 4D, during both Play and Explore. 2D has no camera
  and no toggle. Play starts closed, Explore starts open, and each remembers
  its own state. This supersedes the footer "View" entry in the accepted
  status-footer image. The Designer keeps its always-open authoring deck.
  The closed header reads like a section title to keep it short. Even so, the
  Concept B 4D rail at 1440 × 900 no longer fits at full scale; by owner
  choice it scales to fit (about 95%) rather than scroll. Every other locked
  layout keeps the full scale. A finished helper fit now searches lower if
  its wrapped labels reflow to a taller height after the search.
- Owner decision, 2026-12-22: Explore's VIEW panel has at most two buttons per
  row and keeps every rotation on screen, so in 4D all six planes have their own
  row. This replaces the 2026-12-01 View toggle in Explore, whose tab already
  names the panel. Play keeps its toggle.
- Owner playtest, 2026-12-02: in small windows the Concept B 4D rail and the
  board flickered (already on `graphical-design`). The unscaled legend was
  wider than the rail's minimum and pushed it wider, so each scale change also
  changed the rail's width and restarted the fit. The rail is now never
  narrower than its unscaled panels. The locked-layout test checks that every
  layout settles, including at 1024 × 768.
  `test_cockpit_layout_stability.gd` guards this for every style. It reads each
  cockpit layout, theme, UI scale, HUD density and High Contrast value from
  the settings registry and varies one at a time from the defaults. Each
  variant runs through Play and Explore in 2D, 3D and 4D, at window sizes from
  1440 × 900 down to 700 × 480. Every case must come to rest: no control and no
  board-camera value may change between frames.

- Small-window cockpit follow-up: reserve the measured status footer and keep
  navigation and actions within the canvas. A rail that cannot share the
  available width with the board moves below it. Concept A's below-board
  fallback uses grouped controls at full text size, paired previews and a
  horizontal score row. The helper deck scrolls when the window is too short.
  The reference desktop compositions remain the approved targets. Exercise
  both layouts through small-canvas Play and Explore with live camera fitting.
- Board-first review fix, 2026-12-02: the follow-up capped the board's height
  floor at 60% of the stage, so at Large and Extra Large UI scales the board
  shrank to as little as 57 px at the supported minimum window. The board now
  keeps its floor whenever the logical canvas (window size divided by UI
  scale) is at least the supported minimum. The onboarding guide gives way
  first: it shrinks to its title line and scrolls, and steps aside entirely
  when even that would cost the board its floor. Only below the supported
  canvas does the board shrink, to the stage left by the chrome. NEXT/HOLD
  caption placement is recomputed on every resize instead of only on mode
  entry. The width share and caption threshold live in
  `config/graphical_language.json`. The stability sweep requires a finished
  camera fit in every case, the board floor at supported canvases, and
  captions that match the current width.

- At narrow 4D Play sizes, Concept B puts each stat caption and value on
  one line to give the board more height. Larger, abbreviated slice labels
  retain the signed axis and semantic slice number. The Details button opens
  the full board dimensions and current objective with mouse, touch or keyboard.

**P3 review follow-up (2026-11-30):**
- `plain` and `tron` are retired. The theme setting offers Diagnostic and
  Luminous. Tet4D Balanced, Arcade Neon, Tron Grid Flow and High Contrast keep
  their other values on `luminous` (owner decision 2026-11-30). A saved
  settings file or presentation profile that names a retired theme loads as
  `luminous` and the store reports it.
- The remaining legend-glyph and legend-margin numbers live in
  `config/graphical_language.json` (`cockpit.compass`, `cockpit.plane_glyph_line`,
  `cockpit.arrow_head`, `cockpit.legend_flash`, `cockpit.legend_margin`).
  Their values are unchanged.

### P4 — 4D views (experimental; acceptance pending)
Status: experimental implementation for owner playtesting. P3 is the baseline.
Concept C supplies
the 4D view selector and the stacked glass volumes. Concepts A and B
continue to own the cockpit layout.

#### P4.1 — Prove exact slice inspection in a playable test build

- Prototype inside the current 4D Play cockpit, with real movement,
  rotation, gravity, ghost, and lock. Keep the A/B layout and board viewport.
  Put the experimental **4D View** selector by the board's axis indicator.
  W slices remain the default and the comparison baseline. Scope the first
  build to Play. Carry a successful interaction into Explore after review.
- Have the existing coordinate mapper supply each rendered contribution's
  exact board coordinate, signed slice index and label, and role (active,
  ghost, or locked). Keep those contributions through occlusion, draw
  sorting, and grouping. Reuse the same data for marking and inspection.
  Match the labels and order in W slices, including signed non-W bases.
- Give active cells individual slice tags. Put a compact ordered slice strip
  next to the board, with text labels and shape cues. Highlight the selected
  cell and its corresponding slice in both places. Keep inspection cues
  readable without relying on hue, movement, or one frame showing through
  another. Group coincident tags into one marker with a breakdown.
- Let players point at a cell or move a keyboard inspection cursor to a
  local cell position. The probe lists every matching contribution by
  exact slice and role, including cells behind the frontmost hit. Pointer
  picking follows the rendered depth order and retains occluded hits.
  Keyboard inspection can reach occluded positions independently of
  pointer picking. Focus a result or select a slice in the strip to
  isolate it momentarily within the current view, then return to all
  slices. Show the focused slice directly on the board. Keep piece input
  available and keep gravity running. The opt-in build uses F7/F8 to
  step through occupied contributions, Alt+F7/F8 to isolate a slice,
  and F9 to return to pointer inspection. F6 cycles the three views.
- **Tesseract candidate.** Draw the glass volumes staggered along the
  visible fourth-axis direction. Test exact screen-space overlaps from
  distinct local positions as well as cells with identical local
  coordinates. Compare two frame separations with the same seeded board.
- **3D projection candidate.** Collapse the current slice axis into one
  volume. At a merged position, show the contributing slice labels on
  inspection, including separate entries for active and ghost. An
  occupancy count can flag a stack but carries no slice identity. Keep
  slice isolation available in the projection itself.

#### P4.2 — Playtest and decide per view

Reconciliation with the November branch (31161fb3): retain the newer
board-first compact sizing and Concept B rail rules above. K1 VIEW provides
the yaw and pitch actions. Keep the stable panel header instead of restoring
a second footer toggle. A click must rotate the local view without advancing
the game or changing the native state.

The owner rejected both the tesseract and 3D projection prototypes on
30 November 2026 (playtest commit `5be08512`). Keep W slices as the Play
baseline. Any replacement needs fresh design review and a new playtest.
The following protocol applies to future candidates.

- Supply one test build with all three views and repeatable starts for a
  sparse board, a dense stack, and a signed non-W basis with asymmetric
  extents. Include deliberate active/ghost/locked overlaps, an occupied
  slice behind another slice, and an active piece spanning slices.
  Use a QA sheet with the correct answers derived from fixture coordinates.
- Run the same tasks first in W slices to establish a baseline, then in
  each candidate while gravity runs. Ask the player to identify each
  marked cell's exact slice, list all slices and roles at a marked
  overlap, and move or rotate the piece into a named slice then land it.
  Include keyboard-only inspection and a dense-board round at 1280×720.
- **Proposed pass bar per view.** All 12 marked identification targets
  correct, including the full overlap lists. Median identification time
  within two seconds of the W-slices baseline. Three prompted placements
  completed before the piece locks, with gravity at the same speed as
  the baseline. Tasks must be completed in the candidate view. Compare
  both layouts, supported compact sizing, High Contrast and Reduced
  Motion before approving a view for ordinary Play.
- **Stop rule.** A single image position can represent multiple cells,
  so transparency and colour alone cannot guarantee exact identity.
  If the markings plus one inspection or isolation action still make a
  candidate too slow, ambiguous, or disruptive during play, drop it from
  Play and keep W slices. Consider an Explore-only view only if it
  passes exact identification there and the owner approves that scope.
  Either candidate can fail independently. Record where it failed.

#### Implementation and verification

- Keep selection and inspection in Godot presentation state. Feed each
  view the same exported snapshot, exact `SliceBasis4D`, and local
  orientation. Reuse the board presentation and renderer boundaries.
  Keep the current camera-relative control frame and the live command
  path. Replay and Designer keep their existing views.
- Test exact contribution sets against fixture coordinates under
  coincident projections, ray occlusion, reversed slice order, a
  changed slice axis, and exterior spawn cells. Verify inspection refresh
  after movement, lock and basis changes, keyboard reachability, and
  normal piece actions while inspection is open. Assert identical native
  state and replay hashes for a seeded input stream with view switches.
- Run the focused Godot suites and full repository gate before publishing
  the test build. Capture the same states in all three views and record
  the owner's playtest result before promoting either candidate.

### P5 — Gameplay audiovisual feedback (owner approved 2026-12-06)

See [gameplay audiovisual feedback](gameplay_audiovisual_feedback.md) for the
AV0–AV9 sequence: shared sound events, sequential cell popping followed by
falling in the same spatial order, and persistent intact-cell endgame motion
(board-confined first, screen-wide second). Begin after applicable baseline
cleanup and playability acceptance under the current design sequence, not
blanket legacy Stage 56H/56I closure. This phase spans multiple bounded PRs;
P4 is independent.
No gameplay/geometry or cockpit-layout authority transfer is implied.

## Invariants for every phase

- No change to game rules, board coordinates, 4D slice membership or order,
  camera and basis, or input action semantics.
- Native and replay hashes match before and after for the same seed and
  inputs.
- High Contrast and Reduced Motion keep working in every theme.

## Programme placement

Phase III §9.1 (Professional UI review and correction) of
`professional_godot_game_programme.md`, priority P2, after Stage 57.
