# Camera actions without cockpit layout changes

Status: Fit Board (9) and temporary inspection (hold backtick in live 3D/4D)
and preferred views are in scope. The existing orientation indicator is interactive in live 3D and 4D. The view contract in
`docs/architecture/camera_gui_preset_semantics.md`
owns camera semantics. Keep the existing cockpit bounds, buttons, opacity
access, shortcuts and available board area.

## How a player uses the camera

| Intent | Entry point | Result |
|---|---|---|
| Recover orientation | Reset View at the top of in-game Settings or existing reset binding | Restore the full canonical view and fit, including the 4D basis, slice orientation and layout. Leave the session and preferences intact. |
| Bring everything on screen | 9 or existing Fit View | Finish a pending orbit, then fit. Preserve requested orientation and slice basis. |
| Inspect from a known angle | Existing view menu | Reuse Iso, Front, Side, Back, Top and Opposite Iso. Top uses the current pitch limit. In 4D these act on slice orientation, not the slicing basis. |
| Look behind a stack briefly | Hold backtick | Save the playing view once, orbit, pan or zoom while held, then return on release. |
| Recover a favorite view | In-game Settings → Camera & 4D | Save, recall or clear one preferred view per dimension. Recall is explicit. Reset View always means canonical. |
| Change 4D slicing | Existing 4D basis commands | Keep separate from orbit and named views. Show the effective movement directions after every change. |

## Temporary inspection

Use the live input contract in normal 3D and 4D play only. Never claim a gameplay key, wheel or mouse button
globally. Begin only in the active board with no text input, modal or editor
capture. Ignore auto-repeat. The input owner holds a snapshot of the view
context, current and target orientation, pan, zoom and 4D slice orientation.
The inspector changes presentation only. Block basis changes during the hold.
Gravity and the pre-existing pause policy continue unchanged. Reuse normal
movement mapping and update the directional legend to match the visible view.

Release, focus loss or opening Settings restores the snapshot once, clears
pointer capture and cancels pending inspection motion. Use immediate restoration
under Reduced Motion. Reset View cancels the snapshot before resetting. Fit
within inspection is temporary. On session replacement, mode switch, or exit,
discard the snapshot. Never restore an old view over a new board. Recompute
framing against the current viewport after a resize.

## Preferred view and orientation indicator

Store versioned, bounded orientation values separately from game setup.
Recall only in a compatible dimension. Refit for current bounds and preserve
the current 4D basis. Exclude board state, absolute pixel offsets and transient
inspection. Confirm replacement. An invalid record leaves the current view
intact. Reset Camera Preferences and Reset Controls do not erase bookmarks.

Click the horizontal arrow for Side, the vertical arrow for Top, or the
depth arrow for Front. The labels are also targets. Hover highlights the
target. Dragging from an arrow still orbits. The View Actions menu and
existing keyboard controls remain available. No extra indicator or panel.
Projection changes and unrestricted roll remain deferred.

## Acceptance before enabling proposals

- Compare cockpit and board rectangles before and after each action in both layouts.
- Exercise pending orbit, focus loss, repeat, pause, resize and reduced motion.
- Check direction hints against actual movement after turns in both reference frames.
- In a frozen session, compare native hashes, held piece, queue and setup before
  and after each action. In running play compare with the same timed tick sequence.
- Trial inspection with dense 3D and 4D boards. Compare recovery time, unintended
  inputs and loss of orientation against using Fit and Reset alone.
