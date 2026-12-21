# Gameplay-focused Concept C

Role: reference
Status: active
Source of truth: docs/BACKLOG.md
Supersedes: none

Submitted for Claude review on 14 December 2026. Track device evidence
in the [acceptance ledger](game_designer_acceptance.md). Decide whether
to accept the Faint floor independently of the VIEW widget comparison.
Decision pending. The owner has already sent the concept for review. No runtime change or new default is authorized by this brief.

## Decision to review

Can a player read a dense board, reveal an obscured cell and return to the
playing angle without leaving play or losing the movement reference?

Keep the approved layouts (`docs/design/graphical_language/README.md`) as
controls for the experiment. A (bottom controls) remains the default. B
(side controls) remains selectable. The older Concept C image in the visual
reference library supplies material examples. Its left rail and deferred
4D selector have no approval here. Keep separate W slices.

Use Designer to preview C on the shared Game cockpit. The player should
be able to use Game without Designer. Preserve the existing one-way
dependency and Designer contract (`docs/architecture/live_presentation_designer.md`).
No fork of the game, settings store, renderer or input map.

## Information hierarchy

| Module | Visible during play | Available on demand |
| --- | --- | --- |
| Board | Preserve A's board allocation and active-piece contrast | Keep normal orbit, pan and zoom gestures |
| PIECE | NEXT and HOLD, including hold availability | Existing piece details |
| MOVE | B's directional diagram, movement keys, drop and hard drop | Reference-frame explanation in Help |
| ROTATE | Active rotation pairs with directions | Expand the plane reference, including all six pairs in 4D |
| VIEW | Interactive orientation indicator, camera gestures, Fit Board, Reset View and locked-cell opacity | Named and preferred views, inspection instructions, 4D basis actions and a Visibility link |
| STATUS | Compact score, level and cleared lines, planes or hyperplanes | Objective and session details |
| GAME | Pause and resume | Restart, new game and setup |

### Layout to prototype

Start with A's board rectangle. Try NEXT and HOLD at the top of its right
column, VIEW immediately below, and a compact status line. Use the existing
lower strip for MOVE, ROTATE and Pause. Test the spatial diagram in that
strip. Recover space from repeated session text and infrequent commands
first. Keep one orientation indicator, enlarge its usable targets and
retain a keyboard route to each view. Test a compact arrangement before
accepting any reduction in the playfield. These placements are hypotheses.

### VIEW owns the opacity control

Locked-cell opacity is a visibility control. Keep the current value and
direct adjustment visible even with VIEW collapsed. The player should
never have to open Settings to see behind a stack. Keep 7/8 and support
pointer adjustment. Reuse the same settled_cells.opacity preference,
runtime update and board renderer as Game. The label, key hints, Settings
value, saved preference and Designer preview must agree. Avoid a second
independent footer control or a second saved value.

Compare a continuous slider against discrete choices with identical
range, starting value and placement. Potential steps of 0, 25, 50, 75
and 100 percent are illustrative. Check whether fully invisible cells
cause placement errors. Changing the widget must preserve existing saved
values until a player edits them. Leave Board and Piece visibility under
Settings → Visibility. Keep background tuning in Designer.

## Interaction invariants

- Fit Board (9) retains orientation. Reset View (0) restores the canonical
  view. Neither deletes a preferred view. Keep explicit recall per dimension.
- P pauses and resumes. Holding backtick in live 3D/4D permits inspection
  while play continues. Release restores the prior camera. Keep the Mac key
  explanation in Help. Evaluate binding comfort separately.
- Indicator clicks use Side, Top and Front. Drag still orbits. In 4D keep
  local slice orientation distinct from the slicing basis. Update MOVE
  after every turn. Hide unavailable actions in 2D and Explore.
- Follow the camera contract (`docs/architecture/camera_gui_preset_semantics.md`).
  Preserve gameplay, queue, scoring, pause state, replay and native hashes.
  Document every control in the applicable Help card when it ships.

## Comparison and review record

Use the P3 sequence (`docs/design/screenshots/graphical_language_p3/README.md`)
with Luminous, seed 1337, six drops, Hold and three ticks. Match game hashes.
In the local 1440 × 900 comparison A allocated 994 × 626 logical units in
3D/4D versus B's 922 × 599 (12.7% more viewport area). This measures the
viewport, not subjective readability. No C capture exists yet.

1. Compare Ready and dense Play states in 2D, 3D and 4D at 1440 × 900,
   1280 × 720, 1024 × 640 and 800 × 500. Record viewport rectangles,
   clipped labels, scroll requirements and any obscured board content.
2. Ask players to identify the next move after a turn, reveal a buried
   cell, recover the view and pause. Compare time, wrong moves, missed
   targets and accidental drags with A/B. Repeat with both opacity widgets.
3. Exercise keyboard, mouse and MacBook trackpad, both reference frames,
   reduced motion and focus loss. Verify that controls remain reachable,
   no board input leaks through a panel and no settings change on cancel.
4. Record Claude's findings, trade-offs and unresolved questions. The
   owner decides whether to prototype, which opacity control to keep,
   and whether C should ever be promoted. Preserve A/B until that decision.
