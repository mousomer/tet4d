# Stage 48 Godot Shell Settings Persistence

## Current post-Stage-54 state

The guarded writer is at schema 4. Schema 4 (2026-11-24) made `luminous` the
default theme, and graphical-language P3 retired the `plain` and `tron`
themes. A saved `theme.name` of `plain` or `tron`, from any schema, loads as
`luminous` and is reported in the store diagnostics. A saved `diagnostic` is
kept. The migration happens in memory; the file is rewritten at schema 4 on
the next save. The registry currently declares 26
presentation parameters: 24 `local_shell` values are serialized, while
`diagnostics.show_layout_bounds` and the quick-control
`display.grid_mode` are session-only. Additive registry keys do not require
a settings-envelope bump: supported schema-1/2/3/4 documents retain valid known
values and receive current defaults for absent keys.

The schema-1 `PresentationProfile` is an in-memory validated value object, not
a second persistence file. It is reconstructed from the shared store and may
be switched transiently without writing. `user://shell_settings.json` remains
the only presentation-preference document, and `user://game_setup.json`
remains the distinct gameplay/setup document.

Presentation configuration is non-gameplay state and cannot contribute to
deterministic session identity, native state, snapshots, traces, replay
identity, queue/RNG state, or gameplay hashes.

Status: implementation complete; interactive acceptance pending
Date: 2026-07-12

## Authority and scope

Stage 48 extends the Stage 29 registry foundation. Godot owns this user-value
layer because every included value affects shell presentation only. The
checked-in registry remains the declaration and default authority. Python
remains semantic authority for gameplay, topology, replay, parity, and
migration decisions; accepted native plain-session ownership is unchanged.

This stage adds no gameplay configuration, live-session persistence, topology
state, replay schema, Python configuration migration, native authority, or
packaging behavior.

## Bounded audit

The existing registry declares seven settings:

| Setting | Runtime owner | Stage 29 persistence | Stage 48 decision |
| --- | --- | --- | --- |
| `replay.playback_speed` | replay playback state | local shell | persist |
| `replay.loop_enabled` | replay playback state | local shell | persist |
| `display.show_w_labels` | replay renderer | local shell | persist |
| `display.projection_strength` | replay renderer | local shell | persist |
| `theme.name` | shell style manager | local shell | persist |
| `diagnostics.show_layout_bounds` | HUD diagnostics | session | exclude from disk |
| `controls_help.show_keyboard_hints` | HUD/help presentation | local shell | persist |

Stage 48 adds `interface.show_onboarding`, a persistent user preference that
enables or disables Stage 47 guidance without storing tutorial progress.

All existing settings already change through the generated Settings panel and
established replay/HUD/style owners. The Stage 29 `SettingsStore` writes an
unversioned Godot `ConfigFile`, does not validate loaded or changed values,
does not report recovery state, and is instantiated independently by the two
Settings panels. Registry defaults are authoritative, but startup state also
has adapter-local fallbacks until the registry values are applied.

Debug-only layout bounds remain visible in the UI but session-only. Camera
transforms, replay frame position, diagnostics data, and every gameplay,
topology, trace, migration, native-session, and Python-launcher value are
explicitly excluded.

Existing tests protect registry shape, generated control types, settings
scrolling, style application, replay layout, Stage 47 onboarding/navigation,
and scene integrity. Stage 48 adds store recovery/round-trip, runtime
persistence, reset, focus, and semantic whitelist coverage.

## Persistence contract

- Storage path: `user://shell_settings.json`.
- Current schema: JSON object with `schema_version = 4` and a `settings`
  object. Stage 48 introduced schema 1; Stages 51 and 52 added the field-by-
  field schema-2/schema-3 migration path. Schema 4 (graphical language P1)
  maps a schema-1/2/3 `theme.name: plain` to the pinned target `luminous`,
  independent of later default changes; all other values are kept.
- Stored keys: only registry entries explicitly marked `persist: true`.
- Stored values: validated JSON-safe booleans, strings, and numbers.
- Ordering: persistent registry order, producing deterministic canonical JSON.
- Save timing: validated save-on-change; unchanged values do not write.
- Settings dropdowns accept reselection. Choosing the saved option reapplies it
  to the current presentation after an unsaved Apply Live preview.
- After a successful write, Game shows `Saved on this device`. The shared
  store retains `Shell settings saved automatically.` for other surfaces.
  Neither surface requires a separate Save button.
- Replacement: use the bounded persistent-file helper shared only at the file-
  mechanics layer with named presentation-profile artifacts. Write and flush a
  sibling temporary file, check Godot's file error before installation, and
  first use the overwrite-capable rename. An incomplete write fails before the
  existing settings file is modified. If direct replacement fails while an
  existing settings file remains, preserve it as a sibling backup before
  retrying installation. A failed retry restores the previous file by rename or
  copy fallback. Clean temporary/backup files where safe; retain the backup and
  report its path only if restoration itself cannot complete. On Windows the
  backup is made first, because Godot's rename there deletes the existing file
  before it moves the new one. If a save was cut short and only the backup is
  left, the next start reads the backup. Sharing these
  mechanics does not merge paths, schemas, diagnostics, or semantic ownership.
  Sibling backup cleanup is limited to backup state owned by a destination that
  existed before the replacement attempt. This filesystem-state rule is neutral
  for the fixed app-owned settings path while preventing arbitrary fresh export
  paths in other persistence domains from claiming unrelated sibling files. A
  cleanup failure after successful settings installation remains explicit in
  `SettingsStore` diagnostics while the successful save count increments once.
- Reset API: the store can restore registry defaults atomically. The Stage 51
  Settings action scopes reset to Display, Theme, and Camera categories so
  replay, keyboard-hint, and onboarding preferences remain unchanged. A window
  size put back by a reset is in points, like a fresh profile's, and is scaled
  to the display once; a remembered size is already in pixels.

The former Stage 29 `user://tet4d_shell_settings.cfg` path is superseded rather
than maintained as a second persistence source. No Python or repository file
is read or written for runtime preferences.

## Validation and recovery

Loading starts with registry defaults. A missing file is a normal default
state. Schema 1 retains valid Stage 48 values and defaults Stage 51 fields.
Malformed JSON, a non-object root, missing/non-object `settings`, or an
unsupported schema version recovers entirely to defaults and records a concise
diagnostic without rewriting the source file. Future schemas are preserved on
disk unless the user explicitly changes or resets a setting. For a structurally
valid file, known valid values survive; unknown keys are ignored and invalid
values are replaced by defaults with diagnostics.

Schema versions must be JSON numbers with an exact supported integral value;
fractional values are never truncated, and strings, booleans, null, arrays,
and objects are rejected. Runtime changes use the same registry validation.
Save failures leave the validated in-memory value available, report the
failure, do not increment the successful-save count, do not emit a success
diagnostic, and do not crash.

## Runtime and UI flow

One registry and one store are owned by `ReplayHud` and shared by both Settings
panels. The store loads values; the panels edit them; existing signals apply
them through replay state, renderer, style manager, HUD/help, and onboarding
owners. The store never mutates those owners directly.

The Settings screen remains viewport-safe, gives initial focus to the first
setting, defines deterministic focus neighbours, and includes a reachable
`Reset Display Settings` action. Esc continues to return to Main Menu.

Acceptance hardening keeps main-menu command cards compact enough that Quit is
fully visible and mouse-hit-testable at the supported viewport. Focused and
hovered cards use the palette's soft accent surface, including the light Plain
theme, rather than relying on a thin border alone. The live board retains grid
lines and its boundary outline but no longer renders an additional filled
mid-board plane. Displayed main-menu shortcuts (`2`, `3`, `4`, `H`, `A`, `S`,
and `Esc`) dispatch the same actions as their cards. Mouse and Esc Quit share
one named application-quit handler. Shortcut dispatch depends on the visible
Main Menu rather than the previously played mode, so it remains available
after returning from Live 2D, 3D, or 4D.

## Explicit non-goals

- gameplay timing, gravity, score, clears, pieces, board or live state;
- topology selection, editor state, or migration;
- replay frame position, replay assets, schema, or trace state;
- key rebinding, controller layouts, new accessibility modes, audio, or accounts;
- Python configuration, migration bundles, C++ changes, Steam, or exports.

## Game settings navigation

The standalone Game uses a section rail beside a scrolling preference list.
When the two columns cannot fit, a section picker replaces the rail. The
current section, keyboard focus and values survive reflow. The first
preference receives initial focus. Back and Escape return to the originating screen.
Only Game preferences are listed. Replay controls stay in the viewer.
Designer and Quick Settings keep their own navigation.

Game reuses the registry, generated rows, store, signal dispatch and existing
reset scopes. Board and piece controls share Visibility. Motion includes game-over motion.
Background tuning stays with Designer. Diagnostics owns layout bounds.
The two existing broad reset actions remain under Defaults.
A section change never writes a setting. Every visible global Game preference
belongs to exactly one section. Descriptions wrap and controls stack at
narrow widths. The layout follows the active palette and text scale.

This continues codex/designer-composition against codex/game-first to keep
Game and Designer surfaces isolated within the shared cockpit work. Retire
the branch after integration or withdrawal.

### Game settings during play

Opening Settings from the existing cockpit button suspends the session in
place. It does not navigate through Main Menu. Back preserves orientation
and the previous pause state. Reset View at the top returns to play through
the canonical camera action. It is unavailable without an originating view.
A camera preference reset changes sensitivity and inversion only.

Controls edits the existing Game Setup translation and rotation reference
frames independently in 3D and 4D. Reset Controls restores relative mapping
for both modes. Keep these preferences in the validated setup store. Do not
replace the board, seed, speed or progression to change controls. Keyboard
rebinding remains outside this surface. No new cockpit controls are required.

### Preferred view storage

Game stores one user://preferred_view_Nd.json per dimension N (2, 3 or 4)
using the shared replacement writer. Version 1 contains only version,
dimension, yaw and pitch in radians. Reject mismatched versions or dimensions,
non-numeric, non-finite or out-of-range angles. The 2D view turns freely, so
2D saves version 2, whose pitch covers the whole revolution (−π to π); version
1 files for 2D still load under their old limit. 3D and 4D stay at version 1.
Pan, zoom, slice basis and
game setup stay outside this record. Clear affects only the active slot.

### Seen notices

`user://seen_controls_notices.json` lists the one-time changed-key notices the
player has closed. It is history, not a preference, so it stays outside the
settings registry, design presets and their exports. A missing or damaged file
shows the notices again.
