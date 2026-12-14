# Camera actions without cockpit layout changes

Status: proposal for review. Only the Settings entry for existing Reset View
is in the implementation scope. The view contract in
`docs/architecture/camera_gui_preset_semantics.md`
owns camera semantics. Keep the existing cockpit bounds, buttons, opacity
access, shortcuts and available board area.

## How a player uses the camera

| Intent | Entry point | Result |
|---|---|---|
| Recover orientation | Reset View at the top of in-game Settings or existing reset binding | Restore the full canonical view and fit, including the 4D basis, slice orientation and layout. Leave the session and preferences intact. |
| Bring everything on screen | Existing Fit View | Finish a pending orbit, then fit. Preserve requested orientation and slice basis. |
| Inspect from a known angle | Existing view menu | Reuse Iso, Front, Side, Back, Top and Opposite Iso. Top uses the current pitch limit. In 4D these act on slice orientation, not the slicing basis. |
| Look behind a stack briefly | Proposed Hold to inspect binding | Save the playing view once, orbit, pan or zoom while held, then return on release. |
| Recover a favorite view | Proposed Camera & 4D settings commands | Save, recall or clear one preferred view per dimension. Recall is explicit. Reset View always means canonical. |
| Change 4D slicing | Existing 4D basis commands | Keep separate from orbit and named views. Show the effective movement directions after every change. |

## Temporary inspection

First trial in 3D and 4D only. Resolve the binding through the input contract
after a conflict check. Never claim a gameplay key, wheel or mouse button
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

A later trial may make the existing orientation indicator clickable within
its current rectangle. A face activates the corresponding named action.
Retain keyboard alternatives and avoid intercepting board drags. Do not add
a second indicator. Defer projection changes and unrestricted roll.

## Acceptance before enabling proposals

- Compare cockpit and board rectangles before and after each action in both layouts.
- Exercise pending orbit, focus loss, repeat, pause, resize and reduced motion.
- Check direction hints against actual movement after turns in both reference frames.
- In a frozen session, compare native hashes, held piece, queue and setup before
  and after each action. In running play compare with the same timed tick sequence.
- Trial inspection with dense 3D and 4D boards. Compare recovery time, unintended
  inputs and loss of orientation against using Fit and Reset alone.
