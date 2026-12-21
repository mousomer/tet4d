# Tet4D Godot Front End

This Godot 4.7.2 project is Tet4D's current bounded 2D/3D/4D
professional-core product shell.

It currently supports:

- `Live Plain 2D`
- `Live Plain 3D`
- `Live Plain 4D`
- `Replay Demos` for exported gameplay, topology, and endgame traces, in the
  Designer product only (`Advanced / Diagnostics`)
- `Design Laboratory` for deterministic scenario/style evaluation, capture,
  scored records, and proposal export

Python remains reference authority for inherited, untransferred semantics and
retains the Topology Playground and later simulation/tooling surfaces. The
professional core does not require feature parity with those separate tools.

## Quick Start

From the repo root:

```bash
git submodule update --init --recursive
./scripts/build_godot_tet4d_core.sh
GODOT_BIN=/path/to/Godot
"$GODOT_BIN" --path godot/Tet4D.Godot res://scenes/game_bootstrap.tscn
```

That launches the game product. The project's default main scene is the
Designer shell (main menu, Design Laboratory, Presentation Designer); launch it
explicitly with `res://scenes/designer_bootstrap.tscn`.

During live play, open **Designer** to edit the same cockpit as Game.
Drag the **CURRENT DESIGN** heading to move the floating editor, or choose
**Dock** to reserve space on wide screens. **Arrange** enables the movable
cockpit frames. **Compact** releases the gameplay keys. Choose **Play** or
press **F8** to hide all tools and play. Press **F8** again to restore them.

The executable must report
`4.7.2.stable.official.ed1daf0bf`. Official Linux and macOS archive URLs,
SHA-256 checksums, and executable paths are pinned in
`config/project/policy_pack.json`.

### P4 live 4D prototype

Launch the game product from the repository root:

```bash
godot --path godot/Tet4D.Godot res://scenes/game_bootstrap.tscn -- --p4-prototype
```

Choose **Play · 4D**, dismiss the onboarding guide if shown, then press
**Start**. The **4D View** picker starts on **W slices**. Choose **Tesseract**
or **3D projection**, or cycle with F6. Hover a cell to list every
contribution along that sightline, including occluded cells, with its
exact slice, role, and zero-based local coordinates in the current basis. F7/F8 steps
through occupied cells independently of the pointer. F9 returns to
pointer inspection. Use the slice picker or Alt+F7/F8 to isolate cells
by slice. Choose **All slices** to restore them. Gravity and normal play
continue during inspection.

Add `--p4-overlap-drill` after `--p4-prototype` to open at Ready on a
fixed-seed 4D board with an overlapping stack built by legal native
moves. Confirm the occupied slice labels in W slices, then inspect the
same stack in each candidate while the next piece falls.
Repeat with a ghost or active cell on the same sightline. Check the full
list, then isolate each contributing slice in turn. The
[P4 plan](../../docs/plans/graphical_language_adoption.md#p42--playtest-and-decide-per-view)
defines the timed comparison and failure criteria.

Canonical headless verification:

```bash
GODOT_BIN=/path/to/Godot ./scripts/verify_godot_4_7.sh
```

That command checks the exact engine and godot-cpp pins, extension API
compatibility, isolated import, all scripts/scenes/resources, the complete
Godot suite, GDExtension load, and bounded startup. Upgrade proposals must pin
an official stable patch and checksums, audit the official migration guide,
advance godot-cpp to a matching immutable API commit, perform a clean native
rebuild, and update the migration record and CI together.

Rendered panel acceptance uses a real window and records requested versus
observed client sizes, screenshots, geometry findings, and actual fullscreen
transitions. Run against a disposable project/user-data copy for clean defaults:

```bash
/path/to/Godot --path godot/Tet4D.Godot --script tests/run_panel_responsive_acceptance.gd -- capture_dir=/tmp/tet4d-panel-captures fullscreen
```

The default matrix is 1512×982, 1440×900, 1280×720, 1024×640 and 800×500 at
standard and maximum UI scale, including 2D/3D/4D setup, menus, editors, helper
panels and dialogs. `size=800x500 scale=extra_large` narrows diagnosis; omit both
for acceptance. Without capture/fullscreen arguments the same geometry runner
also runs headless. Inspect the PNGs as well as `observations.json`; geometry
alone cannot establish text contrast or visual usability.

## Design Laboratory

Open `Design Laboratory` from the main menu (or press `L` while the main menu
owns input). Choose one of the fixed-seed live, replay, or sphere-like 4D
scenarios and two shipped or user presets. `Start comparison` freezes both
preset snapshots and the non-style scenario identity; A/B switching then
fails closed if gameplay, basis, camera, trace/frame, or canonical setup drifts.
Blind labels, paired PNG capture, ordinal evaluation, free-form notes, and
proposal nomination all preserve exact preset provenance. Shipped presets are
read-only; `Duplicate / Edit` creates a user candidate and opens it directly
in the existing live Presentation Designer.

Evaluations, captures, and proposal bundles are written below
`user://design_lab`. A proposal contains `preset.json`,
`comparison_summary.json`, and `DESIGN_PROPOSAL.md`; exporting a proposal does
not mutate production defaults. See
`docs/plans/design_evaluation_laboratory_acceptance.md` for the comparative
acceptance workflow.

## Release Export

The current supported product artifact is a macOS 13+ Universal 2 app and ZIP.
Install the exact matching Godot 4.7.2 export templates, then run from the
repository root:

```bash
GODOT_BIN=/path/to/Godot packaging/godot/build_macos.sh
```

The checked-in export preset selects the universal release GDExtension,
excludes the test tree, uses bundle identifier `io.github.mousomer.tet4d`, and
uses the repository's `0.9.0` candidate version. See
`docs/RELEASE_INSTALLERS.md` for artifact inspection, outside-tree launch,
platform limits, and the retained legacy Python installer path.

The standalone Windows x86-64 laboratory candidate is a three-file portable
ZIP. With the exact editor and matching official templates installed:

```bash
GODOT_BIN=/path/to/Godot \
GODOT_TEMPLATE_ROOT=/path/to/Godot-4.7.2-templates \
packaging/godot/build_windows.sh
```

The script emits
`artifacts/godot/windows/Tet4D-Designer-0.9.0-windows-x86_64.zip` and performs
structural validation. Direct clean-machine Windows runtime acceptance remains
separate and pending until recorded.

The same Design Laboratory also targets Android tablets and iPadOS, both for
landscape use with a physical keyboard. Neither is a separate touch-first
implementation: the catalogue, scenarios, A/B model, evaluation schema, and
nomination bundle are the Windows ones, and platform appears in an exported
bundle only as provenance.

```bash
packaging/godot/build_android.sh --configuration-only
packaging/godot/build_ipados.sh --configuration-only
```

Both `--configuration-only` modes need nothing beyond the pinned editor and its
export templates, so they run on any host. The iPad output is explicitly
configuration evidence with a reduced native descriptor, not a release
payload. Dropping the flag builds the real artifact and needs the full platform
toolchain: a Java SDK, the Android SDK, and the NDK for Android; full Xcode for
iPadOS. See `docs/RELEASE_INSTALLERS.md`.

## What The Shell Does

- Presents the main menu, secondary advanced/diagnostics routes, replay browser,
  viewer, controls, and settings.
- Routes accepted plain live-mode inputs to the native bridge.
- Opens a mode-specific New Game setup flow with curated board, piece-set,
  randomness, seed, and starting-speed choices.
- Renders replay snapshots and live-session snapshots.
- Exposes controls/help and a demo/limitations summary for first-time users.
- Saves supported presentation preferences from the Settings screen and restores them at startup.

## Game Setup

Game-start configuration is gameplay setup, not shell settings. Choosing Play
2D, Play 3D, or Play 4D opens a setup screen with exact curated board
dimensions, production piece sets, Fixed Seed or True Random, a validated
decimal seed, and starting speed 1–10. Start Game constructs one strict native
bounded session from that canonical setup.

Restart Game keeps the same board, piece set, random mode, effective seed, and
starting speed, reproducing the initial piece sequence and restoring the
default Live-4D presentation. Reset View restores only basis, shared slice
orientation, and fitted framing/projection; Fit View changes framing only.
True Random still
captures and displays an effective seed; New Random Game is shown only for that
mode and requests a new effective seed without changing the other setup
choices. Change Setup exits live play before another session is constructed.

The last validated setup per mode is stored separately in
`user://game_setup.json` using schema version 4. Existing schema versions 1–3
migrate safely. Missing, malformed, future, or invalid
mode entries fall back independently. The file stores the user's fixed seed,
not active/effective runtime seed or board state, score, pieces, cells, pause,
or game-over state. It also excludes basis, slice-local yaw/pitch, framing,
projection, fit, and reflection state, and it never writes
`user://shell_settings.json`.

Production piece sets currently exposed are Classic Tetrominoes in 2D; True 3D
and Embedded 2D in 3D; and True 4D (5-cell), Embedded 3D, and Embedded 2D in
4D. Random-shape generators, debug rectangles, and the 6/7/8-cell 4D catalogs
remain deferred until they have native production and parity coverage.

The Wide W 4D preset uses an adaptive matrix of projected layer boards. Every
current basis-derived layer is represented, all active-piece layers receive
stronger outlines, and Fit View frames the complete matrix. Exact `XW`, `ZW`,
and `ZX` 90-degree view rotations change presentation basis without changing
gameplay. Left drag changes shared slice orientation, right drag pans framing,
and the wheel zooms. Normal Live-4D gameplay exposes no roll control.

## Shell Settings

The checked-in shell settings registry defines supported preferences and their
defaults. Validated user choices are saved as versioned JSON in Godot's writable
user-data directory at `user://shell_settings.json`; no repository or Python
configuration file is changed.

Schema version 3 retains the Stage 51 Windowed/Fullscreen, remembered safe
window size, bounded UI scale, HUD density, board detail, camera sensitivity,
and vertical camera inversion settings, and adds High Contrast, Reduced
Motion, and Show Help and Control Hints. High Contrast composes with
Diagnostic, Instrument (`plain`), and Vector Arcade rather than replacing
theme identity.
Reduced Motion changes presentation smoothing and decorative emphasis only;
it does not change gameplay or replay timing. Instrument (`plain`) is the
calm, board-first default; Diagnostic and Vector Arcade remain selectable for
inspection and a more energetic presentation respectively.

Existing schema-version-1 and schema-version-2 shell settings migrate valid
preferences in memory while new fields use defaults. The legacy keyboard-hint
preference migrates to Show Help and Control Hints. Missing, malformed, future,
unknown, or invalid values recover safely and independently where possible.
`Reset Display Settings` remains display-only. `Reset Accessibility Settings`
restores only High Contrast, Reduced Motion, and help hints. Both preserve
replay, guided-onboarding, and separate game-setup choices. Neither shell file
stores tutorial progress or gameplay state. Game setup remains exclusively in
`user://game_setup.json`.

Visible focus, keyboard reachability, input isolation, and non-colour essential
state cues are always-on invariants rather than preferences. Key rebinding,
controller/touch support, screen-reader integration, speech/audio
accessibility, arbitrary colour settings, and topology remain deferred.

## Boundaries

- Python remains reference authority for inherited, untransferred semantics.
- Godot is the current bounded professional-core product shell.
- Native C++ powers accepted plain live sessions plus geometry/query helpers.
- This shell does not own gameplay-rule authority, topology-rule authority, or replay-schema authority.

## Notes

- `Advanced / Diagnostics -> Replay Demos` retains the trace-inspection surface
  in the Designer product. The game product (`game_bootstrap.tscn`) hides the
  card, its How to Play entry and its About copy; recorded traces and the
  deterministic parity checks are unchanged.
- `Live Plain 2D` is the easiest first play mode.
- `Live Plain 3D` and `Live Plain 4D` are accepted playable shells, but they are still plain bounded modes rather than the full topology toolchain.
- Bundle assets under `res://assets/tet4d_bundle/` are copied inputs, not semantic authority.

### Configure a running game in Designer

Open Designer and use the **All tools** selector to choose Cockpit,
Appearance, Camera, Gameplay or Presets. All tools retains the original
style library, comparison tools and individual parameter resets. Use F8
to try a preview and return to it.

In Gameplay, choose **Edit gameplay**, change Game Setup and choose
**Keep draft**. Cancel discards the dialog edits. Only **Start new game**
replaces play. Undo and Redo cover live edits and accepted drafts. Reset
restores the configuration at opening or launch. An asterisk marks changes
from that baseline, even after saving a copy.

Presets saves named combinations in the local Designer user directory by
dimension. Loading previews appearance and stages gameplay. Use a fresh
name to keep another version. Existing presentation-only exports remain
available under All tools.
