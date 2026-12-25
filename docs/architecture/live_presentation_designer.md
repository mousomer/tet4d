# Live Presentation Designer Contract

Status: active Godot product-shell contract

Stage: 54F-2, extended by the Stage 54F-4 built-in style catalog surface

## Product direction

Designer extends the playable Game. Its primary purpose is easy customization
of cockpit, gameplay and other settings while playing. Its secondary purpose
is controlled concept testing. Keep a single game implementation and route
configuration through the existing owners. A presentation preview must never
change deterministic state. Gameplay changes use the validated setup and
native session boundary. Experimental promotion requires separate review.

## Single cockpit

Game owns the only live cockpit. Designer inherits the playable scene through
the optional viewer and attaches a panel host alongside the shell. At equal
content size and configuration both products use the same A/B placement,
NEXT/HOLD, guidance, camera fit, slice spacing, input and live feedback.
The product ID selects launch routes and tools only. Ordinary play requires
no editor, laboratory, panel host, frame or manipulation session.

The host owns the editor, comparison strip and laboratory. Floating tools
leave the content extent alone. Dock reserves a right column and falls back
to floating if the supported Game minimum cannot fit. Compact releases play
keys. Play Preview (F8) hides the entire host UI, releases the column and
returns input to the current session. F8 restores the tools. Full property
editing captures play input. Only Arrange enables movable panel handles.
Closing or collapsing the editor restores normal responsive placement.
Editor state is transient. Existing profile, setup and persistence owners
remain authoritative. Replay fixtures and comparison provenance remain in
Designer and the optional viewer.

## Replay and diagnostics

Game reads the exported configuration directly. Its Advanced menu opens live
diagnostics without discovering trace cases or installing a replay browser.
The optional replay controller and HUD extend Game at the composition layer.
They own bundle discovery, case selection, transport, frame extraction and
browser navigation. Designer extends those two classes to support Replay
Demos and laboratory fixtures. Trace readers and extractors remain independent
of both controllers. The shared renderer and live diagnostics consume snapshots.
A playback frame must never replace a live snapshot during a transition.

## Configuration paths

| Edit | Existing owner and application boundary |
|---|---|
| Appearance | SettingsRegistry validates the registered property. PresentationDesigner edits a detached PresentationProfile and previews through the shared renderer. Explicit library operations persist profiles. |
| Cockpit | The live cockpit owns panel geometry. The editor records panel rectangles in design metadata. Both products use Game A/B placement. Arrange is an explicit editing session. |
| Locked-cell opacity | in_game_display_controls.json names settled_cells.opacity as the setting the VIEW row and the 7/8 keys change. The registry owns the value domain. Reuse it for preview and ordinary controls. |
| Gameplay | GameSetupModel.launch_setup combines the canonical mode, board, pieces, randomization, speed and topology with progression. The shared app validates native setup through live_configure_checked and retains progression for level and cadence. Apply via a new session, never through a presentation preview. |
| Experiments | The Design Laboratory operates on isolated candidates. Promotion of a candidate cannot write production defaults automatically. |

Inventory at the Game-first change: shell_settings_registry.json has 38
settings in nine categories, 36 local-shell and two session settings.
Filtering runtime_applicability by live mode and excluding global-only
ui_contexts as PresentationDesigner does yields 23, 25 and 27 candidate
controls for 2D, 3D and 4D respectively. These counts describe the current
registry, not limits. Cockpit spacing and board gutter values in
graphical_language.json remain design inputs. Do not copy them into profiles
without a named owner and range, persistence and compatibility tests.

## Purpose

Automated geometry acceptance waits for the cockpit's `fit_settled()` lifecycle
after opening the Designer, with a bounded timeout that remains a test failure.
The first process frame is not a completed-layout guarantee.

The Live Presentation Designer is a developer/designer instrument for changing
registered presentation values against one running deterministic live game. It
exists to shorten visual iteration without restarting a session, editing source
constants, or contaminating player settings. It is not a profile-library
storage owner, gameplay editor, scene editor, or new presentation-semantics
owner. Stage 54F-3 integrates the separate library owner through the bounded
surface and lifecycle defined by `presentation_profile_library.md`.

Availability (Stage 56H-R3.3): the Designer product
(`scenes/designer_bootstrap.tscn` and the project default scene) exposes the
live `Designer` entry. The game product (`scenes/game_bootstrap.tscn`) hides it
and refuses to open the Designer, along with the Design Laboratory menu card and
`L` shortcut.

## State and interaction map

| Object / action | State and interaction |
| --- | --- |
| BUILT-IN STYLE | Read-only appearance preset; never a save target. |
| CURRENT DESIGN | Exactly one editable detached profile: registry values, base-style provenance and cockpit panel rectangles. |
| SAVED DESIGN | Complete persisted current design, owned by PresentationProfileLibrary. |
| A/B COMPARISON | Two frozen snapshots and a shown side, separate from current design. Designer and Design Lab share the comparison-preview abstraction. |
| Save | Updates the associated saved design and complete working baseline. |
| Save As | Creates a fresh named design and association without changing the source artifact. |
| Load | `restore_design`: replaces current with the complete saved snapshot and establishes the baseline. |
| Revert | Restores the complete saved/opening working baseline. |
| Apply Style | Named appearance composition; preserves grid, geometry and independent parameters, records base style; preserves saved-design association. |
| Set A / Set B | Copies current (or a selected saved design) into the indicated comparison snapshot. |
| Toggle A/B | One HUD activation outside Designer switches frozen preview only; visible text names the side. |
| Adopt A/B as Current | Explicitly copies the candidate into current; baseline and save association remain. |

Implementation migration: `_working_profile` is current design (the internal
name remains for API compatibility), never comparison B. `show_slot` restores
the frozen candidate exactly instead of composing its style onto current.
`load_saved_profile` restores the saved snapshot instead of `with_style_of`.
`_set_applied_style` records provenance without clearing saved association or
replacing the design baseline. `capture_reference` delegates to Set A; B needs
explicit capture too. “Apply to B”, “Show A/B” as primary editing actions and
“Keep B” wording are retired. Design Lab's evidence session retains its frozen
scenario/fingerprint guard and uses the same comparison-preview owner.

Registered parameter controls use the bounded app application seam. Existing
cockpit handles remain the only panel movement/resizing implementation; profile
metadata captures/restores their rectangles through that owner. Complete design
restoration and comparison preview explicitly request geometry restoration;
ordinary value/style previews preserve it at the app boundary. Geometry changes
use the existing resolved-region fit lifecycle.
No operation writes ordinary settings or changes deterministic gameplay truth.

## Registry generation and applicability

`shell_settings_registry.json` is the sole parameter inventory. The Designer
iterates registry order, filters with `SettingSpec.applies_at_runtime()` for
the current `live_2d`, `live_3d`, or `live_4d` context, and groups the remaining
entries by the existing `semantic_owner` field. It does not use `ui_visible` as
an exclusion because this is the explicit designer surface; runtime
applicability remains the safety boundary.

Current applicable types map as follows:

| Registry type | Designer editor |
| --- | --- |
| `bool` | `CheckBox` |
| `int` / `float` | bounded `HSlider` plus exact bounded `SpinBox` |
| `enum` | `OptionButton` generated from registry options |

Minimum, maximum, step, default, option value, label, description, and owner
all come from the same spec. Stage 54F-2 adds no colour parameter or
speculative editor type. A future registered type requires a bounded contract
and factory extension rather than a parameter-specific row.

Non-applicable controls are hidden consistently. In the current registry that
yields 19 controls in Live 2D, 21 in Live 3D, and 23 in Live 4D. Shell window
transitions, replay playback/loop/projection, and shell/replay-only layout
diagnostics do not appear in the live Designer. Stage 54F-4's three
`ENVIRONMENT_PRESENTATION` background-animation parameters are ordinary
registry-generated rows; they required no new control type.

## Baselines and comparison

Parameter/group Reset uses the complete saved/opening working baseline.
Both resolve the latest successful Save, Save As or Load; before those
operations they use the opening profile. Group Reset changes only applicable
values owned by that group and performs no storage write.
Revert restores that baseline including grid, appearance, density, base-style
provenance and panel geometry. Save, Save As and Load establish a new baseline;
style application and comparison adoption do not. Internally `revert_style`
reapplies the recorded base-style appearance while preserving independent state;
the UI exposes one Revert command to avoid duplicate reset concepts.

Edits always update CURRENT DESIGN and return preview to current. Previewing A
or B never changes current or the save association. Set A/B copies complete
snapshots; later edits cannot mutate them. Adoption is explicit. Hide, Compact
and reopen preserve current and comparison state. The external HUD A/B control
is available once both snapshots exist, even with Designer hidden. Lab comparison
switching retains the deterministic fingerprint guard. Laboratory Apply Live
composes built-in appearance but fully restores a user design.

## Presentation and deterministic isolation

The existing bounded app apply method may refresh shell theme/layout, HUD,
renderer materials/visibility, environment, slice-set presentation, and camera
preferences according to the registry. It may not mutate canonical setup,
board state, pieces, locked cells, Ghost landing truth, NEXT identity, HOLD
identity/availability, score, queue/RNG, replay identity, exact `BasisState`,
active slice, canonical local-board geometry, or current interactive camera
pose. A preference such as sensitivity or inversion changes future camera
response, not the current pose.

Presentation profile application can increment purely visual style revisions
of the shared NEXT/HOLD thumbnail component. It must preserve the thumbnail
model, authoritative identity, availability, geometry signature, and shared
palette architecture.

## Cockpit viewability

The floating editor is an overlay bounded by the usable application viewport,
independently of the game-area or detached-board allocation. Its preferred
position follows the board/cockpit; it contracts, reflows and compacts before
scrolling readable content. Full mode occupies less than a majority of ordinary
viewport width and keeps close actions outside the content scroll. Compact mode
becomes a small A/B strip. Hidden mode removes the overlay while retaining the
detached session. Width, height, UI scale and fullscreen changes recalculate
these bounds. Only an explicitly docked editor reserves space beside the game.

The board and active/Ghost pieces remain visible beside/behind the bounded
panel. NEXT and HOLD remain together in their shared module; only Arrange mode
places cockpit modules in bounded scrollable frames. The 4D basis/slice indicator
remains visible, and helper/status content remains visible or immediately
reachable through the established inspector scroll container. Designer rows
also scroll, so constrained windows and enlarged UI scale do not make bottom
controls unreachable.

NEXT/HOLD/helper viewability is an acceptance property of this presentation
surface. It creates no new gameplay-semantic owner, visibility preference, or
parallel thumbnail/palette implementation. HOLD exists in the accepted stack
as native authority `AE-0055`; Godot continues to render it through the shared
NEXT thumbnail model and renderer.

Stage 54F-2R clarifies the priority within that coexistence contract. The full
Designer must preserve the board, active/Ghost pieces, compact NEXT/HOLD row,
and the permanent authority-derived piece-control strip. Camera guidance and
detailed helper prose are secondary and may require inspector scrolling.
Compact Designer mode restores the ordinary responsive cockpit. These layout
rules do not change detached current/comparison state, application, focus, persistence, or
input-isolation semantics.

## Input and focus isolation

Opening full mode focuses a visible Designer action and causes
`ReplayHud.live_interaction_owns_input()` to suppress live gameplay keyboard,
held-repeat, hard-drop, Hold, and camera actions. All parameter controls remain
reachable through ordinary Godot focus traversal.

Compact and hidden states release Designer focus and global gameplay-key
ownership. The compact panel remains a GUI pointer hit target; the app rejects
mouse camera handling for events inside its rect before GUI dispatch, so A/B
buttons, slider drag, exact entry, and Designer scrolling do not orbit, pan, or
zoom the game behind it. Once compact/hidden or pointer interaction is outside
the strip, ordinary gameplay and camera controls resume.

## Product boundary and authority effect

The Designer toolbar is an overlay on live play. It is absent from ordinary
Game, replay and non-viewer screens. Its Play button advertises F8 so the
same running game can be inspected with all editor chrome hidden.

This contract formalizes orchestration within existing Godot presentation
authority. It transfers or establishes no gameplay, native, replay, profile,
registry, NEXT, HOLD, geometry, basis, camera, or persistence authority.

## Stage 56H panel geometry and grid independence

Arrange in the full editor enables labelled Move and Resize handles for the board,
piece controls, view controls, and NEXT/HOLD panels. The panel host delegates
detached panel lifecycle and rectangles to `DesignerPanelSession`; scroll containers preserve access to controls at their minimum
sizes (300×160 logical pixels for control panels, 320×360 for the board,
including handles and board chrome; constrained by the available surface). Rectangles are constrained to the available cockpit surface, including
after window changes. The panel selector and Bring Panel Forward action recover
any overlapping panel without changing its geometry, profile, or gameplay. Compact/hidden Designer and ordinary gameplay restore the
responsive cockpit and disable all manipulation. Session rectangles survive reopening Designer and are persisted in the optional
design-state extension of the profile snapshot. Older profiles without the
extension restore default cockpit geometry.

`DesignerPanelSession` records parents, sibling indices, visibility and sizing
flags before detaching any panel. Closing restores detached control modes,
parents, sibling order and sizing synchronously before old frames are released.
Old frame cleanup therefore cannot reset a reopened session. Geometry edits
and deferred opening constraints carry a session revision; callbacks from a
closed session cannot change the next one's geometry. Pending HUD opening-
geometry capture is guarded by that revision too. HUD consumes public cockpit
surface/constraint APIs instead of detached-host fields. The session owns no
profile composition, storage, camera fit or gameplay operation.

The board panel contains the real gameplay viewport surface. Moving/resizing panels
never calls Fit directly: resolved inner visibility/size signals use the same
app refit path as mode entry and window resizing. Layout geometry is independent
of profiles, style, grid mode, exact basis, view orientation, density, and native
gameplay state. Geometry edits never apply profiles or dispatch native commands.

Grid is a session presentation enum (`full`, `border`, `none`), cycling in that
order. Its cumulative roles follow the
[spatial scaffold contract](presentation_parameter_contract.md#spatial-scaffold-semantics-stage-56h):
NONE retains enclosure shading and the floor, with no lattice lines; BORDER
adds the outer box edges and boundary-face lines on camera-relative rear faces;
FULL adds the interior lines and shows all boundary faces, yielding the complete
board lattice. Lines span whole board axes rather than individual cell edges.
The 2D slab and each 3D/4D slice share this generator and topology rule. Styles
affect appearance, not topology. Pieces, Ghost and orientation labels retain
their existing roles.
Grid cycling changes only `display.grid_mode` on CURRENT DESIGN and returns
preview to current. Style composition preserves grid; loading, reverting and
previewing complete designs restores their saved grid. FULL/BORDER/NONE renderer
semantics and all-style × all-grid × dimensional renderer coverage are retained.


The three scaffold opacity controls appear only under Designer → Advanced
Settings, collapsed on opening. Registry UI context `designer_advanced` routes
Enclosure opacity, Border/surface grid opacity, and Full/internal scaffold
opacity while their semantic owner remains BOARD_PRESENTATION. Stored IDs and
values remain compatible; `board.cell_volume_opacity` is the legacy internal
edge opacity key. Named Save/Load includes all three. Each slider edits its
role material only, preserving grid, style, gameplay and panel geometry.
Border is the fresh-session grid default; complete saved designs retain grid.

## P1 configuration workspace

Designer owns task navigation and a detached working copy. Cockpit layout
previews use the existing Game layout path. Appearance and camera controls use
the current mode's registry specs. Global audio, window preferences and the
legacy slice spacing field stay outside the workspace. The complete original
editor remains available for styles, profile exchange, arrangement and A/B.

Gameplay edits use a separate Game Setup model and its native validator.
Accepting a draft or loading a preset never launches play. Only an explicit
new-game action commits the validated setup to the session. Undo, redo and
reset affect previews and accepted drafts within one dimension. They cannot
reverse a game launch. Version 1 local combined presets carry a dimension,
validated setup and presentation snapshot including layout. Reject unsupported
versions, wrong dimensions and invalid data before applying either part.
Existing appearance-only profiles remain independent.

Branch codex/designer-composition continues PR #271 against codex/game-first
to isolate Designer composition and configuration from the integration branch.
Retire after integration or withdrawal with review evidence preserved.
