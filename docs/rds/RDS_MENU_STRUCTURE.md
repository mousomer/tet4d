# Menu Structure RDS

Role: rds
Status: active
Scope: launcher, settings, pause-menu, and topology-playground menu IA
Canonical owner: this file
Last verified: 2026-05-06

## 1. Scope

Define a unified, readable, and keyboard/controller-first menu structure for:
1. Launch menus (2D, 3D, 4D entry points)
2. In-game pause menu
3. Settings navigation and editing
4. Reset-to-defaults flow
5. Persistent save/load of menu and settings state
6. Keybinding editor flow with local profile save/load
7. Unified main menu for choosing 2D/3D/4D with shared options
8. Audio, display, and analytics settings (including fullscreen/windowed mode)
9. Helper panel information hierarchy and control-guide visuals, including the
   frozen topology-playground visible shell
10. Migration-shell evaluation constraints for Godot replay
    where engine UI may be assessed for menu, settings, diagnostics, and
    display quality without becoming gameplay or config authority

Primary implementation and maintenance files:
1. `src/tet4d/ui/pygame/front2d_game.py`
2. `src/tet4d/ui/pygame/front2d_setup.py`
3. `src/tet4d/ui/pygame/front2d_loop.py`
4. `src/tet4d/ui/pygame/front2d_session.py`
5. `src/tet4d/ui/pygame/front2d_frame.py`
6. `src/tet4d/ui/pygame/front2d_results.py`
7. `src/tet4d/ui/pygame/front3d_game.py`
8. `src/tet4d/ui/pygame/front4d_game.py`
9. `src/tet4d/ui/pygame/frontend_nd_setup.py`
10. `src/tet4d/ui/pygame/frontend_nd_state.py`
11. `src/tet4d/ui/pygame/frontend_nd_input.py`
12. `src/tet4d/ui/pygame/launch/settings_hub_model.py`
13. `src/tet4d/ui/pygame/launch/settings_hub_actions.py`
14. `src/tet4d/ui/pygame/launch/launcher_settings.py`
15. `src/tet4d/ui/pygame/menu/menu_controls.py`
16. `src/tet4d/ui/pygame/menu/menu_keybinding_shortcuts.py`
17. `src/tet4d/ui/pygame/menu/setup_menu_runner.py`
18. `src/tet4d/engine/runtime/menu_config.py`
19. `src/tet4d/engine/runtime/help_topics.py`
20. `src/tet4d/ui/pygame/ui_utils.py`
21. `config/menu/defaults.json`
22. `config/menu/structure.json`
23. `config/help/topics.json`
24. `config/help/action_map.json`

## Godot game startup

The Godot game opens directly into its cockpit. A fresh profile opens Play
in 2D. Subsequent launches restore the last Play or Explore view and
dimension. Play waits at a ready board for Start before gravity and piece
actions begin. The Designer uses its own bootstrap.

## 2. Design Goals

1. Readable at a glance, with clear hierarchy and focus state.
2. Easy to use with keyboard-only and controller digital input.
3. Consistent interaction model across all menus and modes.
4. Allow quick settings changes without extra navigation depth.
5. Support safe reset-to-defaults and explicit save state actions.
6. Ensure display mode transitions never corrupt menu/game layout.
7. Keep launcher, setup, pause, settings, and keybindings on one shared
   visual shell with predictable title, panel, footer, and back affordances.
8. Favor a restrained Tron-1982-inspired presentation without reducing
   readability or keyboard-first clarity.

The full-screen Godot Settings screen uses the readable menu sizes (24-point
controls and labels, 22-point supporting text) and scrolls when its rows do
not fit. Quick Settings and the presentation Designer, which sit in side
panels, keep a compact preference-editor density: 18-point controls, 16-point
supporting text, compact padding and four-unit gaps; Designer lists and
dropdown menus follow the smaller control typography. In every Settings
surface each control is as wide as its content (a dropdown fits its longest
option, a checkbox is its box, a slider keeps a configured track) and the label
column takes the rest of the row; a row too narrow for that falls back to a
filling, wrapping control beside the label, then under it. Launcher and
gameplay helper text keep their own scale. UI scaling, contrast, keyboard
focus, scrolling and fixed Close/Back affordances remain available.

## 3. Research Basis (Best Practices)

This design is based on:
1. Xbox Accessibility Guideline 112 (logical, consistent navigation; keyboard/controller completeness).  
   Reference: [XAG 112](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/112)
2. Xbox Accessibility Guideline 114 (clear context, labeling, hierarchy, and predictable screen transitions).  
   Reference: [XAG 114](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/114)
3. WCAG 2.2 readability/focus requirements (contrast and visible focus).  
   References: [Contrast (Minimum)](https://www.w3.org/WAI/WCAG22/Understanding/contrast-minimum.html), [Focus Appearance](https://www.w3.org/WAI/WCAG22/Understanding/focus-appearance)
4. Nielsen usability heuristics (consistency, user control/freedom, recognition over recall, error prevention).  
   Reference: [NNG Heuristics](https://www.nngroup.com/articles/ten-usability-heuristics/)
5. WCAG 2.2 consistent help placement guidance (help available in predictable location).  
   Reference: [Consistent Help](https://www.w3.org/WAI/WCAG22/Understanding/consistent-help.html)
6. WAI-ARIA APG menu interaction model (predictable keyboard semantics for menu button and menubar patterns).  
   References: [Menu Button](https://www.w3.org/WAI/ARIA/apg/patterns/menu-button/), [Menu And Menubar](https://www.w3.org/WAI/ARIA/apg/patterns/menubar/)
7. Microsoft menu/flyout guidance (context relevance, concise labels, and flyout role boundaries).  
   Reference: [Menu And Context Flyouts](https://learn.microsoft.com/en-us/windows/apps/design/controls/menu-and-context-flyouts)
8. Material menu guidance (flat/scanable options, limited nesting depth, non-navigation misuse avoidance).  
   Reference: [Material Menus](https://m1.material.io/components/menus.html)
9. Content-structure guidance for scannable support docs and front-loaded headings.  
   Reference: [ONS Structuring Content](https://service-manual.ons.gov.uk/content/writing-for-users/structuring-content)

## 4. Current Information Architecture

### 4.1 Global top-level menu map

```text
Main Menu
|-- 2D [Play] [Setup]
|-- 3D [Play] [Setup]
|-- 4D [Play] [Setup]
|-- Replay Last
|-- Leaderboard
|-- Help / Tutorials
|   |-- Interactive Tutorials
|   |   |-- Play 2D Tutorial
|   |   |-- Play 3D Tutorial
|   |   `-- Play 4D Tutorial
|   |-- How to Play
|   |-- Controls Reference
|   `-- Help / FAQ
`-- Advanced
    |-- Settings
    |-- Topology Playground
    |-- Explosion Simulator
    |-- Bot
    |-- Last Custom Topology
    `-- Back
```

- No independent Play submenu.
- No visible Quit row.
- Backspace is the ordinary menu-up/back key.
- Esc cancels active modal/text entry; otherwise it exits only from the current menu root.
- Back/Esc/Quit are rendered as persistent clickable side buttons in MenuRunner-backed menus and in
  the `Settings` hub (which still uses its custom loop).
- Redundant single-option menus are forbidden unless they carry an explicit
  `allow_single_option: true` exemption with a documented reason or use one
  of the existing exempt `layout_role` values.
- In the partial Godot migration shell, live Play routes are the primary Main
  Menu actions. The exported-trace browser remains available for development,
  parity inspection, and non-live topology/endgame demonstrations, but routes
  through a secondary `Advanced / Diagnostics` screen rather than competing
  with Play as a top-level action.
- Godot Main Menu -> Explorer remains the direct primary entry for 2D/3D/4D
  topology exploration. Presets appear *inside* the existing Explorer, with
  a secondary `Edit Topology` builder and `Return to Explorer` path; see
  `RDS_EXPLORER_TOPOLOGIES.md`. This is the forward contract, not a claim
  that the non-bounded Godot path is implemented. Do not route the new builder
  through the legacy Python Topology Playground shell.
- Godot Main Menu Play launches the current validated setup directly. Play
  2D/3D/4D and shortcuts `2`/`3`/`4` launch their mode-specific validated
  setups, so every dimension stays a visible, selectable entry whatever the
  current setup is. Change Setup (`C`) opens the current mode's configuration
  without launching. The Main Menu is a single list of options grouped under
  PLAY, DESIGN, LEARN and SYSTEM; primary commands show their title and key
  on one line, retain descriptions in tooltips, and use compact vertical gaps
  and 48-unit minimum rows. The list keeps its font sizes and
  scales as a whole to fit the window, scrolling only below the readability
  floor. Invalid drafts cannot launch by
  button or shortcut. See `docs/architecture/editable_board_setup_and_persistence.md`.

### 4.2 In-game pause menu map

```text
Pause Menu
|-- Resume
|-- Restart Run
|-- Settings (same shared subtree as launcher)
|-- Keybindings
|-- Help
|-- Leaderboard
|-- Bot
|-- Back To Main Menu
`-- Quit
```

### 4.3 Setup screens (mode-specific)

1. 2D setup must expose at least: width, height, speed.
2. 3D setup must expose at least: width, height, depth, speed.
3. 4D setup must expose at least: width, height, depth, w, speed, 4D piece set.
4. Setup screens must include piece set source options (native, embedded lower-dimensional, random-cell, debug).
5. Setup screens must use the same layout skeleton and footer shortcuts.
6. Setup screens must expose the safe topology preset selector:
7. `bounded`,`wrap_all`,`invert_all`.
8. Ordinary play setup screens keep only minimal safe topology selection for the migrated path; they do not own custom topology profile editing.
9. Shared settings pages own `Random type`, the shared rotation animation mode selector, kick permissiveness (`kick_level`), separate `2D`/`ND` rotation animation durations plus shared translation animation duration, and other shared gameplay controls; rigid `2D` rotation must use the same topology-aware overlay path in bounded and wrapped/custom-topology play rather than a bounded-only sprite fallback, and the settings tree must not advertise full custom-topology editing.
10. `Last Custom Topology` and `Advanced -> Topology Playground` are the direct launcher routes into custom topology play/edit flows.
11. `Topology Playground` launches the modern playground directly; it must not expose a legacy-editor submenu or gameplay-path chooser.
12. `Legacy Topology Editor` is a backward-compatibility surface reachable only through `Settings -> Board / Setup Defaults`.
13. `Explorer` / `Path` UI must not expose or route to the legacy topology editor/menu.
- Within `Topology Playground`, `Editor` owns topology construction and
  validation, `Sandbox` owns free probing/experimentation, and `Play` owns
  gameplay launch plus play-specific legality.
- `Play This Topology` must launch the exact currently selected and validated
  topology transport semantics from the lab; menu routing must not silently
  swap in a default topology or a partially reconstructed fallback.
14. `kick_level` is a shared gameplay rule, not a per-mode setup field, and persists in `state/menu_settings.json`.
15. `Help / Tutorials` is the learning/support umbrella, but `Interactive Tutorials`,
    `How to Play`, `Controls Reference`, and `Help / FAQ` must remain explicit
    sibling destinations.
16. `Settings -> Controls -> Keyboard Bindings` is for persistent input configuration
    only; controls reference/help content must stay under
    `Tutorials` or another explicit learning/reference surface.

### 4.4 Setup and presentation ownership taxonomy

The 4D setup surface must use progressive disclosure rather than permanently
presenting every possible field in one flat form. This taxonomy defines durable
semantic ownership; it does not itself prescribe a field-by-field migration.

1. **Game definition** is state that determines what game/session is being
   constructed and belongs in the ordinary pre-game definition surface.
2. **Contextual game definition** is game-definition state meaningful only
   when another selected mode or capability makes it applicable. Reveal it
   contextually instead of keeping every possible field permanently visible.
3. **Advanced gameplay/input configuration** is player-adjustable rule, input,
   or control configuration. It remains reachable but must not dominate the
   ordinary game-definition path.
4. **Presentation preference** is state affecting how the game is viewed or
   rendered without redefining deterministic game identity.

The progressive-disclosure rule is:

- ordinary setup exposes the minimum coherent game definition;
- context-dependent choices appear only when relevant;
- advanced gameplay/input options are reachable but visually secondary; and
- presentation preferences must not be presented as if they define
  deterministic game identity.

Where enforcement is required, menu work must extend or reuse the existing
`menu_structure_single_source`, `menu_control_typing_contract`, and menu-graph
machinery. Do not introduce another menu validator merely for this taxonomy.
Setup controls whose large numeric range requires direct value entry use the
semantic control type `numeric_entry`; a product shell may map that type to its
native numeric text-entry widget. A control whose range is small enough for
stepping to be the primary interaction remains a `stepper` even where the shell
also accepts a typed value.

### 4.5 Setup disclosure behaviour

A field is absent from the setup surface for exactly one of two unrelated
reasons, and the two must not be conflated:

1. **Semantic inapplicability** — the field does not apply to the selected mode,
   or its contextual condition does not hold. This is taxonomy state.
2. **Undisclosed presentation** — the field applies, but the secondary section
   holding it is collapsed. This is presentation state.

Only the first may be expressed in the setup field taxonomy. Expanding every
section must reveal every applicable field, so collapse is the only remaining
reason an applicable field is off screen.

Semantic category and presentation placement are separate declarations. A field
may be game definition and still be presented secondarily: reproducibility is
game definition that this document requires to sit behind advanced disclosure,
and board dimensions are game definition presented behind board customization.
Disclosure level must therefore derive from declared placement, never from
category, or the declaration will contradict the rendered surface.

The ordinary setup path carries the board preset shortcut, the piece-set choice
where a mode publishes more than one set, and the starting speed. Exact board
dimensions, reproducibility controls, and control-frame preferences are reached
through secondary disclosure. A one-option selector is not presented merely to
keep modes structurally identical; the mode still carries that value in its
session definition.

A board shape matching no named preset reads as `Custom` and exposes its
dimensions without a further discovery step, including after the setup surface
is left and re-entered. Selecting the derived `Custom` identity exposes the
dimension editors and does not mutate the current shape.

Disclosure state is ephemeral presentation state. It must not enter canonical
session setup, setup persistence, settings persistence, snapshots, hashes,
traces, replays, or native session state, and it requires no schema version.

Progressive disclosure must not weaken the keyboard-first contract:

- disclosure controls are keyboard focusable and toggle through the same
  semantic path for pointer and keyboard;
- undisclosed controls are excluded from focus navigation and cannot take focus;
- collapsing a section that holds focus moves focus to that section's own
  disclosure control rather than dropping it;
- focusing a control keeps it visible within the scrolling viewport.

A validation failure must never be silent. A failure belonging to a collapsed
section stays explained in the always-visible setup summary, and the surface
must offer a control the player can actually activate that exposes and focuses
the section owning the first failure. Where the launch action is disabled while
the setup is invalid, that action cannot itself be the recovery path, because a
disabled control emits no activation.

## 5. Layout and Readability Requirements

### 5.1 Layout

1. Launcher and ordinary menus use a three-zone layout:
2. Header (screen title + current section)
3. Content panel (focusable options)
4. Footer (shortcut hints + status messages)
5. Shared launcher, setup, pause, settings, keybindings, leaderboard, and
   bot-options screens use one
   shell treatment: title-cased headers, no rendered subtitle row, a visible
   `Back` chip in the upper-left corner, a framed central panel, and footer
   hints/status below the panel.
6. Visible button-like controls in that shared shell must expose mouse
   hitboxes aligned to their rendered bounds; hover, press, and release must
   resolve against the same control instead of a stale keyboard-only row model.
6. Shared shell backgrounds should use the calm, dark Instrument system from
   `docs/design/godot_visual_system.md`: quiet structure, restrained depth, and
   no decorative glow competing with the board. Vector Arcade may retain a
   more energetic optional treatment.
7. When menu content exceeds the available panel height, the menu must switch
   to a shared scrolling viewport with reserved scrollbar width rather than
   clipping rows or shrinking text.
8. The Godot replay/live board shell must use a structural layout with
   reserved top status, left case browser, center board, right
   diagnostics/events/settings inspector, and bottom playback regions. The
   board viewport must not overlap or hide side panels; the right inspector
   must remain scroll-safe and fully visible at the supported minimum viewport.
5. The accepted Topology Playground shell uses:
6. compact top bar
7. contextual left sidebar
8. larger center workspace
9. small right helper
10. compact bottom strip
11. top-bar validity chip wording `Valid` / `Needs Fix` / `Unsafe`
12. top bar contains only `Topology Playground`, `Editor` / `Sandbox` /
    `Play`, the validity chip, and the current dimension chip
13. no prose header or default-primary diagnostic rows
14. Topology Playground left sidebar follows the accepted shell inventory:
    all workspaces include `Dimension`, `Trace`, optional `Probe Neighbors`,
    edit actions only when directly relevant, and diagnostics collapsed or
    secondary; `Editor` additionally includes `Tool`, `Board X`, `Board Y`,
    optional `Board Z`, optional `Board W`, and `Topology Preset`; `Sandbox`
    includes sandbox piece controls, `Neighbors`, `Piece Set`, and sandbox
    actions; `Play` includes `Speed`, `Play Transport`, play / launch
    controls, and play-specific setup/status

### 5.2 Visual hierarchy

1. Focused item must have a high-contrast highlight and shape cue (not color-only).
2. Primary actions (Play, Resume, Save) must be visually stronger than destructive actions.
3. Related settings must be grouped with clear section labels.
4. Rows whose values are changing should flash briefly so keyboard-only edits
   are visible without relying on audio.

### 5.3 Text/readability

1. Default body text should target at least 18 px equivalent in current window scale.
   Godot menu/help body text uses 24 logical pixels and supporting text uses 22;
   display scaling and the persisted UI-scale preference apply on top.
   Menu screens (Main Menu, Settings and the other menus) scale from the
   1280×720 point opening window by the window's area: the geometric mean of
   width/1280 and height/720, so a tall window enlarges text as much as an
   equally large wide one. Below the reference the scale is that ratio; above
   it, text grows more slowly than the window (the ratio raised to a configured
   exponent, 0.5) up to a configured maximum (1.75×). The menu canvas never
   becomes narrower or shorter than a configured minimum (720×540), so rows
   still fit across. Menu scaling floors at 0.75× (24 px body renders at the
   18 px target); smaller windows keep the floor size and reflow/scroll. These
   values live in `godot/Tet4D.Godot/config/shell_text_scaling.json`. Main-menu fitting
   must also preserve the 18 px body floor after window and UI scaling. Live/replay uses
   a 1280×800 point reference, scaled by the tighter axis between 1× and 2×, so
   magnified rails and Designer chrome retain their required logical height. Initial
   Main Menu layout shows the title and focused Play action; layout changes
   keep the focused action reachable without overriding manual wheel scrolling.
   Helper keycaps and action labels are set at 22 logical pixels or more in
   every density. Compact density may reduce spacing, never the set text size;
   keycaps size from their font metrics and operation labels wrap rather than
   truncate. Fitting (below) may then show a whole helper panel or the Main
   Menu uniformly smaller, text and content together, down to its floor.
   The Advanced menu panel grows with the available window width and height,
   with bounded outer margins; its command rows share extra vertical space and
   wrap descriptions, and it remains reachable by scrolling in compact windows.
   The Main Menu panel is as wide as its widest line and as tall as its list,
   centred in the window; its one-line command cards keep their natural size
   rather than stretching. The Main Menu scales as a whole to fit the window:
   down to `MENU_FIT_SCALE_FLOOR` when space is short (scrolling only below
   that floor), and up to the configured `maximum_fill_scale` (1.5×) when space
   is spare, limited by the width its widest command needs (the subtitle may
   wrap), so a tall window shows a larger menu instead of a small one.
   At maximum UI scale the scroll surface stays inside the physical window;
   shell minimums must not enlarge the transformed layout beyond its viewport.
   The game guide is a slim strip: one line for progress and the step title,
   then the instruction. It keeps an 84 px minimum when the usable area permits
   and grows only with its text, so the board gets the rest of the window
   (owner, 2026-12-25; replaces the 170 px minimum).
   Below viable dimensions the guide bounds itself to the client area and
   scrolls its body while keeping Hide Guide accessible.
   Live header chrome retains its compact 18/16 px scale; onboarding guidance
   uses the larger help scale. Helper modules never scroll on their own: the
   deck, rail or split column is the one scroll owner, and it scrolls only after
   fitting. Deck rows below the board keep a per-profile row floor (220 px at
   standard).
   Below the live header's measured width minimum, its navigation and session
   columns stack inside the client area so every action remains reachable.
   Preview status text wraps, and live-mode/density rebuilds reapply keycap styling.
   Helpers fit before they scroll, owned by `scripts/ui/live_cockpit.gd`: the
   content gets its room, then gaps compact, then the panel scales uniformly
   down to `FIT_SCALE_FLOOR`, and only what still overflows at the floor
   scrolls.
   Live 2D and 3D place the deck in a side rail beside their tall boards:
   NEXT/HOLD above a key-first legend grouped MOVE / ROTATE / GAME that includes
   Hold, Pause and Restart keys. A separate clickable VIEW panel offers Fit and
   Reset in all dimensions, Zoom, Orbit, Tilt, 90° tilt, Plan and Bottom in 3D and 4D, a 90° turn in
   3D and XZ/XW/ZW turns in 4D. Each option has its own row, in Play as in
   Explore (owner, 2026-12-25). Live 3D I/K and O/L turn the outer camera and +/− zoom. Live 4D
   Look turns the local slice orientation. In the default layout VIEW reserves
   its open height so disclosure preserves the header, previews and stats.
   Explore shows the same panel under its View tab, without that disclosure.
   The concept B rail continues to fit open modules dynamically.
   K1 owns the bindings and available operations in each board context.
   VIEW pairs and orders them for Help, key dispatch and buttons. A key or
   click executes the same operation once and records one history action.
   Held inspection and pointer gestures retain their own lifecycle. The rail's share-based width (`SIDE_RAIL_*`) is a floor; it grows to
   what its content needs, whole NEXT/HOLD names and, in 3D, the MOVE compass
   beside its drop keys, but only into width the right-anchored board leaves
   unused. Live 4D keeps the legend in the deck and moves NEXT/HOLD and a VIEW
   module of view turns and look into a side column (`SPLIT_COLUMN_*`), which
   spans the whole stage when the narrowed legend still keeps one line.
   Narrow and small shells fall back to the reflowing deck below the board,
   which leads with NEXT/HOLD and may use the stage height above a reserved
   half for the board (`BOARD_RESERVE_STAGE_SHARE`, never below
   `MAX_DECK_HEIGHT_SHARE`), capped by what the window leaves under the board;
   Live 4D's board floor is `LIVE_4D_BODY_MIN_HEIGHT`. The camera fits 2D/3D
   boards plus their two spawn rows (`LIVE_2D_FIT_MARGIN`,
   `LIVE_3D_FIT_MARGIN`) and anchors them toward the rail when width is spare.
   The Live 2D/3D/4D cockpit and the Main Menu are owner-accepted and locked by
   `tests/test_locked_shell_layouts.gd`.
   The 3D/4D legend is spatial: movement is a compass whose arrows are measured
   from the camera (each keycap sits where its key moves the piece on screen),
   the 4D slice hop reads `Q ← slice → E`, and rotations and 4D view turns are
   rows with a glyph lighting the two on-screen directions they mix (Spin,
   Turn, Tip, Side↔W, Up↔W, Depth↔W; plane names remain as a rail tag). A row
   flashes when its key is used. Wording never changes with the view.
   Stage 57: the active-play reference resolves each semantic action through
   the current runtime InputMap. Contract keys seed missing actions only;
   rebinding or clearing an action must update the visible reference without
   reopening Settings or restarting gameplay. Compact mode retains movement,
   rotation, drop, Hold, Pause and Restart; 4D-only actions stay out of 2D.
   Restart remains directly available by its configured action and gameplay
   button from playing, paused and game-over states, returning directly to play
   with the same native session setup. A fixed-seed game restarts with the same
   effective seed; a true-random game deals a new order on every Restart (a
   fresh native effective seed, owner decision at the Stage 56H playtest). New Game is also
   directly available for every mode: fixed-seed setup reproduces its seed;
   true-random setup obtains a fresh native effective seed. Both preserve the
   detached presentation design and bypass menus. Change Setup remains explicit.
2. Maintain text/background contrast aligned with WCAG minimum guidance.
3. Avoid crowded line wrapping in options; keep one option per row.
4. Titles should use capitalized display text rather than stacked
   title/subtitle headers.
5. Slider rows must use one shared layout contract that reserves explicit
   space for label text, right-aligned value text, and the slider track
   itself; enlarging the slider must not be done as a per-screen geometry
   tweak.
6. Slider labels and values must remain fully visible in the supported compact
   launcher/setup/pause/settings shells; if the larger slider requires more
   room, the panel or row allocation must widen or grow vertically rather than
   clipping text.
7. Overflowing settings/keybindings pages must show a shared vertical
   scrollbar only when content exceeds the viewport, and navigation must keep
   the focused row visible through auto-scroll.
   Godot helper panels, setup/settings, Designer menus and dialogs first fit
   the actual usable viewport, reflow controls and compact spacing while
   preserving readable text. Scrolling is the fallback after those steps.
   Essential actions remain accessible, popups clamp to the application area,
   and both width and height, fullscreen, UI scale and content changes refresh
   geometry. Helper overlays do not change Stage 58 board allocation.
8. Control family must be chosen from semantic type first:
   `bool -> toggle`, `enum -> categorical selector`, `int/float -> slider or stepper`,
   `action -> button`, `submenu/picker -> navigation row`.
9. `semantic_type` drives control choice. `storage_type` describes persistence only.
   `int_index` is categorical (never numeric) and `int_bool` is boolean (never numeric).
   Do not render enums/bools as sliders just because persistence uses integers.
10. Sliders are numeric-only. A categorical enum must never render as a slider.
11. Exact discrete numeric counts should prefer stepper-style controls over
    sliders when precision matters.
12. Categorical selectors should prefer compact segmented or cycler-style rows
    for 2-4 options, dropdown or cycler behavior for larger simple sets, and a
    dedicated picker or submenu for richer option sets.
13. Single-option pages must justify themselves with multiple meaningful rows
    or an explicit `allow_single_option` exemption; `Settings` categories and
    keybinding scopes must not remain as redundant one-item wrappers.

## 6. Navigation and Interaction Model

### 6.1 Input behavior

1. `Up/Down`: move focus between rows.
2. `Left/Right`: change current setting value or switch the active sub-action on an `action_group` row.
3. `Enter`: activate focused action.
4. `Backspace`: move one menu level up (ordinary menu-up/back).
5. `Esc`: cancel active modal/text entry; otherwise it exits only from the current menu root.
6. `Tab`: next section when in multi-section settings.
7. A visible `Back` affordance must be present anywhere `Backspace`/cancel returns
   to the previous menu level.
8. Mouse hover and click are required for controls that render as buttons or
   actionable menu rows; click activation must reuse the same action dispatch
   path as keyboard confirm for that control.
10. Pointer release outside the pressed control must cancel activation unless a
   screen explicitly opts into a different drag-back-inside behavior.

### 6.2 Consistency rules

1. The same key should never mean "confirm" in one menu and "cancel" in another.
2. Linear lists should support optional loop navigation (last->first and first->last).
3. Focus order must match visible order.

### 6.3 Feedback

1. Every action must produce immediate feedback (status line or toast-like message).
2. Save/load/reset outcomes must show explicit success/failure text.
3. Value-changing rows should also use a short visual flash so changes remain
   obvious when numbers or toggles shift by small amounts.

## 7. Settings Change, Reset, and Save State

### 7.1 Required actions

1. `Apply Changes` (in-memory update + immediate preview where possible)
2. `Save Profile` (persist selected profile to disk)
3. `Load Profile` (restore selected profile from disk)
4. `Reset Profile To Defaults` (with confirmation dialog)
5. `Cancel` (discard unsaved changes in current menu session)
6. `Rebind Control` (interactive per-action key capture)
7. `Profile Management` (select/create/rename/delete non-default profiles)
8. `Save Keybindings Locally`
9. `Load Keybindings Locally`
10. `Save Keybindings As New Profile`
11. `Toggle Fullscreen`
12. `Adjust Audio`
13. `Toggle Score Logging`
14. Numeric settings may use inline sliders or steppers, but sliders remain
    numeric-only and categorical settings must use selector controls instead.

### 7.2 Persistence model

Add persistent settings file:
1. `state/menu_settings.json` Minimum schema:
```json
{
  "version": 1,
  "last_mode": "4d",
  "active_profile": "small",
  "display": {
    "fullscreen": false,
    "windowed_size": [1200, 760]
  },
  "audio": {
    "master_volume": 0.8,
    "sfx_volume": 0.7,
    "mute": false
  },
  "settings": {
    "2d": {"width": 10, "height": 20, "speed_level": 1, "piece_set_index": 0, "topology_mode": 0, "topology_advanced": 0, "topology_profile_index": 0, "bot_mode_index": 0, "bot_algorithm_index": 0, "bot_profile_index": 1, "bot_speed_level": 7, "bot_budget_ms": 12},
    "3d": {"width": 6, "height": 18, "depth": 6, "speed_level": 1, "piece_set_index": 0, "topology_mode": 0, "topology_advanced": 0, "topology_profile_index": 0, "bot_mode_index": 0, "bot_algorithm_index": 0, "bot_profile_index": 1, "bot_speed_level": 7, "bot_budget_ms": 24},
    "4d": {"width": 10, "height": 20, "depth": 6, "fourth": 4, "speed_level": 1, "piece_set_index": 0, "topology_mode": 0, "topology_advanced": 0, "topology_profile_index": 0, "bot_mode_index": 0, "bot_algorithm_index": 0, "bot_profile_index": 1, "bot_speed_level": 7, "bot_budget_ms": 36}
  }
}
```

### 7.3 Save/load policy

1. Save must be explicit from menu action (no silent overwrite on every keypress).
2. Save/load must be profile-scoped.
3. Optional auto-save on successful game start is allowed and should run without confirmation.
4. If auto-save is enabled, it complements explicit `Save`; it must not remove explicit save actions.
5. Auto-save status feedback should be concise and non-intrusive (for example: `Autosaved` line in launcher).
6. On invalid/corrupt save data, fall back to defaults and show non-blocking warning.
7. Keybinding save/load is local and profile-scoped under `keybindings/profiles`.
8. Display and audio settings are persisted in the same settings state.
9. Analytics settings are persisted in the same settings state.
10. Runtime window resize events in windowed mode must persist `display.windowed_size` to `state/menu_settings.json` as user override state.
11. Runtime resize persistence must never mutate `config/menu/defaults.json`.

### 7.5 Category depth/split rule

1. Keep a settings category top-level when it remains small and quick:
2. `<= 5` adjustable fields,
3. `<= 2`action rows (` Apply/Save/Reset` style),
4. no nested mode-specific branching required.
5. Split category into a dedicated submenu when any threshold is exceeded:
6. `>= 6` adjustable fields, or
7. category requires separate basic/advanced groups, or
8. category introduces mode-specific variants that reduce scanability.
9. Current policy:
10. `Audio`and`Display`remain top-level in`Settings` while they stay below threshold.
11. If either expands beyond threshold, promote that category into its own submenu and keep top-level rows as entry points.
12. `display_overlay_transparency` is treated as a gameplay-facing readability
    control and belongs under `Settings -> Display` as a direct row (`Locked-cell transparency`)
    rather than behind a one-setting submenu.

### 7.4 Reset-to-defaults policy

1. Reset action must always open confirmation:
2. `Confirm Reset`
3. `Cancel`
4. Reset should affect selected profile by default, with optional "Reset all profiles".

## 8. Error Handling Requirements

1. File read/write errors must not crash menu flow.
2. Error messages must be plain language and include next step.
3. If settings file is missing, recreate with defaults.
4. If keybinding profile files are missing, recreate from selected profile defaults.
5. If fullscreen toggle fails, continue in windowed mode and show warning.
6. Alt+Enter or F11 toggles fullscreen/windowed mode from menus and gameplay before GUI
   focus or gameplay input handling. Ignore key-repeat and release events;
   use the existing display settings store and restore the saved window size.

## 9. Implementation Notes (Current)

1. Menu graph source-of-truth lives in `config/menu/structure.json` under `menus` and `menu_entrypoints`.
2. Runtime graph parsing/validation lives in `src/tet4d/engine/runtime/menu_config.py` with legacy fallback support for older payloads.
3. Generic runtime navigation and dispatch lives in:
4. `src/tet4d/ui/pygame/menu/menu_runner.py` (`MenuRunner`, `ActionRegistry`).
5. Launcher and pause menus must consume graph items; no hardcoded tree/picker lists in runtime modules.
6. Menu graph lint contract lives in:
7. `src/tet4d/engine/ui_logic/menu_graph_linter.py` + `tools/governance/lint_menu_graph.py`.
8. Menu-control typing validation must fail fast when semantic type and
   control family drift apart; selector rows require categorical option
   metadata, and slider/toggle mismatches are invalid schema.

## 10. Testing Instructions

Required checks after implementation:
```bash
ruff check .
pytest -q
python tools/governance/lint_menu_graph.py
python tools/governance/validate_project_contracts.py
```
Manual tests:
1. Keyboard-only navigation across all menu screens.
2. Controller digital input parity (where available).
3. Save, quit, relaunch, load: values persist correctly.
4. Reset-to-defaults confirmation works and is reversible via cancel.
5. Corrupt `menu_settings.json` fallback path.
6. Non-default profile create/rename/delete and profile-specific load/save.
7. Edit keybindings in setup and pause menus; save and reload locally.
8. Toggle fullscreen in setup, start game, return to menu, and verify layout size remains correct.
9. Resize window during gameplay and verify the new `windowed_size` is persisted in `state/menu_settings.json` and used on next startup.
9. Change audio settings, restart app, and verify persistence.

## 11. Implementation Additions (Completed)

1. Shared `Edit Keybindings` submenu is reused by setup and pause flows.
2. Menu depth remains shallow (top-level -> setup/options -> edit actions).
3. Profile file actions (`Load`,`Save`,`Save As`,`Reset`) are integrated and consistent.
4. Keybindings menu parity is enforced between setup and pause routes.
5. In-game helper panel membership/order is data-driven from
   `config/keybindings/catalog.json` using stable panel/line IDs,
   shared action metadata, per-mode includes, and runtime `requires`
   predicates.
6. Engine runtime decides helper-line feasibility (capabilities/settings),
   while UI renderer only resolves key labels/tokens and draws the rows.
7. Runtime side panel uses a unified hierarchy across 2D/3D/4D:
8. Tier 1 `Main` panel includes title + score/lines/speed summary rows plus main controls.
9. Tier 2 is `Translation`; Tier 3 is `Rotation`; Tier 4 is `Camera`.
10. Tier 5 is a dedicated `Data` panel (runtime/bot/analysis lines).
11. Overlay/projection helper actions are rendered inside `Camera` (not a separate panel).
12. Rotation helper rows are complete per mode in runtime side panels:
    2D: 1 pair, 3D: 3 pairs, 4D: 6 pairs.
13. Side-panel content composition (summary + data) uses one shared helper path for
    2D/3D/4D to avoid tier drift across dimensions.
14. Runtime side-panel rendering should use shared adapter:
15. `draw_unified_game_side_panel(...)` in `src/tet4d/ui/pygame/render/panel_utils.py`.
16. Help/Controls includes simple arrow-diagram previews for translation and rotation.
17. For topology-playground migration/state questions, `docs/architecture/topology_playground_current_authority.md` is the current authority; older topology-playground manifests and stage plans are historical unless explicitly reactivated.
18. Topology Playground primary workspace controls must expose `Editor`, `Sandbox`, and `Play` as the only top-level workspace buttons.
19. Topology Playground helper/status scaffolding must be keyed to the canonical workspace model (`editor`, `sandbox`, `play`) rather than treating legacy `Inspect` / `Edit` labels as the primary top-level structure. New helper code should prefer Editor/Probe/workspace naming, and any retained legacy inspect naming must be limited to compatibility input normalization rather than active runtime/UI flow.
20. Editor-tool selection must live in contextual secondary controls or compatibility shortcuts; selecting an Editor tool must not mutate topology until an explicit apply/place/toggle action is invoked. Contextual row ownership and helper/status copy should stay isolated in dedicated helper modules so `Editor`-owned `Trace`, `Editor`-owned `Probe Neighbors`, and `Sandbox`-owned `Neighbors` remain explicit in code as well as UI, and workspace-shell helpers should read stable scene/value selectors rather than private `controls_panel.py` adjustment helpers. Retired `explorer_profile` / `explorer_draft` shell mirrors must not retake authority through menu/helper code, and probe-state helper/menu code must use canonical probe selectors instead of any resurrected raw probe storage.
21. The legacy Inspect dot is the Editor probe/dot. Its movement, rendered dot position, and trace must stay consistent across seam traversal and across `2D`, `3D`, and `4D`; the Editor probe must not reuse sandbox-piece box semantics.
22. Editor trace visibility must be an explicit `Trace` contextual control owned by `Editor`, and disabling trace must not hide or disable the editor probe itself. `Probe Neighbors` must be a distinct Editor-owned optional dot overlay derived from canonical probe state.
23. Topology Playground sandbox helper/status content must surface neighbor-search as explicit `Neighbors` `on` / `off` state owned by `Sandbox` instead of hiding it as dimension-specific behavior. Sandbox neighbor markers must appear as small dots only when that control is enabled, remain distinct from sandbox piece boxes, and stay separate from the Editor-owned `Probe Neighbors` overlay.
24. Sandbox must show a sandbox piece by default on entry in `2D`, `3D`, and `4D`, and sandbox projection focus must stay coupled to a visible sandbox cell so the `3D`/`4D` piece remains on-screen after entry and movement.
25. In `3D` and `4D`, projected sandbox piece cells must render as full box-shaped piece cells rather than as neighbor-style dots.
26. Topology Playground must keep an explicit right-side helper panel visible in the shell outside the playground viewport, and that panel must stay concise: minimal movement keys, minimal rotation keys, and at most one short current workspace/tool context line rather than a full status dump or shadow menu.
27. Neighbor dots must remain visually distinct from sandbox piece cells and must disappear entirely when the explicit `Neighbor` control is off.
28. Menu items and critical workspace controls in the Topology Playground shell must be fully visible and readable; clipped or partially hidden controls are layout regressions.
29. The bottom strip is a compact shell footer for short status chips and right-aligned action buttons only; it must not reintroduce explanatory prose or long status rows.

## 12. Stabilization Additions (Completed)

1. Shared startup flow is implemented via unified launcher and mode setup paths.
2. Dedicated controls-settings screen is implemented (backed by `src/tet4d/ui/pygame/menu/keybindings_menu.py`) for persistent input configuration.
3. One canonical authored menu config now defines launcher, pause, settings,
   and keybindings structure through `config/menu/structure.json`, and runtime
   consumers read the compiled normalized graph rather than the raw tree.
4. Settings uses one shared subtree with `Gameplay`, `Board / Setup Defaults`,
   `Controls`, `Display`, `Audio`, and `Endgame / Explosion`; keyboard bindings
   live under `Controls` and the legacy topology editor lives under
   `Board / Setup Defaults`.
5. `Play -> 2D/3D/4D` uses same-row `Play` / `Setup` action groups: `Play`
   launches directly from persisted settings and `Setup` opens the existing
   setup flow before using the same downstream gameplay launch path.
6. Shared display-state manager handles layout refresh after display-mode changes.
7. Fullscreen return-to-menu shrinkage issue is resolved.
## 13. Acceptance Criteria

1. Menu hierarchy is consistent in 2D/3D/4D entrypoints and pause menu.
2. All required actions exist: settings change, reset defaults, save state, load state.
3. Profile actions are identical in main/setup and pause menus.
4. Non-default profiles can be redefined, saved, and loaded.

## 14. Implementation Status (2026-04-29)

Implemented in code:
1. Unified launcher added at `front.py`.
2. Main menu root includes `2D`, `3D`, `4D`, `Replay Last`, `Leaderboard`,
   `Help / Tutorials`, and `Advanced` (no independent `Play` submenu, no
   visible `Quit` row; `Esc` remains the universal keyboard exit path).
3. `Tutorials` keeps separate learning/support destinations for interactive tutorials, how-to-play guidance, controls reference, and help/FAQ.
4. `Advanced` owns `Settings`, `Topology Playground`, `Explosion Simulator`,
   `Bot`, and `Last Custom Topology` (plus `Back`).
5. `Settings` is organized as:
   `Gameplay`, `Board / Setup Defaults`, `Controls`, `Display`, `Audio`,
   `Endgame / Explosion`, and `Back`.
6. `Endgame / Explosion` exposes:
   `Shared Gameplay Endgame` plus complete per-dimension
   `explosion_defaults.<2d|3d|4d>.*` editing surfaces (topology preset, snapshot source,
   piece set/shape, cell origin, view mode, boundary response/collisions, mass/elasticity,
   diagnostics/grid/shadow modes, trace + retention, speed preset, W-movement style,
   endgame live fraction, sound toggle, seed).
7. Root mode rows (`2D` / `3D` / `4D`) use same-row `Play` / `Setup` action
   groups: `Play` launches from persisted settings while `Setup` routes
   through the existing setup flow before using the same downstream gameplay
   launch path.
8. `Leaderboard` is root-level; `Bot` is advanced-level (not a `Settings`
   submenu).
9. 2D/3D/4D setup menus are dimension-specific only (shared controls removed).
10. Controls setup is a dedicated screen (`src/tet4d/ui/pygame/menu/keybindings_menu.py`) with grouped actions and conflict mode controls.
11. Defaults and menu structures are externalized:
8. `config/menu/defaults.json`
9. `config/menu/structure.json`
10. typed settings/keybindings rows and page hierarchy are config-defined in
    `config/menu/structure.json` (`menus` + `menu_entrypoints`) and consumed by
    `src/tet4d/ui/pygame/launch/settings_hub_model.py`,
    `src/tet4d/ui/pygame/launch/launcher_settings.py`, and
    `src/tet4d/ui/pygame/menu/keybindings_menu_model.py`.
11. gameplay option labels used across setup/settings (for example random mode) are sourced from `config/menu/structure.json` (`settings_option_labels`) without Python fallback literals.
12. setup hint copy for `2D/3D/4D` is sourced from
    `config/menu/structure.json` (`setup_hints`) and consumed by `frontend_nd_setup.py`.
13. pause subtitle/hint copy is sourced from `config/menu/structure.json`
    (`pause_copy`) and consumed by `runtime_ui/pause_menu.py`.
14. launcher/settings/keybindings/bot/setup UI copy is sourced from
    `config/menu/structure.json` (`ui_copy`) and consumed via
    `menu_structure_schema.py` + `menu_config.py` accessors in the UI adapters.
15. launcher/settings/keybindings structure is sourced only from
    `config/menu/structure.json`; no parallel Python-owned settings sections,
    launcher settings routes, or keyboard-bindings page trees remain as
    structural authorities.
16. User overrides remain in `state/menu_settings.json`.
17. If the user settings file is missing/corrupt, runtime falls back to external defaults (not hardcoded literals).

Stabilization details:
1. Returning from gameplay to menu now reapplies persisted display mode.
2. Windowed size is captured and persisted after game sessions in windowed mode.
3. Focus and contrast states remain readable in default window sizes.
4. No crashes on missing/corrupt settings files.
5. Tests pass and base lint passes; remaining follow-up is tracked in `docs/BACKLOG.md`.
6. Fullscreen/window transitions no longer produce shrunken menu layouts.
7. Unified main menu controls 2D/3D/4D startup consistently.
8. In-game pause menu is implemented in all modes with:
9. resume/restart/back-to-main/quit actions
10. settings routed to shared settings hub (audio/display/gameplay/analytics + save/reset/back)
11. keybindings editor entry
12. profile cycle and per-dimension keybinding load/save actions
13. Help menu is implemented in launcher and pause flows, including controls/scoring/piece sets/bots/view guidance.
14. Shared menu helpers were added in:
15. `src/tet4d/ui/pygame/menu/keybindings_menu_model.py`
16. `src/tet4d/engine/runtime/menu_settings_state.py`
17. Keybindings menu supports `General/2D/3D/4D` scopes with explicit category descriptions loaded from menu structure config.
18. Pause menu row execution is table-driven, reducing branching complexity and improving parity maintenance.
19. 4D helper-grid mode now highlights guide intersections across all visible layer boards, not only the active layer.
20. Setup menus now include persisted topology presets (`bounded`,`wrap_all`,`invert_all`) per dimension.
21. Launcher and pause menu trees now run through one generic graph runtime (`src/tet4d/ui/pygame/menu/menu_runner.py`) with per-surface action registries.
22. Hardcoded play-mode picker was removed from `front.py`; mode options now come from
    `config/menu/structure.json` (`menus.launcher_root.items`).
23. Top-level IA is frozen to `2D`, `3D`, `4D`, `Replay Last`, `Leaderboard`,
    `Help / Tutorials`, and `Advanced`.
24. `Tutorials` keeps `Interactive Tutorials`, `How to Play`, `Controls Reference`, and `Help / FAQ` as explicit siblings rather than collapsing help into tutorials.
25. `Settings -> Controls -> Keyboard Bindings` and `Help / Tutorials -> Controls Reference`
    are distinct destinations and must not share one ambiguous configuration/reference label.
26. Keyboard profile management now lives inside the dedicated keyboard
    bindings editor; the canonical settings tree must not reintroduce a
    parallel launcher-only `Keyboard Profiles` submenu.
26. `Bot` remains off the root layer and off `Settings`; it lives under `Advanced`.
    `Leaderboard` is a root-level destination.
27. Launcher subtitles and route-action mapping are config-driven in
    `config/menu/structure.json` (`launcher_subtitles`, `launcher_route_actions`);
    no launcher route-label mapping remains hardcoded in `front.py`, and the
    shared menu shell now intentionally suppresses subtitle rendering.
28. Legacy duplicated `launcher_menu` rows were removed; launcher action rows are
    now derived from graph root menu items (`menus.launcher_root.items`).
29. Menu graph lint contract is enforced via:
30. `src/tet4d/engine/ui_logic/menu_graph_linter.py`,
31. `tools/governance/lint_menu_graph.py`,
32. `tools/governance/validate_project_contracts.py`,
33. `scripts/ci_check.sh`.
34. Shared launcher/setup/pause/settings/keybindings menus now render through
    one aligned visual treatment: title-cased headers, no subtitle row, upper
    `Back` chip, framed neon panel, row flash on change, and inline sliders
    for bounded numeric settings.
35. Keybinding/editor/help-facing translation labels now prefer plain movement
    names (`Left`, `Right`, `Forward`, `Backward`, `Down`) over axis-token
    wording.
36. `display_overlay_transparency` now lives in the `Game` settings section as
    the default transparency control instead of the `Display` section.

## 15. Follow-up Status

1. Closed (`BKL-P2-006`): help/menu information architecture restructure is complete.
2. Closed (`BKL-P2-006`): help content synchronization with live keybindings/settings across launcher and pause is complete.
3. Execution plan for `BKL-P2-006` is documented in:
4. `docs/history/plans/PLAN_HELP_AND_MENU_RESTRUCTURE_2026-02-19.md`
5. Required execution milestones for `BKL-P2-006`:
6. Closed (`M1`): help-topic registry + action-topic mapping contract implemented via:
7. `config/help/topics.json`, `config/help/action_map.json`,
8. `config/schema/help_topics.schema.json`, `config/schema/help_action_map.schema.json`,
9. runtime validator/loader in `src/tet4d/engine/runtime/help_topics.py`,
10. contract checks in `tools/governance/validate_project_contracts.py` and tests in `tests/unit/engine/test_help_topics.py`.
11. Closed (`M2`): shared layout-zone renderer implemented to eliminate fixed-coordinate overlap risk:
12. shared zone engine in `src/tet4d/engine/ui_logic/menu_layout.py`,
13. help renderer migrated to zone-based layout in `src/tet4d/ui/pygame/runtime_ui/help_menu.py`,
14. layout regression coverage in `tests/unit/engine/test_menu_layout.py`.
15. Closed (`M3`): full key/help synchronization + overflow paging behavior implemented via:
16. context/dimension-filtered topic rendering in `src/tet4d/engine/runtime/help_topics.py` + `src/tet4d/ui/pygame/runtime_ui/help_menu.py`,
17. live action->key rows sourced from runtime bindings + `config/help/action_map.json`,
18. explicit subpage controls (`[`/`]`, `PgUp`/`PgDn`) replacing silent truncation,
19. contract lane checks in `tools/governance/validate_project_contracts.py` and regression tests in `tests/unit/engine/test_help_menu.py`.
20. Closed (`M4`): launcher/pause parity + compact-window validation implemented via:
21. config-driven pause action mapping in `config/menu/structure.json` (`pause_menu_actions`),
22. parity enforcement in `src/tet4d/engine/runtime/menu_config.py` (`_enforce_menu_entrypoint_parity`),
23. pause runtime actions sourced from config in `src/tet4d/ui/pygame/runtime_ui/pause_menu.py`,
24. compact-window help behavior in `src/tet4d/ui/pygame/runtime_ui/help_menu.py` (`is_compact_help_view` + compact layout/content policy),
25. compact thresholds in `config/project/constants.json` (`layout.help.compact_*_threshold`),
26. M4 regression coverage in `tests/unit/engine/test_menu_policy.py` and `tests/unit/engine/test_help_menu.py`.
27. Arrow-diagram control guidance is implemented across launcher/pause/settings/keybindings and in-game side panels.
28. Very-small-window readability tuning for controls/help layouts is implemented.
29. Maintainability decomposition follow-up for keybinding modules is implemented (`key_display.py`,`keybindings_menu_model.py`, dead-control-line cleanup).
30. Help coverage expansion and menu parity pages are implemented.
31. Settings split-policy enforcement is implemented in runtime config
    validation and the canonical menu schema; top-level settings categories and
    game-settings subpages must remain aligned with the shared menu graph.
32. Source-of-truth status is synchronized via `docs/BACKLOG.md`.
33. Closed: advanced topology-designer submenu controls are implemented with hidden-by-default profile selection.
34. Closed (`BKL-P2-009`): duplicate pause-only settings implementation removed; pause `Settings` now routes through the same shared settings hub used by launcher (`Audio`,`Display`,`Game`,`Analytics`,`Save`,`Reset`,`Back`).
35. Closed (`2026-04-12`): menu structure is now sourced from one canonical
    config tree in `config/menu/structure.json`; the older split
    `settings_hub_layout_rows`, `settings_sections`, and
    `launcher_settings_routes` authorities are retired from live config.
36. Closed (`2026-04-12`): oversized settings and keybindings pages now share
    one overflow viewport with auto-scroll and a shared scrollbar instead of
    silently clipping off-screen rows.
37. Closed (`BKL-P2-022`): menu graph modularization implemented (`menus` graph + `MenuRunner` + `ActionRegistry` + lint/contract hooks), with launcher and pause migrated off hardcoded trees.
38. Closed (`BKL-P2-023`): Topology Lab interactive workflow is implemented with config-backed copy/layout (`config/topology/lab_menu.json`) and runtime save/export actions (`src/tet4d/ui/pygame/launch/topology_lab_menu.py`).

## 16. Menu Rehaul v2 (Implemented Background, `BKL-P1-006`)

This section is historical background for the menu rehaul that produced the
current IA. It does not override the current IA above.

Research-driven goals for the rehaul pass:
1. reduce first-time navigation friction and menu depth,
2. keep high-frequency actions and state visibility in one place,
3. preserve keyboard-only predictability and pause/launcher parity,
4. eliminate remaining panel-density clutter in compact windows.

Guideline basis (re-validated 2026-02-20):
1. Xbox XAG 112/114 for consistent, complete navigation and clear context hierarchy.
2. WCAG 2.2 (`Focus Appearance`, `Contrast Minimum`, `Consistent Help`) for readability and predictable help entry points.
3. WAI-ARIA menu interaction patterns for keyboard semantics.
4. Apple HIG menu guidance (`short list of top-level choices`, `grouping and separators`) for scanability.
5. Game Accessibility Guidelines (`clear language`, `remember settings`, `easy start`) for player-facing friction reduction.

Implemented IA delta:
1. Root is direct mode launch:
2. `2D`, `3D`, `4D`, `Replay Last`, `Leaderboard`, `Help / Tutorials`, `Advanced`.
3. `Advanced` is tools/secondary routes:
4. `Settings`, `Topology Playground`, `Explosion Simulator`, `Bot`,
   `Last Custom Topology`, `Back`.
5. Keep settings/reference separation explicit:
6. `Settings -> Controls -> Keyboard Bindings` means configuration,
7. `Help / Tutorials -> Controls Reference` means reference/help.
8. Keep mode-specific settings (`board`, `topology`, `piece set`, `challenge`)
   inside per-mode setup screens only.
9. Keep the legacy topology editor reachable only through
   `Settings -> Board / Setup Defaults`.

Interaction and layout constraints:
1. Max top-level rows: `7`.
2. Max submenu depth: `2` (top-level -> section -> editor/action).
3. One primary action per view (`Play` or `Apply`), destructive actions isolated at bottom (`Reset`, `Quit`).
4. Always-visible status line for save/load/autosave feedback.
5. In compact windows, hide non-critical helper blocks before truncating actionable rows.

Execution status:
1. Completed (`R1`): IA and labels rewritten in `config/menu/structure.json`:
2. launcher top-level actions now `2D`,`3D`,`4D`,`Replay Last`,`Leaderboard`,`Help / Tutorials`,`Advanced`.
3. Completed (`R2`): shared menu input semantics updated (`Backspace` back, `Esc` root-exit, `Q` quit) and side buttons rendered for MenuRunner-backed menus and the `Settings` hub shell.
4. Completed (`R3`): Settings IA reevaluated with explicit categories and full per-dimension explosion defaults surfaces.
5. Completed (`R4`): help/controls discoverability and compact-window regression protections remain enforced by existing layout/help policy and tests.

Execution artifact:
1. Detailed execution plan lives in `docs/history/plans/PLAN_MENU_REHAUL_V2_2026-02-20.md`.


## 17. Topology Playground Routing And Legacy Split

1. `Topology Playground` is the direct modern playground route.
2. The old menu-only topology editor is a legacy-only compatibility surface
   reached through `Settings -> Board / Setup Defaults -> Legacy Topology Editor`, not
   through the modern playground entry.
3. Visible and canonical top-level workspaces in the modern playground are
   `Editor`, `Sandbox`, and `Play`.
4. Direct playground entry opens in `Sandbox` by default.
5. Ordinary 2D/3D/4D play setup screens do not expose custom-topology editor
   rows; custom topology editing belongs to the modern Topology Playground.
6. The right helper in the modern playground is keys-first and minimal, not a
   second menu, and diagnostics stay on secondary surfaces rather than
   replacing the operational sidebar.

### In-game locked-cell opacity

Locked-cell opacity (`settled_cells.opacity`) is adjustable without leaving
play. A `Cells: NN%` button sits in the game cockpit footer beside Restart
Game, New Game and Change Setup, in the footer's plain button style. It exists
only there: the setting applies only to live play, the Replay/Designer shell
keeps its slider in Quick Settings and the Designer, and a copy in its DISPLAY
row would wrap that row and squeeze the guided Live 4D board (Stage 56G), just
as the taller action-button style would cost the 3D board its Stage 58B
allocation. Each press steps to the next preset
below the current value — Solid 100%, Standard 75%, See-through 50%, Ghostly
35%, Faint 20% — and wraps from the least opaque back to Solid. `7` / `8` make locked
cells more / less see-through by the registry step (5%), stopping at the
registry range (20–100%); they work in every live mode, also while paused or
after game over. Presets and the button label live in
`godot/Tet4D.Godot/config/in_game_display_controls.json`; the range and step
come from the setting's registry spec, so the in-game control and the Settings
slider always agree. Both write the same persistent setting: Settings,
Quick Settings, the Designer and the renderer show the new value within one
frame, and gameplay state, RNG and the state hash are unchanged. Help lists the
keys in a Display group that has no cockpit role, so the locked View strip is
unchanged. `tests/test_in_game_locked_opacity.gd` enforces this contract.

### Stage 56H live presentation controls

Live View Options and normal Settings expose Grid: Full / Border / None, with
Border as the fresh-session default. None retains enclosure and floor; Border
adds rear subdivision edges; Full adds internal cell-boundary edges. The three
scaffold opacity sliders appear only in Designer → Advanced Settings.
Grid selection and design style must not reset one another. In full Designer,
labelled Move/Resize handles manipulate bounded board, piece-control,
view-control, and NEXT/HOLD panels. Compact/hidden Designer restores the normal
responsive cockpit with manipulation disabled. Geometry belongs to CURRENT
DESIGN and is included in complete saved designs; it never mutates style, grid, native gameplay, RNG, or view orientation. Resolved
inner-render-region changes use the common visibility/size-driven camera refit.

Normal Designer work edits one CURRENT DESIGN. Apply Style changes appearance
while preserving grid, panel geometry, HUD allocation, camera target and canonical
slice spacing. Live cockpit rails and the 4D legend deck give gameplay the
primary display area; at the 1280×720 opening window and above the 4D deck
shows its whole measured legend unscrolled. Shorter windows, or an open guide,
take the missing height from the deck first, down to a fifth of the cockpit,
then shrink the legend to fit and scroll it only at the scale floor;
sizing is recomputed from the current size. Every existing session action remains reachable. Save updates its associated saved
design; Save As creates a new named complete design without changing the source;
Load and Revert restore complete saved/opening state, including grid and geometry.
A/B is optional frozen comparison preview with explicit Set A/Set B and adoption
actions. A single HUD toggle outside Designer switches preview and clearly names
the shown side; it never changes CURRENT DESIGN. The detailed state and interaction
map is owned by `docs/architecture/live_presentation_designer.md`.
