# Keybindings RDS

Status: Active v0.9 (Godot Stage 54E-2d reconciled 2026-08-10; reviewed green)
Author: Omer + Codex  
Date: 2026-02-20  
Target Runtime: Python 3.11-3.14 + `pygame-ce`; Godot 4.7.2 product shell

## 1. Scope

Define keybinding requirements for all game dimensions and keyboard profiles:
1. 2D gameplay
2. 3D gameplay + camera/view
3. 4D gameplay + view
4. Shared in-app keybinding editor with local save/load
5. Dedicated keybindings setup menu and conflict-safe action routing

Implementation references:
1. `config/keybindings/catalog.json`
2. `config/keybindings/defaults.json`
3. `src/tet4d/ui/pygame/keybindings.py`
4. `src/tet4d/engine/runtime/keybinding_store.py`
5. `src/tet4d/ui/pygame/menu/menu_keybinding_shortcuts.py`
6. `keybindings/2d.json`
7. `keybindings/3d.json`
8. `keybindings/4d.json`

### 1.1 Runtime scope

Sections 2–5 describe the inherited Python/Pygame profile, editor, and
configuration system unless a paragraph explicitly names Godot. They do not
define Godot `InputMap` defaults. The Godot product shell currently owns a
separate fixed semantic action contract in
`godot/Tet4D.Godot/scripts/input/live_input_contract.gd`; a unified remapping
schema remains Stage 54G scope. Help and runtime registration within each
runtime must still consume that runtime's one action authority.

## 2. Keyboard Type Profiles

### 2.1 Profile model

1. Supported profiles:
2. `small` (default, compact keyboards)
3. `full` (numpad-first mappings)
4. `macbook` (no function-key dependency; no keypad dependency in planned defaults)
5. `tiny` (no-arrow gameplay defaults; no-keypad 4D camera fallback)
6. Selection mechanism: env var `TETRIS_KEY_PROFILE=small|full|macbook|tiny`
7. No automatic keyboard hardware detection is currently implemented.

### 2.2 Precedence and defaults

1. Runtime loads bindings from JSON files when available.
2. Profile defaults are used when JSON files do not exist or are invalid and regenerated.
3. Practical precedence:
4. Existing JSON file > profile defaults
5. Profile defaults > hardcoded fallback

### 2.3 Authoritative structure contract

1. `config/keybindings/catalog.json` is the single structural source of truth for:
2. action ids
3. group labels/descriptions
4. editor scope order, scope-section menu copy, and gameplay bucket labels
5. helper/control panel membership and ordering
6. help live-key group headings/order
7. `config/keybindings/defaults.json` is the single shipped-defaults source of truth for built-in presets.
8. User profile files under `keybindings/` and `keybindings/profiles/` store mutable current bindings and overrides.
9. In frozen installs, shipped built-in binding files stay under the bundled read-only `keybindings/` root while profile directories under `keybindings/profiles/` resolve under the writable per-user data root.
10. Reset-to-defaults restores from preserved built-in defaults; it must not derive defaults from UI code.
11. Gameplay, camera/view, topology playground, tutorials, help, controls reference, and the keybinding editor must all read the same resolved live action->keys map after preset load plus user overrides.
12. Help/control/editor surfaces may format or filter the live bindings for context, but must not maintain independent binding structure ownership outside the catalog.
13. `catalog.json`, `defaults.json`, and persisted profile payloads must validate against the same action/group/dimension contract before runtime use.
14. Built-in profiles in `config/keybindings/defaults.json` must be complete for all required actions in their declared groups/dimensions.
15. Persisted custom profiles may remain partial override payloads, but malformed or unsupported-schema payloads must fail cleanly.
16. The key-token parser must accept every key-name form the runtime serializer writes back to disk, including keypad token names.
17. Built-in shipped profile files may self-heal when stale or invalid against the current defaults contract, but invalid custom profile files must report failure rather than being silently overwritten.

### 2.4 Direct config editing workflow

1. Edit `config/keybindings/catalog.json` for structural metadata:
2. action ids
3. group ownership
4. dimension applicability
5. labels/descriptions
6. menu/helper grouping and section copy
7. Edit `config/keybindings/defaults.json` for shipped built-in key assignments only.
8. Do not use Python as a second structural source of truth for keybinding menu sections, helper grouping, or action metadata.
9. Direct-edit workflow reference: `docs/KEYBINDINGS_EDITING.md`.
10. Focused contract check: `./scripts/check_keybinding_contract.sh`.

## 3. Shared System Keys (all dimensions)

1. `Esc`-> quit
2. `P`or`F10`-> menu
3. `X`-> restart
4. `C`-> toggle grid
5. `F1`(or `Tab` on macbook/tiny profiles)-> help

## 4. Inherited Python/Pygame Key Sets By Dimension And Keyboard Type

### 4.1 2D gameplay

#### `small` profile

1. Move `x-`/`x+`:`A`or`Left`/`D`or`Right`
2. Explorer-only `move_up`/`move_down`:`Up`or`PageUp`/`Down`or`PageDown`
3. Soft drop: `S`or`Down`
4. Hard drop: `Space`
5. Rotate `x-y -`/`x-y +`:`R`/`T`

#### `full` profile

1. Move `x-`/`x+`:`A`or`Left`or`Numpad4`/`D`or`Right`or`Numpad6`
2. Exploration vertical `y-`/`y+`:`Up`or`PageUp`or`Numpad1`/`Down`or`PageDown`or`Numpad3`
3. Soft drop: `S`or`Down`or`Numpad5`
4. Hard drop: `Space`or`Numpad0`
5. Rotate `x-y -`/`x-y +`:`R`/`T`

#### 2D ND-key blocking requirement

1. 2D mode must ignore ND-only keys (`Q/E/W/F/G/V/B/Y/U/H/J/N/M`, number-row camera keys, and 4D-only view keys).

### 4.2 3D gameplay

#### `small` profile

1. Move `x-`/`x+`:`A`or`Left`/`D`or`Right`
2. Move `z-`/`z+`:`W`or`Up`/`S`or`Down`
3. Explorer-only `move_up`/`move_down`:`PageUp`/`PageDown`
4. Soft drop: `LShift`or`RShift`
5. Hard drop: `Space`
6. Rotate `x-y -`/`x-y +`:`R`/`T`
7. Rotate `x-z -`/`x-z +`:`F`/`G`
8. Rotate `y-z -`/`y-z +`:`V`/`B` Translation semantics:
1. `move_x_neg/move_x_pos`are viewer`left/right` intents.
2. `move_z_neg/move_z_pos`are viewer`away/closer` intents.
3. Runtime maps these intents to board axes based on current yaw.

#### `full` profile

1. Move `x-`/`x+`:`A`or`Left`or`Numpad4`/`D`or`Right`or`Numpad6`
2. Move `z-`/`z+`:`W`or`Up`or`Numpad8`/`S`or`Down`or`Numpad2`
3. Explorer-only `move_up`/`move_down`:`PageUp`or`Numpad1`/`PageDown`or`Numpad3`
4. Soft drop: `LShift`or`RShift`or`Numpad5`
5. Hard drop: `Space`or`Numpad0`
6. Rotate `x-y -`/`x-y +`:`R`/`T`
7. Rotate `x-z -`/`x-z +`:`F`/`G`
8. Rotate `y-z -`/`y-z +`:`V`/`B`

#### 3D camera group (profile-independent default)

1. Yaw fine `-`/`+`:`1`/`2`
2. Yaw `-`/`+`:`3`/`4`
3. Pitch `-`/`+`:`5`/`6`
4. Zoom out / in: `7`/`8`
5. Cycle projection: `9`
6. Reset camera: `0`

### 4.3 4D gameplay

#### `small` profile

1. Move `x-`/`x+`:`A`or`Left`/`D`or`Right`
2. Move `z-`/`z+`:`W`or`Up`/`S`or`Down`
3. Move `w-`/`w+`:`Q`/`E`
4. Explorer-only `move_up`/`move_down`:`PageUp`/`PageDown`
5. Soft drop: `LShift`or`RShift`
6. Hard drop: `Space`
7. Rotate `x-y -`/`x-y +`:`R`/`T`
8. Rotate `x-z -`/`x-z +`:`F`/`G`
9. Rotate `y-z -`/`y-z +`:`V`/`B`
10. Rotate `x-w -`/`x-w +`:`Y`/`U`
11. Rotate `y-w -`/`y-w +`:`H`/`J`
12. Rotate `z-w -`/`z-w +`:`N`/`M` Translation semantics:
1. `move_x_neg/move_x_pos`are viewer`left/right` intents.
2. `move_z_neg/move_z_pos`are viewer`away/closer` intents.
3. Runtime remaps `x/z` intents by current yaw.
4. Runtime remaps `move_w_neg/move_w_pos` to the currently displayed layer axis in 4D view decomposition (identity=`w`, `xw` view=`x`, `zw` view=`z`).

#### `full` profile

1. Move `x-`/`x+`:`A`or`Left`or`Numpad4`/`D`or`Right`or`Numpad6`
2. Move `z-`/`z+`:`W`or`Up`or`Numpad8`/`S`or`Down`or`Numpad2`
3. Move `w-`/`w+`:`Q`or`Numpad /`/`E`or`Numpad *`
4. Explorer-only `move_up`/`move_down`:`PageUp`or`Numpad1`/`PageDown`or`Numpad3`
5. Soft drop: `LShift`or`RShift`or`Numpad5`
6. Hard drop: `Space`or`Numpad0`
7. Rotate `x-y -`/`x-y +`:`R`/`T`
8. Rotate `x-z -`/`x-z +`:`F`/`G`
9. Rotate `y-z -`/`y-z +`:`V`/`B`
10. Rotate `x-w -`/`x-w +`:`Y`/`U`
11. Rotate `y-w -`/`y-w +`:`H`/`J`
12. Rotate `z-w -`/`z-w +`:`N`/`M`

#### 4D exact camera-rotation group (profile-independent default)

1. Exact XZ view `-/+`: `1`/`2` (`view_zx_*` remains the stable internal action family).
2. Exact XW view `-/+`: `3`/`4`.
3. Exact ZW view `-/+`: `5`/`6`.
4. Continuous orientation: yaw `O`/`L`, pitch `I`/`K`; it is distinct from exact basis rotation.
5. Zoom out / in: `7`/`8`; cycle projection: `9`; reset view: `0`.
6. The left key in every exact pair is negative/CCW and the right key is positive/CW.
7. Conflict policy: gameplay rotations always keep priority over camera actions unless explicitly rebound by the user.

#### 4.3.1 `macbook` profile (no function keys)
1. 4D gameplay uses the same compact movement cluster as `small`, including `Q/E` for `w` translation.
2. 4D exact view XZ/XW/ZW uses the contiguous `1-6` family.
3. Continuous yaw/pitch uses `O/L` and `I/K`; zoom/cycle/reset retain `7-0`.
5. Help key default: `Tab`.

#### 4.3.2 `macbook` no-keypad fallback (implemented, `BKL-P1-005`)
1. Keep exact basis rotation on top-row digits `1-6` and recovery/framing at `7-0`.
2. Continuous orientation uses `O/L` and `I/K`; optional fine yaw remains `-`/`=`.
3. Conflict rule remains unchanged: gameplay keys keep priority over camera bindings.

### 4.4 Godot Live-4D product-shell controls

These fixed bindings apply only to normal Godot Live-4D gameplay:

1. Piece movement: `A/D` (or Left/Right) for visible Left/Right, `W/S` (or
   Up/Down) for Forward/Back, `Q/E` for the signed current slice axis.
2. Drop/session: `Shift` Soft Drop (`Ctrl` is an undisplayed compatibility
   binding; Stage 56H-R2.3), `Space` Hard Drop, `P` Pause, `Backspace`
   Restart Game, `Esc` Main Menu.
3. Piece rotation: `R/T` XY, `F/G` XZ, `V/B` YZ, `Y/U` XW, `H/J` YW, and
   `N/M` ZW.
4. Exact 90-degree presentation basis: `1/2` XZ, `3/4` XW, `5/6` ZW, and
   `0` Reset View. Reset View restores `B + L + V/P`; it is not Restart Game.
5. Shared slice orientation `L`: `O/L` yaw and `I/K` pitch, plus left drag.
   `O` increases `L.local_yaw` and `L` decreases it; `I` decreases
   `L.local_pitch` and `K` increases it (§4.5 item 17). Neither pair turns the outer camera
   rig. Both shells render 4D content through the same world frame and compose
   orientation identically as active `+yaw` about `+Y` then `+pitch` about
   `+X`. The Pygame 4D camera bindings place `yaw_pos` on `L`, `yaw_neg` on `O`,
   `pitch_pos` on `I`, and `pitch_neg` on `K`; Godot's keys now move both
   angles the other way, so that 4D turns on screen as Godot 3D does.
6. Framing `V/P`: `-/=/+` and wheel zoom, right-drag pan, and double-click or
   the visible Fit View button. Fit View completes any pending requested outer
   orbit, then fits without changing orientation targets, `B`, or `L`; `F/G`
   remain the Live-4D XZ piece-rotation pair.
7. Normal Live-4D gameplay registers no roll action. Generic low-level roll is
   reserved for non-gameplay free-inspection/Explorer consumers.
8. Exact `B`, continuous yaw/pitch `L`, anchors/layout, focus/pan, zoom,
   projection, fit, and reflection are ephemeral presentation state and are
   not keybinding-profile, setup, native-state, snapshot/hash, or replay data.

### 4.5 Godot product shell: one key, one meaning (Stage 56H)

Owner decision at the Stage 56H playtest: a key means the same thing in every
dimension and in the Explorer.

1. `R`/`T` rotate XY in 2D, 3D and 4D. In 2D, `R` turns counter-clockwise and
   `T` clockwise (negative/positive, as the 4D legend reads "Left: CCW · Right:
   CW").
2. `Shift` soft-drops in 2D, 3D and 4D (`Ctrl` stays an undisplayed
   compatibility binding). `Space` hard-drops, `C` holds, `P` pauses and
   `Backspace` restarts in every mode.
3. Double-click fits the view (framing only) in 3D and 4D; in 2D it is a full
   Reset View back to the flat canonical view, like `0` (round 2). `F` is the
   3D/4D XZ rotation, so it does nothing in 2D.
4. 2D has no Z axis, so `W`/`Up` also rotate clockwise and `S`/`Down`
   counter-clockwise there (owner, round 2, reversing round 1's removal); in
   3D/4D they move along Z. The 2D Explorer uses the same rotation keys
   (unified controls K3). `Z`/`X` move along Y in the Explorer, so neither
   acts in 2D gameplay. 2D XY turns are fixed to the board in both modes, while
   `A`/`D` stay view-relative.
5. `P` is Pause only; the Explorer replaces its piece with bare `Enter`. `Space`
   and `C` there only report that Hard Drop and Hold are unavailable, so a Play
   habit cannot discard the object. `F1` opens the Help card of the current
   board in every mode, and `F1` or `Esc` returns. `H` no longer toggles hints;
   in 2D/3D it explains the change once, and in 4D it stays YW rotation.
6. `tests/test_consistent_keys.gd` enforces these meanings through the runtime
   InputMap.
7. 4D view turns: Play turns the three planes without Y on `1`–`6`; the Y
   planes (XY, YZ, YW) are Explore-only on `Option+1`–`6`, because in Play they
   would tilt gravity (owner, round 2). Help lists all six planes for Explore 4D
   and names the Explore-only turns on the Play 4D card.
8. `7` / `8` make locked cells more / less see-through (locked-cell opacity,
   one 5% registry step per press, held keys repeat) in 2D, 3D and 4D play,
   also while paused. They are presentation only and bound nowhere else; the
   Godot shell zooms on `-`/`=`, unlike the inherited Pygame 4D `7`/`8` zoom
   in section 4.3. See `RDS_MENU_STRUCTURE.md`, "In-game locked-cell opacity".
9. The 2D camera uses the 3D and 4D keys (unified controls K4): `O`/`L` yaw,
   `I`/`K` pitch, `-`/`=` zoom. With `Alt` (Option) the same four letters turn
   exactly 90°, `Alt+0` shows the Front, `Alt+9` the Back, and `Alt+arrows` pan.
   Pan also works in Explore 3D. Holding a yaw, pitch, zoom or pan key keeps
   moving the view, in every mode; 90° steps, faces and exact turns act once per
   press. `config/camera_tuning.json` (`pan`, `hold`) owns the speeds.
10. Holding Backtick inspects in Play and Explore in every dimension; releasing
   it restores the exact view. Play goes on meanwhile, and a restart keeps the
   view from before the inspection. In Explore the object, its board and target
   cannot be changed until the key is released; choosing Play or another
   dimension leaves the board and ends the inspection.
11. Explore 2D turns XY on `Alt+1`/`2`. Explore 3D turns XZ on `1`/`2`, XY on
   `Alt+1`/`2` and YZ on `Alt+3`/`4`, the keys these planes have in Explore 4D.
   After a turn, A/D, Z/X and W/S follow the axes as shown, one axis each.
   Play 3D turns XZ on `1`/`2` as well (owner, 2026-12-25); the planes with Y
   stay out of Play, because they would turn the direction pieces fall in.
   Play 3D/4D pan keys and Explore 4D pan keys are not implemented.
12. Explore 3D and 4D pitch has no limit (unified controls K5): the board goes
   over the top and upside down, as in 2D. `Alt+O`/`L`/`I`/`K` turn 90° there
   too, `Alt+0` is Plan (straight down) and `Alt+9` Bottom (straight up), always
   at the same yaw. Explore 4D tilts about the screen's own right axis so both
   are exact. Item 16 covers Play 3D and 4D.
13. Pitch never changes what a movement key does. The cues are measured from the
   drawn board instead: legend arrows follow the real move, a crossed circle
   marks a move straight away from the viewer and a dotted one toward them, and the status names Upright,
   Inverted, Plan or Bottom, where down points, and when `W` comes closer. In 4D
   the status is one line along the top, because the slices fill the sides.
14. Settings opened from Explore saves and recalls Explore's own preferred view
   (`preferred_view_explore_<n>d.json`, version 2). Play never reads it.
15. Explore's movement keys follow the view or the board (unified controls K6a).
   View is the default. Board keeps `A`/`D`, `Z`/`X`, `W`/`S` and `Q`/`E` on the
   board's own X, Y, Z and W, however it is turned; piece turns still follow the
   view. The choice is made with the View and Board buttons beside MOVE and has
   no key of its own. It is saved for every Explore dimension once made, apart
   from Play's translation setting, and a missing or damaged record means View.
16. Play 3D and 4D tilt without limits (owner, 2026-12-25; the K6b trial and
   its `--play-tilt-trial` flag are gone). `Alt+I`/`K` turn 90° and `Alt+0`/`9`
   are Plan and Bottom, with the cues of item 13 and buttons in VIEW. Tilt Lock
   (`camera.keep_upright`, Settings, Camera & 4D, off by default) restores the
   pitch limits and removes those keys and buttons; it applies at once, brings a
   tilted board back upright and never affects Explore. Views saved without the
   lock (`preferred_view_free_<n>d.json`, version 2) stay apart from those saved
   with it (`preferred_view_<n>d.json`, version 1).
17. `I` raises the view and `K` lowers it on every 3D and 4D board, in Play and
   Explore; dragging up or down and `Alt+I`/`K` follow them. `O` turns the
   board's front left and `L` right; it follows a sideways drag. 4D turns the slices, not the camera, so
   its stored pitch moves the other way. Top, Iso and
   Opposite Iso look down on the board in both.

## 5. Load, Change, Save Workflow

### 5.1 Startup load behavior

1. Each frontend calls `initialize_keybinding_files()` at startup.
2. For each dimension file:
3. If file exists and parses, it is loaded into in-memory binding maps.
4. If file missing or invalid, defaults are written to disk for that dimension.

### 5.2 Main vs gameplay menu parity (required)

Both menu contexts must expose the same keybinding profile actions:
1. Main/setup menu: load profile, save profile, rebind controls, reset profile to defaults.
2. In-game pause menu: load profile, save profile, rebind controls, reset profile to defaults.
3. Behavior and confirmation UX must be equivalent in both contexts.

Godot shell scenes that own runtime-created `InputMap` actions must register
their complete action set synchronously during scene readiness. Deferred UI,
renderer, bundle, or native initialization must not leave an interval in which
an input callback can query an undeclared action.

### 5.3 Load and save from menu

1. Menu shortcut `L`-> load selected profile for current dimension.
2. Menu shortcut `S`-> save selected profile for current dimension.
3. Menu status line must display success/error message.

### 5.4 Changing/redefining bindings

1. User must be able to redefine controls in-app (interactive rebind mode).
2. Rebind flow:
3. Select action (for example `move_x_neg`).
4. Press new key.
5. Resolve conflicts (replace/swap/cancel).
6. Save to selected profile.
7. Rebind mode must be available from both main/setup and pause menus.

### 5.5 Keybinding editor menu requirements

1. The editor must be reachable from:
2. Setup menu (`Controls`->`Edit Keybindings`)
3. Pause menu (`Keybindings`)
4. The editor must list bindable actions grouped as:
5. `General / System`
6. `Gameplay / Translation`
7. `Gameplay / Rotation`
8. `Camera / View` (3D/4D only)
8. Each row must show action name plus currently assigned keys.
9. Footer hints must expose: `Rebind`,`Clear`,`Load`,`Save`,`Save As`,`Reset`.
10. Failed operations (invalid file, duplicate profile, write error) must show non-blocking error text.
11. Editor must show conflict strategy (`replace`,`swap`,`cancel`) and let user cycle it.

### 5.6 Non-default profile support

1. Profiles are not limited to `small`and`full`; user-defined names are required.
2. Required operations:
3. Create profile (clone from current/built-in)
4. Rename profile
5. Delete profile (except protected built-ins)
6. Select active profile
7. Save/load per profile and per dimension
8. Built-in profiles (`small`,`full`) remain available as defaults and reset baselines.

### 5.7 Local save/load policy

1. Save/load operations are local filesystem operations only (no network/cloud dependency) and are owned by runtime storage helpers, not UI menus.
2. Default save target for the active profile is:
3. `keybindings/profiles/<profile>/<dimension>.json`
4. `Save As` must allow writing to a new local profile folder name.
5. `Load` must read the selected local profile file for the current dimension.
6. Invalid/missing files must not crash; loader falls back to defaults and reports status.

### 5.8 Dedicated keybindings setup menu

1. Launcher `Settings -> Keyboard Bindings` must open the keybindings/input-configuration surface.
2. Pause menu must include a direct `Keybindings` entry that opens the same keybindings surface.
3. Controls reference/help content must stay separate from controls settings; reference belongs under launcher `Tutorials` / help surfaces, not under keybinding setup.
4. User can test bindings in a lightweight input-preview subpanel before leaving menu.
5. Keybinding scope list must present `General` separately from dimension-specific scopes (`2D`,`3D`,`4D`).
6. `General` scope is for shared/system actions and should not be merged into a combined "all bindings" default view.
7. The keybindings editor is a menu-family surface and should use the same primary menu typography as launcher/settings/pause for normal rows, keeping any smaller `panel_font` use limited to dense helper/reference panels only.

### 5.9 Default conflict policy for shipped layouts

1. Shipped defaults must avoid startup collisions between gameplay and system actions.
2. If a new default gameplay layout introduces overlap with system keys, system defaults must be reassigned in the same change.
3. User-defined rebind conflicts are still resolved by the runtime conflict strategy (`replace/swap/cancel`).

## 6. JSON/Profile Storage Requirements

### 6.1 File locations

1. Built-in/default compatibility files:
2. `keybindings/2d.json`
3. `keybindings/3d.json`
4. `keybindings/4d.json`
5. Profile-specific files (required for non-default profiles):
6. `keybindings/profiles/<profile>/2d.json`
7. `keybindings/profiles/<profile>/3d.json`
8. `keybindings/profiles/<profile>/4d.json`

### 6.2 Canonical shape

```json
{
  "dimension": 4,
  "profile": "small",
  "bindings": {
    "game": {
      "move_x_neg": ["left"],
      "move_x_pos": ["right"]
    },
    "camera": {
      "view_xw_neg": ["1"],
      "view_xw_pos": ["2"],
      "yaw_neg": ["5"],
      "yaw_pos": ["6"]
    }
  }
}
```

### 6.3 Group requirements by dimension

1. 2D runtime groups: `game`,`system`
2. 3D runtime groups: `game`,`camera`,`system`
3. 4D runtime groups: `game`,`camera`,`system`
4. UI presentation requirement: `game` must be split into `Gameplay / Translation` and `Gameplay / Rotation`.

### 6.4 Compatibility requirement

1. 2D loader must accept both canonical grouped format and legacy flat game-action format under `bindings`.
2. Legacy default files must keep loading even when profile storage is introduced.
3. Legacy `slice` groups/actions in old 3D/4D profile JSON files are ignored on load and removed on next save.
4. Camera defaults are numeric-key based; macbook profile must provide a no-keypad fallback for all camera actions.

### 6.5 Storage validation requirements

1. JSON writes should be atomic (`temp file`then`replace`) to avoid partial files.
2. Unknown actions in loaded JSON should be ignored with warning status, not crash.
3. Missing required actions should inherit defaults for those actions only.
4. Action maps must enforce no hidden gameplay/view collisions for active key profile.

## 7. Change Safety Rules

1. Keep keybindings external; do not hardcode per-mode keys in frontend loops.
2. After load/save, rebuild panel control lines to match runtime state.
3. Keybinding updates must preserve system actions and menu discoverability.
4. Profile changes must not break existing JSON files created in prior runs.
5. Gameplay actions must not be shadowed by camera/view actions in the same mode.

## 8. Testing Instructions

Minimum checks after keybinding changes:

```bash
ruff check .
pytest -q
```Manual checks:
1. Delete one keybinding file and confirm regeneration on startup.
2. Edit a key in JSON, press `L` in setup menu, and verify behavior in game.
3. Press `S` in setup menu and confirm JSON is updated.
4. Verify 2D ignores ND-only keys.
5. Rebind one action from setup menu and one from pause menu; verify parity.
6. Trigger a key conflict and verify conflict-resolution flow.
7. Save profile locally, restart app, load profile, and verify key behavior persists.
8. In 4D, verify `V/B` (`rotate_zw`) repeatedly work and are not consumed by camera/system keys.
9. In Godot Live 4D, verify `view_xw/*`, `view_zw/*`, and `view_zx/*` change only the exact
   slice-presentation basis: canonical gameplay state and camera state remain
   unchanged. Legacy Pygame view adapters retain their owner-specific behavior.

## 9. Acceptance Criteria

1. All dimensions can load/save keybindings without crash.
2. Small, full, macbook, and tiny profile defaults are documented and reproducible.
3. User can create and use non-default profiles, redefine keys, and persist them.
4. Main/setup and in-game pause sections provide the same keybinding profile actions.
5. JSON schema and group handling are explicit and consistent with code.
6. Tests pass and menu feedback is visible for load/save/rebind/reset actions.
7. Keybinding editor supports local save/load and conflict-safe rebinding.
8. The shipped negative-left / positive-right rotation ladder (`RT`,`FG`,`VB`,`YU`,`HJ`,`NM`) is conflict-free and reliable under key repeat.
9. 4D presentation-basis actions (`view_xw/*`,`view_zw/*`,`view_zx/*`) are bindable and
   conflict-safe with camera, movement, and piece-rotation actions.

## 11. Implementation Status (2026-02-18)

Implemented in code:
1. Dedicated keybinding setup screen added (`src/tet4d/ui/pygame/menu/keybindings_menu.py`).
2. Runtime action groups now include `system`for rebinding visibility alongside`game/camera`.
3. Keybinding editor/help presentation now splits gameplay actions into `Translation` + `Rotation` sections (no slice group).
4. Gameplay movement defaults now use one compact standard-first cluster across profiles (`A/D`, `W/S`, `Q/E` as dimension requires), with full-profile keypad aliases retained.
5. 3D and 4D camera defaults now share the same core number-row positions for yaw/pitch/zoom/cycle/reset, and 4D keeps an explicit reset on `0`.
6. Built-in rotation defaults now use the fixed negative-left / positive-right ladder:
7. `2D`: `R/T`,
8. `3D`: `R/T`,`F/G`,`V/B`,
9. `4D`: `R/T`,`F/G`,`V/B`,`Y/U`,`H/J`,`N/M`.
10. System defaults are deconflicted from the gameplay ladder (`P`/`F10` menu, `X` restart, `C` grid).
11. Rebind safety guard prevents camera actions from overriding gameplay/system keys.
12. Keybinding conflict and camera override behavior are covered by tests in `tests/unit/engine/test_keybindings.py`.
12. In-game pause menus (2D/3D/4D) now include keybinding entry and profile actions:
13. `Keybindings Setup`,`Profile Previous`,`Profile Next`,`Save Keybindings`,`Load Keybindings`.
14. Main keybindings section menu separates `General`from`2D/3D/4D` scopes for clearer navigation.

## 10. Implementation Plan (Keybindings)

1. Implement a shared keybinding editor model and renderer for setup/pause menus.
2. Add action-group metadata so each dimension can render only valid groups/actions.
3. Add rebind capture state with conflict resolution (`replace`,`swap`,`cancel`).
4. Add runtime-owned local profile IO helpers (`load`,`save`,`save_as`,`reset`) with atomic writes.
5. Add test coverage for editor-state transitions and profile file round-trips.
6. Completed:
7. profile actions now include `load/save/save as/reset/create/rename/delete` via keybindings setup + pause entrypoints.
8. reset actions now require confirmation.
9. In-game key helper layout is grouped into clear sections:
10. `Main`,`Translation`,`Rotation`,`Camera`,`View/Overlay` (mode/capability gated).
11. arrow-diagram key guides are available in Help UI for translation and rotation.

### 4.4 Explorer-only movement contract

The Godot practice Explorer owns independent `explorer_*` action IDs for
movement, object rotation, Retry, camera/view, Fit and Reset. One descriptor
drives dispatch and helper bindings; rebinding Live actions cannot change
Explorer, and Explorer rebinding cannot change ordinary Play. Godot installs
defaults at launch and supports process-local InputMap changes; it does not
load the legacy Python saved key profiles described elsewhere in this RDS.

Cockpit Phase 5 keys (Q2/Q3, landed 2026-11-15): Z/X move Y up/down in every
Explorer dimension through `explorer_move_y_neg/pos`, repeating while held; in
2D, `explorer_2d_rotate_xy_neg/pos` puts XY rotation on S/Down and W/Up (K3). PageUp/PageDown are retired
from Explorer. X/Z/W and piece rotations use
`explorer_move_<axis>_<sign>` and `explorer_rotate_<plane>_<sign>`; Retry is
`explorer_retry` on Backspace. Fit is `explorer_fit_view` on 9 in every
dimension, plus double-click; F no longer fits in 2D. The §4.1 profile lines
above describe the legacy Python profiles and are not read by Godot.
Q4 (3D view turns) is settled for Explore and Play by §4.5 item 11.

`explorer_replace_piece` uses bare Enter (P is Pause only, §4.5) to choose the next native catalogue piece in
practice. Enter, Space and Explorer movement and rotation bindings are claimed before GUI activation/navigation, except that a control showing keyboard focus owns Enter and Space, and a text field owns every key.
With Alt or Cmd held, only an exactly matching chord acts, and releasing the modifier first never turns a held chord into the plain key.
Shift combines with movement for soft drop; Play zooms in on `=` and keypad `+`, never on `Shift+=`, while Explore also accepts main-row `+`. Arrow keys move the piece even when a cockpit tab or control has focus; releases and OS echo cannot navigate menus. Modal UI retains input ownership. Other Explorer keyboard actions use the unified unhandled-input path. P retains its ordinary Pause behavior outside Explorer.
The unified VIEW helper/control panel exposes all six 4D view planes. Its
keycaps display current bindings and are clickable: Option (Alt)+1/2 selects
XY−/+, Option+3/4 selects YZ−/+, and Option+5/6 selects YW−/+ (keycaps ⌥1–⌥6).
Plain 1–6 retain XZ/XW/ZW. Explorer matches modifiers exactly, so one keypress
invokes one plane. Shift is not used for view turns because Shift is soft drop
in Live 3D/4D, and a Shift chord would also drop the piece (owner decision,
Stage 56H round 1, 2026-12-04). O/L yaw, I/K pitch, −/= zoom, 0 reset and [/] slice inspection share
the same helper/action descriptors; double-click and the Fit keycap fit the
view. These Explorer-only commands do not expand ordinary Play's Y-fixed
view contract. Piece controls remain secondary. These Y actions are consumed only in practice; they do
not become ordinary gameplay drop or traversal actions.

1. `move_up` and `move_down` are explorer-only traversal actions and are stored under the dedicated `explorer` keybinding group, not under normal gameplay translation.
2. Normal Game controls must not expose or dispatch `move_up`.
3. Explorer Mode help/control panels must show the bound `move_up` / `move_down` keys whenever exploration controls are active.

Explorer keyboard movement defaults to the shared camera-relative control frame
in 2D/3D/4D (View); absolute board-axis movement (Board) is chosen beside the
MOVE title (§4.5 item 15).
2D Explorer horizontal keyboard movement consumes that configured frame. From the rear view, relative Left/Right remain
screen-left/screen-right; native cellwise transport still receives board-axis
commands. Y keeps its existing gravity-axis convention.
