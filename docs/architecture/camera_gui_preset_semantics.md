# Camera and GUI Preset Semantics

Role: architecture
Status: Stage 54E-4a reviewed green; Stage 54E-4b complete with focused visible review accepted
Scope: Godot product-shell view lifecycle, preset actions, fit/reset, and preference boundaries across Live 2D/3D/4D and replay
Canonical owner: this file
Consumes: docs/architecture/4d_presentation_interaction_architecture.md
Stage: 54E-4b focused visible review accepted
Last updated: 2026-10-30

The pending-orbit exception in section 6 supersedes earlier stage descriptions
of Fit as strictly framing-only or preserving an unsettled presented pose.
Historical E4a/E4b audit and execution records below describe their original
stage; they do not verify the R1 repair. Its source and regression case are
prepared; focused camera/cockpit suites now pass. Full integration and visual
acceptance remain pending; see
`docs/history/ui_cockpit_focused_verification_2026_10_30.md`.

## 1. Purpose, authority, and stage boundary

This document owns the forward-looking product contract for transient view
state, named view actions, Fit View, Reset View, view-context lifetime, and the
boundary between current view state and persistent shell preferences. It
consumes the accepted Live-4D pipeline `C -> B -> G_D -> L -> anchor/layout ->
V/P` without merging its state owners.

The human product semantics are accepted and Stage 54E-4a passed final
independent technical review. Stage 54E-4b implements this contract in the
Godot presentation shell and is ready for its focused visible review. No
further E4a decision gate is required unless implementation evidence reveals a
genuinely new product contradiction.

This revision clarifies and supersedes the forward-looking presentation
lifecycle chosen at Stage 54E-2d. Stage 54E-2d correctly implemented and
reviewed the then-accepted rule that Restart Game established fresh
presentation defaults. Stage 54E-4 now deliberately refines that rule:
Restart Game preserves the current view, while Reset View explicitly restores
the complete canonical view. Historical Stage 54E-2d evidence remains true.

Authority effect: clarification within existing Godot presentation authority.
There is no deterministic gameplay authority transfer, no native authority
establishment, and no change to replay, trace, snapshot, hash, RNG, or setup
identity.

## 2. Runtime audit and mismatches to be implemented later

The Stage 54E-4a audit records current implementation truth rather than
assuming the documentation is already implemented:

- `CameraRig.fit_bounds()` currently writes `_camera.projection`,
  `_target_focus`, `_fit_focus`, `_target_yaw`, `_target_pitch`,
  `_target_roll`, `_current_view_preset`, `_current_view_octant`,
  `_current_fit_state`, horizontal-reflection state/focus and the rendered
  world transform, `_base_distance`, `_zoom_multiplier`, `_target_distance`,
  `_base_orthographic_size`, and `_camera.size`. `_snap_to_targets()` then
  copies target focus/distance/yaw/pitch/roll into the corresponding current
  fields and updates camera/world/gizmo presentation. It therefore establishes
  canonical orientation and identity/diagnostic bookkeeping as well as
  fitting; it is not yet the framing-only Fit View required by this contract.
  E4b's Fit refactor and identity-state retirement are one coupled change.
- `TraceReplayApp._fit_view()` supplies canonical yaw/pitch for Live 3D and
  Live 4D and uses replay-style defaults for Live 2D and replay. Fit View must
  be split from canonical-view establishment in E4b.
- `_reset_live_2d()`, `_reset_live_3d()`, and `_reset_live_4d()` reset gameplay
  and then call `_fit_view()`. Live 4D additionally restores `B`, `L`, layout,
  and rig defaults. This violates the new restart-preserves-view rule.
- Live-mode entry and context exit currently have explicit 4D teardown/default
  seams, but equivalent canonical ownership for 2D, 3D, and replay is implicit
  in the shared camera rig. E4b must make every mode explicit.
- Live 2D currently falls through to the replay-style oblique fit defaults.
  It does not yet implement the accepted flat/front-on canonical view.
- `camera_rig.gd` owns the real selected-identity machinery:
  `_current_view_preset`, every assignment in initialization, the dead
  `frame_board()`, `fit_bounds()`, `clear_presentation_state()`, `apply_preset()`,
  `apply_framing_preset()`, and `_mark_custom_view()`; the
  `current_preset_id()` reader; and `view_status_text()`. The coupled
  `_current_view_octant` and `_current_fit_state` fields provide diagnostics
  but are currently updated through the same paths. `trace_replay_app.gd`
  reads `current_preset_id()` after action dispatch and during camera-status
  refresh, and `replay_hud.gd::set_camera_preset()` turns that identity back
  into a selected `CameraPresetSelector` item. This product model is retired
  below without discarding useful orientation/framing diagnostics.
- `CameraRig.frame_board()` has zero live callers in runtime and tests. It is
  dead combined framing/orientation/identity code, not a production path or
  compatibility surface. E4b deletes it; its responsibilities are superseded
  by the explicit arbitrary outer-orientation and framing-only seams below.
- `display.ui_scale` is declared under the registry's `display` category;
  `reset_display_settings_to_defaults()` therefore resets it, while
  `reset_accessibility_settings_to_defaults()` does not. The target ownership
  is the reverse.
- No player-facing orthographic/perspective setting exists. Every fitted view
  forces orthographic projection. `display.projection_strength` changes
  rendered cell/particle/event emphasis and is not a camera-projection choice.

These are E4b or explicitly bounded settings corrections. No runtime
correction belongs to E4a.

### 2.1 Complete current identity-value inventory

Current production paths write eight known runtime values to
`_current_view_preset`:

| Current value | Source | Public named action? | E4b disposition |
| --- | --- | --- | --- |
| `iso` | initialization, clear, fit/action paths | yes | retain as action ID only |
| `front` | `apply_preset()` / `apply_framing_preset()` | yes | retain as action ID only |
| `side` | same | yes | retain as action ID only |
| `back` | same | yes | retain as action ID only |
| `top` | same | yes | retain as action ID only |
| `opposite_iso` | same | yes | retain as action ID only |
| `custom` (`CameraPresetScript.CUSTOM`) | `_mark_custom_view()` after manual orbit/nudge/roll/pan/zoom | no; identity sentinel only | remove after all identity writers/readers and HUD selection synchronization are removed |
| `PYTHON_DIAGRAM_REPLAY_VIEW` | default `fit_bounds()` argument used by replay/2D fits; also written inside dead, zero-caller `frame_board()` | no; not present in `CameraPresetScript.PRESETS` | remove as an identity pseudo-ID; retain replay canonical numeric constants and ordinary diagnostic context; delete `frame_board()` |

`fit_bounds(view_preset=...)` does not itself validate its string parameter,
but current production callers supply only `iso` or the default replay
pseudo-ID. The table inventories actual production values rather than
speculative external misuse of that internal API.

`CameraPresetScript.label()` falls back through `definition()` to the Iso
record for an unknown ID. Consequently `view_status_text()` can render
`PYTHON_DIAGRAM_REPLAY_VIEW` as `Camera: Iso` in replay even though it is not
an Iso action. E4b removes this mislabel path by removing persistent current-
preset identity and its status/HUD consumers; it must not promote the replay
pseudo-ID into `PRESETS` or a new public action.

That unknown-ID fallback is only one defect class. Current fit and application
paths can also assign a known public ID while the rig orientation does not
match that action target. In Live 4D, `_fit_view()` passes `iso` to
`fit_bounds()` while establishing the fixed outer yaw of 205 degrees
(`views.live_4d.yaw_deg`), so the rig can display
`Camera: Iso` for a non-Iso outer mount. `_apply_live_4d_preset()` similarly
routes yaw/pitch to `L` and then lets `apply_framing_preset(id)` label the rig
with that public ID without changing its outer orientation. Retiring
`_current_view_preset` and preset-derived status/HUD labels removes both the
unknown-ID replay fallback and known-ID false-label classes. E4b must not
replace them with continuously tracked identity.

## 3. The transient current-view model

The current navigated view belongs to the current live presentation context.
It is not gameplay-run state and is not an application preference.

Transient current-view state includes, where the mode owns it:

- exact Live-4D presentation basis `B`;
- shared Live-4D slice-local orientation `L`;
- current slice anchors/layout and other layout-derived state;
- camera/view yaw, pitch, and roll;
- focus, pan, zoom, fit reference, distance, orthographic size, and reflection;
- camera projection type when the mode has no explicit projection preference;
- interpolation and fit-derived transient state; and
- any mode-local framing or orientation state needed to reproduce the current
  presented geometry.

Each state retains the semantic owner established by Stage 54E-2. Reset View
does not become the owner of `B`, `L`, layout, or framing; it owns the composite
operation that asks those owners to restore the complete canonical view for
the current mode/context.

Transient view state must not be written to shell settings merely because the
player leaves the viewport in that state. It remains excluded from native
deterministic state, game setup, snapshots, hashes, RNG identity, replay
identity, and trace identity. A future persisted arbitrary-view feature would
be an explicit saved-view/bookmark contract, not accidental current-pose
persistence. Bookmarks are out of scope.

## 4. Mutable-presentation inventory and ownership

| Property | Semantic owner | Lifetime / persistence | Reset owner |
| --- | --- | --- | --- |
| Live-4D signed basis `B` | `EXACT_BASIS` | current 4D presentation context; never persisted | Reset View through basis owner |
| Live-4D `L.local_yaw`, `L.local_pitch` | `SLICE_LOCAL_ORIENTATION` | current 4D presentation context; never persisted | Reset View through local-orientation owner |
| slice anchors, rows, columns, spacing, fit reference | `SLICE_LAYOUT` | derived current-context state; never persisted | Reset View rebuilds canonical layout |
| focus, pan, zoom, size, distance, reflection, camera orientation | mode's `OUTER_FRAMING` / camera owner | current presentation context; never persisted | Reset View through mode owner; Fit completes existing orbit targets, then reframes |
| camera projection type | `PROJECTION` presentation owner | transient canonical-view state; never persisted because no player choice exists | Reset View; Fit preserves it |
| `display.projection_strength` | persistent display presentation preference | local shell | Display Settings reset |
| `display.window_mode`, `display.windowed_size` | persistent shell/display preference | local shell | Display Settings reset |
| `display.hud_density`, `display.board_detail`, `display.show_w_labels`, `ghost.enabled`, `settled_cells.opacity` | persistent display/visibility preference | local shell | Display Settings reset |
| `theme.name` | persistent theme preference | local shell | Display Settings reset |
| `display.ui_scale` | `ACCESSIBILITY_PRESENTATION` | local shell accessibility preference | Accessibility Settings reset only |
| `accessibility.high_contrast`, `.reduced_motion`, `.show_help_hints` | `ACCESSIBILITY_PRESENTATION` | local shell | Accessibility Settings reset |
| `camera.sensitivity`, `camera.invert_y`, `camera.keep_upright` | persistent input/presentation preference | local shell | Display/camera settings reset; never Reset View |
| `replay.playback_speed`, `replay.loop_enabled` | persistent replay-player preferences | local shell; not view pose and not deterministic replay content | replay/settings owner, not Reset View |
| `interface.show_onboarding` | persistent interface preference | local shell | interface/settings owner |
| `diagnostics.show_layout_bounds` | diagnostics visibility | session only | diagnostics/settings owner |
| setup disclosure expansion | setup-surface presentation owner | ephemeral setup-surface state | setup surface, not Reset View |

Window mode/size and replay speed/loop are explicitly included so the
persistence inventory is not inferred from a subset of camera-like state.

## 5. One composite Reset View

There is exactly one ordinary player-facing command named **Reset View**.
There are no parallel ordinary reset families named Reset Camera, Reset
Orientation, Reset Slice View, Reset Layout, Reset Basis, or Reset Framing.
Internal owner-specific helpers are required, but they are implementation
seams behind the one command.

That one command must also be reachable. Every live mode invokes it through the
shared `reset` action, and replay additionally exposes the `Reset View` footer
button; the live footer is hidden by the live declutter mode, so a live mode
that documents a Reset View button it does not present is a defect. Player-facing
control help is executable truth: each listed camera command must name the
binding the runtime actually routes. Live 3D therefore documents its Fit View
affordance as the viewport double-click, because `F` is Rotate XZ in that mode.

Reset View preserves gameplay, frozen setup, deterministic identity, replay
content, and every persistent preference. It restores the complete canonical
view for the current mode/context. Projection is restored only as part of that
canonical transient view, never by changing a persistent display preference.

In Live 4D, the composite operation restores identity `B`, default `L`, the
canonical adaptive layout and anchors, canonical outer orientation/reflection,
and canonical fitted focus/pan/zoom/framing. It also restores any other
transient view state the implementation audit proves is needed for the same
canonical result. The operation changes no native gameplay state.

## 6. Fit View completes the requested orbit, then fits

There is one separate ordinary command named **Fit View**. Per the owner
decision of 2026-10-27, it first completes any pending outer-camera orbit by
copying the existing requested yaw/pitch/roll targets into presented state,
then frames the board/content at that stable pose. It does not choose a new
orientation target or restore a canonical view. With no pending orbit,
orientation is unchanged.

Fit View preserves gameplay, `B`, `L`, slice layout and anchors, semantic
arrangement, requested orientation, projection type, reflection-active state,
accessibility/display preferences, and replay content. After completing the
pending orbit, it may change focus, pan, zoom, distance/orthographic size, and
fit reference as required to frame the current geometry. Fit measurements,
anchor and board demand use that same settled pose. If presented yaw changes,
relative-control consumers are notified after the fit is coherent. Advancing
the camera afterward must not move it away from the fitted pose.

E4b must provide explicit rig-side orientation and framing operations plus the
app-side composition seam:

```text
CameraRig.establish_outer_view(yaw, pitch, roll, reflection_active)
CameraRig.fit_current_bounds(bounds, margin)       # settles existing orbit targets, then fits
TraceReplayApp._establish_canonical_view_and_fit(mode)
```

`camera_rig.gd` owns `establish_outer_view()`. It accepts arbitrary absolute
yaw, pitch, and roll values plus the required horizontal-reflection active
state; it is not limited to the six public action IDs. It writes the three
orientation targets and reflection-active state, then uses an orientation-only
snap to copy yaw/pitch/roll into current state and update the camera, derived
reflection transform, and orientation gizmo immediately. Reflection pivot is
derived from the current framing focus, so a later framing update recomputes
the presentation transform around that focus without changing whether
reflection is active.

`establish_outer_view()` is presentation-only. It performs no bounds
calculation or fitting and does not change focus/pan, fit reference, zoom,
distance, orthographic size, or projection. It does not assign action/preset
identity or identity-derived diagnostics. It must not mutate `B`, `L`, slice
layout/anchors, gameplay/replay content or deterministic identity, persistent
preferences, or shell settings. It must not call the current broad
`_snap_to_targets()`, because that helper also copies framing targets; E4b
provides the bounded orientation-only snap/update needed by this contract.

The existing `fit_bounds()` path is replaced by `fit_current_bounds()`; it
must not choose yaw/pitch/roll targets or write reflection-active state,
projection, or identity bookkeeping. Completing the existing orientation
targets before fitting is the bounded exception described above.
Public `_fit_view()` calls only
`fit_current_bounds()`. Mode entry, context re-entry, application
initialization, and Reset View call
`TraceReplayApp._establish_canonical_view_and_fit(mode)`. That orchestrator
first restores the mode-specific semantic owners (`B`, `L`, layout and
canonical projection where applicable), then calls `establish_outer_view()`
with that mode's arbitrary canonical outer yaw/pitch/roll/reflection values,
and finally calls `fit_current_bounds()`.

Live 4D keeps the two orientation layers separate. Canonical Reset/re-entry
sets default `L` through `SliceLocalOrientation`, never through
`establish_outer_view()`. It calls `establish_outer_view()` only for the fixed
Live-4D outer mount and active reflection, then performs framing-only fit.

## 7. View lifetime and lifecycle matrix

The preservation boundary is the presentation context, not the individual
Tetris run.

| Operation | 2D | 3D | Live 4D | Replay | Gameplay / deterministic content | Persistent preferences |
| --- | --- | --- | --- | --- | --- | --- |
| Fit View | finish pending orbit, reframe flat view | finish requested orbit; reframe | preserve `B`, `L`, layout and outer targets; finish pending outer orbit, reframe | finish requested replay orbit; reframe | unchanged | unchanged |
| Reset View | canonical flat view + fit | canonical 3D view + fit | identity `B`, default `L`, canonical layout/view + fit | canonical replay view + fit | unchanged | unchanged |
| Restart Game | preserve current view | preserve current view | preserve complete current `B/L/layout/V/P` | n/a | reset live gameplay | unchanged |
| new game, same mode/context | preserve current view | preserve current view | preserve complete current view | n/a | establish new live gameplay | unchanged |
| game over/loss | preserve until transition or Reset View | same | same | n/a | follows gameplay owner | unchanged |
| Change Setup / setup exit | destroy live presentation context | destroy | destroy | n/a | current live session ends per setup flow | unchanged |
| return to menu | destroy current presentation context | destroy | destroy | destroy replay presentation context | mode/session owner applies | unchanged |
| mode change | destroy old mode context | destroy | destroy | destroy | mode owner applies | unchanged |
| re-enter after exit/change | fresh canonical mode view | fresh canonical mode view | fresh canonical mode view | fresh canonical replay view | unchanged by view establishment | load/retain |
| application restart | fresh canonical mode view | fresh canonical mode view | fresh canonical mode view | fresh canonical replay view | loaded/created separately | load |

`Change Setup` is a teardown/re-entry in the current scene flow and therefore
belongs to the context-exit category. E4b must not invent hidden persistence to
recreate the old pose after that transition. A configured or random new game
started without leaving the live presentation context preserves the view.

Main Menu likewise destroys the transient presentation context, but it does
not authorize a HUD-only Viewer screen switch to expose a cleared live renderer
while a native session is retained. If Viewer navigation returns to retained
live gameplay after that exit, the request must route through the app lifecycle
owner: native gameplay remains unchanged and the mode establishes its fresh
canonical presentation before the Viewer becomes interactive. The previous
noncanonical pose is intentionally not restored across Main Menu. Replay mode
uses its separate replay owner and must not execute the live re-entry seam.

## 8. Named view presets are actions

Named view presets are commands that move the relevant mode-owned orientation
to a named target and then establish the declared framing baseline. They do not
enter a persistent named mode.

After manual rotate, pan, or zoom, no preset needs to remain selected. The
product does not require `Top (modified)`, `Oblique (modified)`, `Custom`, or a
continuously derived current-preset identity. Consequently:

- `camera_rig.gd::_current_view_preset`, `_mark_custom_view()`, and
  `current_preset_id()` are removed;
- `view_status_text()` stops labelling the current camera from
  `_current_view_preset`, while useful orientation/framing diagnostics remain;
- the two `TraceReplayApp` reads of `current_preset_id()` and
  `ReplayHud.set_camera_preset()` are removed, and the selector becomes a true
  action surface with no selected-state synchronization;
- pan/zoom never decide named-preset membership;
- `CameraPresetScript.CUSTOM` and its special `label()` branch are removed once
  those identity consumers are gone; and
- `_current_view_octant` and `_current_fit_state` remain useful diagnostic
  concepts but are renamed/refactored as non-identity view-context and framing-
  status bookkeeping, with every current writer and test updated.

`resolve_id()` and a `0.001`-radian preset-membership tolerance were earlier
design proposals. Neither exists in runtime, neither belongs to the accepted
product model, and E4b has no runtime removal work for either. The separate
`0.001` literals currently used as ordinary numerical safety denominators or
test tolerances are not preset-membership machinery. Preset application may
assert that a target was reached using ordinary test tolerances; that is
conformance evidence, not persistent product identity.

The six current public IDs and labels remain compatibility actions with their
existing targets. In Live 4D, yaw/pitch target `L`; in Live 3D and replay they
target the legitimate outer orientation owner. They are not exposed in Live
2D. Every action preserves `B` and layout, sets zero roll where the mode owns
roll, and restores the fitted framing baseline as accepted on 2026-08-17. An
outer-view action may establish reflection only when reflection is part of the
mode/action's defined outer-view target. The current public 3D/replay action
targets use `reflection_active = false`. Live-4D named actions target `L`, have
no reflection semantics, and preserve the existing outer reflection. Fit and
all framing-only helpers always preserve reflection-active state.

| Action ID / label | Absolute yaw target | Absolute pitch target |
| --- | --- | --- |
| `iso` / Iso | 32° (`views.iso.yaw_deg`) | 26° (`views.iso.pitch_deg`) above the board; Live 4D converts it to slice pitch −6° |
| `front` / Front | `0.0` | `0.0` |
| `side` / Side | `PI / 2` | `0.0` |
| `back` / Back | `PI` | `0.0` |
| `top` / Top | `0.0` | 60° (`views.top.pitch_deg`) above the board; Live 4D converts it to slice pitch −40° (`CameraRig.live_4d_angles`), equal to `NORMAL_GAMEPLAY_MIN_PITCH_RAD` today |
| `opposite_iso` / Opposite Iso | −148° (`views.opposite_iso.yaw_deg`) | 26° (`views.opposite_iso.pitch_deg`) above the board; Live 4D converts it to slice pitch −6° |

The UI behaves as an action surface, not proof that one option remains
selected. Subsequent manual changes do not create a new identity.

### 8.1 Stage 54E-2c adapter disposition

`CameraRig.apply_framing_preset(id)` does not survive under that name or
signature. E4b refactors it into an ID-independent
`restore_fitted_framing()` operation because all six action definitions have
the same `zoom = 1.0` and `pan = Vector3.ZERO`; those fields are removed from
`CameraPresetScript.PRESETS` as non-information.

The framing operation may set target/current focus to `_fit_focus`, restore
the framing zoom multiplier to `1.0`, update target/current distance, and
restore the orthographic size from `_base_orthographic_size` on the currently
supported orthographic path. It may update the non-identity framing-status
diagnostic. It must not write yaw, pitch, roll, projection type, reflection-
active state, `B`, `L`, layout/anchors, action identity, or accessibility/
display preferences. When focus changes, presentation rendering may recompute
the already-selected reflection transform around that focus; this is derived
framing presentation and does not change reflection-active semantics. Its
snap/update helper must otherwise be framing-only rather than incidentally
copying orientation targets.

Live 4D action dispatch is renamed from
`TraceReplayApp._apply_live_4d_preset(id)` to
`TraceReplayApp._apply_live_4d_view_action(id)`, which sends the
definition's yaw/pitch to `_set_live_4d_local_orientation()` and therefore to
the legitimate `L` owner, then calls `restore_fitted_framing()`. The framing
helper never sees or owns Live-4D orientation.

`CameraRig.apply_preset(id)` is replaced by
`CameraRig.apply_outer_view_action(id)`, the 3D/replay view-action orientation
seam. It validates the public action ID, resolves its legitimate mode-specific
outer target, calls `establish_outer_view(yaw, pitch, 0.0, false)` for the
current public 3D/replay actions, and then composes
`restore_fitted_framing()`. A future action could pass reflection true only if
its normative outer-view target explicitly includes reflection. The action
does not create selected-preset identity. `TraceReplayApp` remains the mode-
aware dispatcher: Live 4D takes the `L` path without calling
`establish_outer_view()` or changing reflection, while 3D and replay take the
outer-rig path. Live 2D exposes no named orientation actions.

## 9. Mode-specific canonical view contracts

The common user concept is View. Internal ownership remains mode-specific.

### 9.1 Live 2D

The canonical 2D presentation is genuinely flat and simple: an orthographic,
front-on board with no gratuitous yaw, pitch, roll, perspective, or oblique
depth presentation. For the current XY board plane this means yaw `0`, pitch
`0`, roll `0`, no horizontal reflection, and orthographic projection. Reset
View restores that view and fits it. Fit View only reframes it. The six
orientation presets remain absent.

Unified controls K4 lets the player turn this board freely. Yaw and pitch have
no limits: the camera's axes are built from the two angles (yaw about the
board's vertical, then pitch about the yawed right axis), so the picture never
flips at the poles, as aiming with a fixed up vector would. 90° steps count
whole turns, so four return exactly. Front and Back face the board and keep pan
and zoom. While the board is turned, its lower-left corner says which way it
faces and where the board's down points. 3D and 4D keep their own camera
path, with bounded pitch only in Play under Tilt Lock.

E4b must replace Live 2D's current fall-through to replay-style oblique
`fit_bounds()` defaults with an explicit 2D canonical-view owner/path. This is
not authorization for a broader 2D visual redesign.

### 9.2 Live 3D

`CameraRig` is the legitimate 3D orientation and framing owner. The canonical
view is the existing accepted external diagram view (`LIVE_3D_DISPLAY_YAW_RAD`,
`LIVE_3D_DISPLAY_PITCH_RAD`, zero roll, orthographic projection, no 4D
reflection): yaw `0.5585053606381855`, pitch `0.4537856055185257` today. Reset View restores
that orientation and fits. Fit View completes the existing requested orbit
before reframing, preserving its targets and projection. Live-4D `B` and `L`
do not exist in this mode.

### 9.3 Live 4D

The canonical view composes identity `B`, default `L`, adaptive canonical
layout, the accepted fixed outer mount/reflection, orthographic projection,
and fitted framing. Canonical/default `L` is explicitly
`local_yaw = 0.0`, `local_pitch = 0.0`. The current accepted mount is yaw
205° and pitch 20° (`views.live_4d`), zero roll, with horizontal
reflection active. Reset View restores all of it through the separate owners.
Fit View preserves `B`, `L`, layout, requested outer mount/orientation,
reflection-active state and projection. Any pending outer orbit completes
before framing, per section 6; it never resets `L`.

### 9.4 Replay

Replay uses the replay camera/presentation owner and current replay content; it
does not receive Live-4D `B` or `L`. Reset View restores the canonical replay
diagram orientation (yaw `0.5585053606381855`, pitch
`-0.4537856055185257`, zero roll), orthographic projection, no horizontal
reflection, and fits it. Fit View preserves current replay
orientation/projection and reframes. Both operations preserve the loaded
replay document, frame index, state hashes, events, and deterministic replay
identity. Replay speed and looping are persistent replay-player preferences,
not view state.

## 10. Projection and preference reset ownership

The projection audit is resolved: Tet4D has no meaningful player-selectable
orthographic/perspective preference. Camera projection type is therefore part
of the canonical transient view for each relevant mode. Reset View restores
the canonical projection; Fit View preserves the current projection while
framing. Application restart and context re-entry establish the canonical
projection. E4b adds no projection setting.

The currently supported fitted production path is orthographic, so projection
preservation is not presently observable across multiple selectable projection
types. Fit must not assign projection, and the supported orthographic state
must remain unchanged. Acceptance does not invent a perspective-mode regression. If another projection mode is added later, the
same invariant becomes directly executable across those modes.

`display.projection_strength` remains a persistent renderer-emphasis setting
and is preserved by Fit View, Reset View, Restart Game, and context changes.

UI scale is an accessibility presentation preference even though its current
registry ID begins with `display.`. Target reset behaviour is:

| Operation | UI scale |
| --- | --- |
| Reset Display Settings | preserve |
| Reset Accessibility Settings | restore accessibility default |
| Reset View | preserve |
| Fit View | preserve |
| Restart Game | preserve |

E4b, or one separately routed bounded settings correction completed before its
acceptance, must reconcile the registry/reset mechanism and tests. Display
Reset is not an authorized cross-owner composite.

## 11. Exact Stage 54E-4b implementation plan

E4b is one semantic implementation objective. It may use an explicitly bounded
settings sub-commit if UI-scale ownership is clearer that way, but it must not
absorb unrelated human-review defects.

| Component / current owner | Exact current symbols and callers | Required E4b target |
| --- | --- | --- |
| `scripts/rendering/camera_rig.gd` — identity and diagnostics | `_current_view_preset`; writes in initialization, dead zero-caller `frame_board()`, `fit_bounds()`, `clear_presentation_state()`, `apply_preset()`, `apply_framing_preset()`, `_mark_custom_view()`; readers `current_preset_id()` and `view_status_text()`; coupled `_current_view_octant` / `_current_fit_state` | remove `_current_view_preset`, `_mark_custom_view()`, and `current_preset_id()`; remove every write/read; make `view_status_text()` report projection, numeric orientation/framing, non-identity context, and framing status without `CameraPresetScript.label()`; thereby remove both replay unknown-ID fallback and known-ID false labels such as Live-4D `Camera: Iso` at outer yaw 205 degrees; rename/refactor octant/fit fields as retained diagnostics; update every writer plus `test_camera_rig.gd` and direct-field/status assertions in `test_live_2d_shell.gd` |
| `scripts/rendering/camera_rig.gd` — outer orientation | no bounded arbitrary absolute outer-orientation seam; `fit_bounds()` and `apply_preset()` currently combine subsets of this responsibility with framing/identity; broad `_snap_to_targets()` copies both orientation and framing targets | add `establish_outer_view(yaw, pitch, roll, reflection_active)` exactly as section 6 specifies; write target and snapped current yaw/pitch/roll plus reflection-active presentation state only; use an orientation-only snap/update; support arbitrary mode canonical values as well as action targets; perform no fitting and change no projection, framing, identity, `B`, `L`, layout, gameplay/replay content, or preferences |
| `scripts/rendering/camera_rig.gd` — fit and action seams | `fit_bounds()`, `apply_framing_preset(id)`, `apply_preset(id)`, `_snap_to_targets()`; dead `frame_board()` has zero runtime/test callers | delete `frame_board()` with no compatibility replacement; replace `fit_bounds()` with `fit_current_bounds(bounds, margin)`, which completes existing orientation targets before projected sizing but never chooses new targets or writes projection/reflection-active state/identity; canonical state is established by `TraceReplayApp._establish_canonical_view_and_fit(mode)` using `establish_outer_view()` before fit; replace `apply_framing_preset(id)` with ID-independent `restore_fitted_framing()` under section 8.1; replace `apply_preset(id)` with `apply_outer_view_action(id)`, which resolves a 3D/replay action target and calls `establish_outer_view()` before that framing helper; keep low-level orientation and framing snaps separate; Fit explicitly composes them in section 6 order |
| `scripts/presentation/camera_preset.gd` — action definitions | six `PRESETS` records with yaw/pitch/zoom/pan; `CUSTOM`; `label()` fallback/special case | retain the six IDs, labels, yaw, and pitch as action definitions; remove uniform `zoom`/`pan`; remove `CUSTOM` and its label branch after camera/HUD identity retirement; keep unknown-ID validation explicit; update `test_live_board_visual_grammar.gd`, `test_camera_rig.gd`, and preset assertions in `test_live_2d_shell.gd`. No `resolve_id()` or membership-tolerance runtime work exists |
| `scripts/app/trace_replay_app.gd` — dispatch and lifecycle | `camera_preset_requested` callback; `_apply_live_4d_preset()`; `_fit_view()`; `current_preset_id()` reads at action completion and `_refresh_camera_status()`; entry/reset/new-game/setup/menu/mode paths | remove both identity reads and HUD selection sync; replace the Live-4D seam with `_apply_live_4d_view_action(id)` routing yaw/pitch through `L`, preserving outer reflection, then calling `restore_fitted_framing()`; dispatch 3D/replay through `apply_outer_view_action(id)`; route public Fit to `fit_current_bounds()` only; add `_establish_canonical_view_and_fit(mode)`, which chooses canonical mode values, resets `B`/`L`/layout/projection through their owners, calls `establish_outer_view()` for outer mount/reflection, then fits; preserve view across live reset/same-context new game; canonicalize only at entry, Reset, re-entry, and application initialization; retain teardown on setup/menu/mode exit |
| `scripts/ui/replay_hud.gd` — View surface | `CameraPresetSelector` `OptionButton`, `set_camera_preset(id)`, `camera_preset_requested`, `fit_view_requested`, `basis_reset_requested`, and its Reset View button | replace the selected `OptionButton` model with an action menu/button surface that emits the same six IDs but displays no persistent selection; remove `set_camera_preset()`; hide named actions in 2D; rename the misleading basis signal to `reset_view_requested` and connect it to mode-aware composite reset; expose exactly one Reset View and one Fit View; retain status text without a named-current-view claim |
| `scripts/input/live_input_contract.gd`, `scripts/ui/replay_hud.gd`, `scripts/ui/onboarding/live_onboarding_model.gd` — help/input wording | Camera/Framing groups, `LIVE_4D_HELP_TEXT`, quick-help rows, and onboarding copy including the incorrect current sentence “Fit View restores orientation” | use View terminology; state Fit completes the requested orbit before framing, Restart preserves same-context view, and Reset restores the complete canonical view; route one composite Reset View and one Fit View with the section 6 orbit-completion exception; add no reset families; update `test_live_input_contract.gd` and `test_replay_viewer_layout.gd` |
| Live 2D path (`TraceReplayApp` + `CameraRig`) | `_fit_view()` falls through to default replay yaw/pitch/pseudo-ID | canonical establishment calls `establish_outer_view(0.0, 0.0, 0.0, false)` and establishes orthographic projection before fit; Fit uses section 6 and exposes no named orientation actions |
| Live 3D path (`TraceReplayApp` + `CameraRig`) | `_fit_view()` supplies `LIVE_3D_DISPLAY_*`; preset callback calls `apply_preset()` | canonical Reset calls `establish_outer_view(LIVE_3D_DISPLAY_YAW_RAD, LIVE_3D_DISPLAY_PITCH_RAD, 0.0, false)` and establishes orthographic projection before fit; Fit preserves requested orientation/projection/reflection; named actions resolve their target and call the same outer-orientation seam followed by framing restoration |
| Live 4D owners (`TraceReplayApp`, basis/orientation/layout owners, `CameraRig`) | `_restore_live_4d_presentation_defaults()`, `_reset_live_4d_view()`, `_apply_live_4d_preset()`, `_fit_view()` | canonical Reset composes identity `B`, `L=(0.0,0.0)`, layout, orthographic projection, `establish_outer_view(LIVE_4D_DISPLAY_YAW_RAD, LIVE_4D_DISPLAY_PITCH_RAD, 0.0, true)`, and fit; Fit preserves `B`/`L`/layout and requested outer orientation, completing any pending outer orbit before framing; named action orientation always bypasses the rig and reaches `L`, preserving outer mount/reflection |
| Replay path (`TraceReplayApp` + `CameraRig`) | default `fit_bounds()` path writes `PYTHON_DIAGRAM_REPLAY_VIEW`; `view_status_text()` falls back to Iso label | canonical Reset establishes orthographic projection, calls `establish_outer_view(PYTHON_DISPLAY_YAW_RAD, PYTHON_DISPLAY_PITCH_RAD, 0.0, false)`, then fits; Fit preserves requested orientation/projection/reflection/content; remove pseudo-ID assignment and `Camera: Iso` fallback without creating a public replay preset |
| `config/shell_settings_registry.json` — UI-scale declaration | `display.ui_scale` is category `display`, persistent local-shell preference | preserve the stable setting ID and persistence, change operational category/ownership to accessibility so generated/reset routing agrees with the accepted owner |
| `scripts/ui/settings_panel.gd` — reset routing | `reset_display_settings_to_defaults()` resets `display/theme/camera`; `reset_accessibility_settings_to_defaults()` resets `accessibility` | with the registry category corrected, Display Reset preserves UI scale and Accessibility Reset restores it; update `test_shell_display_settings.gd`, `test_shell_settings_persistence.gd`, and `test_accessibility_runtime.gd` expectations |

Implementation ordering:

1. Add `establish_outer_view()`, its orientation-only snap/update, and the
   separate framing helpers, with Fit composing orbit completion and framing
   as section 6 requires, and snapshots that expose every affected
   property; delete zero-caller `frame_board()`.
2. Route mode entry and Reset View through canonical establishment plus fit.
3. Route Fit View through orbit completion followed by framing, per section 6.
4. Decouple live gameplay reset/new-game from presentation reset.
5. Make teardown/re-entry explicit for every mode.
6. Convert named presets to actions and remove obsolete selected identity.
7. Reconcile UI-scale reset ownership.
8. Update tests, help, RDS/architecture evidence, and real-window acceptance.

Forbidden adjacent work: the 3D arrow/control resolver defect, NEXT geometry,
slice spacing, grid/wireframe styling, 4D board-volume redesign, cockpit
consolidation, Hold, Explorer, topology, native gameplay, and replay/trace
schema changes.

## 12. Automated evidence required for E4b

Tests must capture complete presentation snapshots before and after each
operation, alongside deterministic state/hash evidence where applicable.

- **Outer-orientation seam:** call `establish_outer_view()` with arbitrary
  values that are not public action targets and with reflection both false and
  true; assert target and current yaw/pitch/roll plus reflection update
  immediately while projection, focus, fit reference, zoom, distance/size,
  identity-free diagnostics, `B`, `L`, layout, content, and preferences remain
  unchanged. Assert no production/test caller or definition of `frame_board()`
  remains.
- **Live-4D Reset View:** mutate `B`, `L`, layout-affecting transient state,
  pan, zoom, focus, and framing; invoke Reset View; assert the complete
  canonical presentation and unchanged gameplay snapshot/hash.
- **Fit View in every mode:** begin from noncanonical orientation and, in 4D,
  nonidentity `B`, nondefault `L`, and current layout; invoke Fit; assert
  orientation targets and basis/layout/projection state unchanged, existing
  pending orbit completed, gameplay/replay content unchanged, and only required
  framing changed afterward. Advance the camera and check actual projected
  corners remain contained and presented yaw consumers were notified.
  On today's production path,
  assert orthographic projection remains orthographic and the Fit code performs
  no projection assignment; do not fabricate a supported perspective case.
- **Restart/new game:** mutate the current view, restart gameplay and start a
  new game within the same presentation context; assert gameplay reset/new-game
  semantics and exact view preservation.
- **Context re-entry:** mutate view, exit through setup/menu/mode change, and
  re-enter; assert fresh canonical view rather than the prior pose.
- **2D:** assert entry/reset yaw, pitch, roll, projection, reflection, and
  camera-space presentation are flat/front-on and simple.
- **3D:** assert Reset restores canonical 3D orientation and Fit preserves a
  manually requested orientation, completing pending interpolation first.
- **Replay:** assert Reset/Fit affect presentation only and preserve document,
  frame, events, and deterministic content.
- **Preset actions:** every action reaches its target; subsequent manual
  rotate/pan/zoom creates no required `Custom` or selected-preset identity.
  Assert current 3D/replay actions establish reflection false, Live-4D actions
  preserve the fixed outer reflection while changing only `L` orientation, and
  no status/HUD output derives a named current-view label.
- **Persistence:** application restart does not restore transient
  pan/zoom/yaw/pitch/roll/`B`/`L`/layout/fit state; persistent shell,
  accessibility, input, display, and replay-player preferences reload.
- **UI scale:** Display Reset preserves it; Accessibility Reset restores its
  default; Reset View, Fit View, and Restart Game preserve it.
- **Isolation:** no view operation changes setup identity, native snapshot,
  state hash, RNG identity, trace identity, or replay identity.

## 13. Focused E4b human-visible review

After automated evidence passes, record a real-window Godot 4.7.1 review with
environment and per-scenario evidence. Verify:

- 2D entry and Reset View are flat, front-on, and simple;
- Fit completes the requested orbit, preserves its targets/layout/basis, and
  keeps content fitted after subsequent camera advancement;
- Reset View restores the complete canonical view in 2D, 3D, 4D, and replay;
- Restart Game and same-context new game preserve the current view;
- setup/menu/mode exit followed by re-entry establishes a fresh canonical view;
- named presets behave as actions and no selector falsely claims a persistent
  identity after manual manipulation;
- UI-scale, Display Reset, and Accessibility Reset behave coherently; and
- 3D, 4D, and replay use their actual owners rather than simulated Live-4D
  state.

This is focused E4b acceptance, not the integrated Stage 54F human audit.
Visual plausibility does not replace deterministic-isolation tests.

## 14. Independent E4a review closure and handoff

The corrected design closes the independent review findings at contract level:

- UI scale has one accessibility owner and an exact operational reset target.
- Fit has a bounded orbit-completion and framing path separate from canonical establishment.
- the contradictory continuous preset-identity model is removed rather than
  repaired;
- the lifecycle matrix covers 2D, 3D, 4D, replay, restart, same-context new
  game, setup/menu/mode exit, re-entry, and application restart;
- E4b was explicitly gated on a green final confirmation review, which is now
  satisfied; and
- window mode/size plus replay speed/loop complete the mutable-presentation
  inventory.

The follow-up technical re-review findings are also closed at design level:
the real identity machinery is assigned to `camera_rig.gd`; nonexistent
`resolve_id()`/membership-tolerance removal work is eliminated; both Stage
54E-2c adapter halves have concrete dispositions; the eight-value runtime
inventory and replay pseudo-ID mislabel are explicit; canonical Live-4D
`L=(0.0,0.0)` is numeric; projection evidence matches the supported
orthographic path; and the complete `fit_bounds()` mutation/bookkeeping set is
routed with the identity retirement.

The final two blocking findings are closed at design level: arbitrary
canonical outer orientation/reflection now has the exact rig-owned
`establish_outer_view()` seam and composition order; zero-caller
`frame_board()` is deleted in E4b; both unknown-ID and known-ID false status
labels are retired; and action, canonical-reset, Live-4D `L`, reflection, and
framing routing are mutually consistent.

The independent final confirmation review verified the transient/persistent
split, composite Reset View, Fit isolation, restart preservation, context
re-entry, mode-specific canonical views, flat 2D target, UI-scale ownership,
projection conclusion, obsolete-identity removal plan, E4b implementability,
programme status, and human-finding ownership.

Remaining human decisions: none. The accepted human semantics are not reopened
by this technical correction.

## 15. Scope exclusions

Stage 54E-4a implements no camera, settings, movement, NEXT, renderer, spacing,
grid, cockpit, Hold, topology, Explorer, campaign, physics, simulation, or
general GUI changes. Separate defects remain open when documented; recording
them is not a fix.

## 16. Stage 54E-4b implementation record

The Godot runtime now implements the accepted ownership model:

- `CameraRig.establish_outer_view()` uses an orientation-only snap;
  `fit_current_bounds()` now completes existing orientation targets before its
  framing snap, while `restore_fitted_framing()` remains framing-only;
- the app composes explicit canonical projection, mode-owned orientation/state,
  and framing for 2D, 3D, Live 4D, and replay;
- Restart Game and same-context New Random Game preserve current view, while
  menu/setup/mode exit clears it and re-entry establishes canonical view;
- Live-4D `B`, `L`, layout, outer mount/reflection, and framing remain separate;
- the six retained IDs are stateless actions; continuous identity, `Custom`,
  pseudo-preset status labels, ID-owned framing, and `frame_board()` are gone;
- ordinary 2D exposes no named view-action surface and opens/resets at exact
  front-on orthographic yaw/pitch/roll zero; and
- `display.ui_scale` retains its persisted ID/schema while Accessibility Reset,
  rather than Display Reset, owns its default restoration.

The historical E4b tests cover seam isolation, all-mode canonical reset, the
then-framing-only Fit, gameplay/preference preservation, restart/new-game/context lifecycle,
action routing, retirement checks, and reset-category persistence. This record
does not claim the required focused real-window review has been accepted.

## Mouse pan coordinate boundary

Mouse-motion `relative` delivered to the app is in root-viewport units.
`GameplayViewportSurface.root_delta_to_render`, delegated through ReplayHud,
converts it by the inverse surface canvas transform and the actual render-size
to logical-size ratio. Translation is excluded from the delta. CameraRig's
`pan_screen` consumes render pixels; it retains existing direction/reflection
semantics. A projected point follows the requested root-space drag distance
across UI scales and render densities. Window stretch is not applied twice.

## Game Settings visit

Opening Game Settings from play is a temporary visit within the same
presentation context. Returning via Back preserves the camera. Reset View
returns to that context and applies section 5. Leaving for Main Menu still
destroys the view. Additional actions are proposed in
`docs/plans/game_camera_actions.md`. They are not active policy.

### Fit Board and temporary inspection

In live play 9 invokes the existing Fit View operation. Explorer keeps its
own 9 binding. In normal 3D and 4D play hold backtick to inspect with the
usual camera controls. Release, Settings or focus loss restores the previous
pose and framing immediately, including any pending orbit. Resize refits at
the restored orientation. Block basis turns while inspecting. Reset and
session replacement supersede the hold. Neither action changes gameplay
timing, preferences or cockpit geometry. See docs/plans/game_camera_actions.md.

### Preferred views

In-game Settings → Camera & 4D offers one explicit save, recall and clear
slot per dimension. Confirm replacement or deletion. Save the requested
outer yaw and pitch for 2D and 3D, or the shared local slice angles for
4D, after ending inspection. Recall resumes the same session and fits
current bounds without changing the slicing basis, layout or game state.
No automatic recall. Reset View, camera preferences and controls leave
saved views alone. Missing or invalid records cannot change the camera.

### Interactive orientation indicator

In normal live 3D and 4D use the existing rendered axes, with no change to
layout or viewport. Pick the nearest projected arrow or label. Horizontal
selects Side, gravity selects Top and depth selects Front. These slots
follow the visible frame even when 4D axis labels change. Dispatch through
the same named action as the menu and preserve the slicing basis.
A primary click must finish on the same target. Movement beyond four
logical pixels becomes an ordinary orbit with the full initial delta.
Cancel on focus loss or navigation. Keep double-click Fit, pan, wheel,
inspection and existing keyboard alternatives. Exclude 2D and Explorer.

### Help contract

Every player control must ship with visible instructions in Help for its
applicable modes. Full Help includes alternate bindings, menu and pointer
actions even when the cockpit omits them. Update the Help coverage test
alongside input changes. Show pause/resume first. Give temporary inspection
its own hold/release instructions and display the backtick glyph plus Mac
key guidance. Do not promise a fixed physical location across layouts.
These additions are confined to Help and do not change cockpit hints.

## Camera numeric ownership

`godot/Tet4D.Godot/config/camera_tuning.json` owns every camera tuning value:
view angles in degrees (replay, Iso, Opposite Iso, Top, Live 4D mount), orbit
pitch limit, sensitivity and interpolation rate, zoom sensitivity, distance and
orthographic bounds, fit margins, Live 4D step angles, orientation-indicator
geometry and pick radius, and the preferred-view file budget in bytes.
`CameraTuning` (`scripts/presentation/camera_tuning.gd`) validates the file and
reads it; a missing value fails loudly with NAN. CameraRig keeps its constant
names as static variables read from the file at load, CameraPreset builds Iso,
Top and Opposite Iso from it and exposes the pitch limit, pick radius and file
budget to input and persistence. Live 3D opens on the Iso angles, so the two
share one value. Front, Side and Back stay cardinal directions in code. Local
4D pitch retains its own asymmetric bounds.
The shell settings registry owns locked-cell opacity bounds and default.
The in-game Cells presets must lie inside that range and descend; the
invalid-configuration tests derive their cases from the registry spec, so a
range change cannot let one rejection stand in for another.
Saving a preferred view checks the same byte budget before replacement
(equality fits), so the reader never rejects a file the writer accepted and
an oversized save leaves the previous file and creates no temporary file.
