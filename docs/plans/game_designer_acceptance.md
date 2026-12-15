# Game and Designer acceptance

Role: ledger
Status: active
Source of truth: docs/BACKLOG.md
Supersedes: none

## Record evidence

All boxes below await acceptance as of 15 December 2026. Record the revision,
device, input, window size, dimension, layout, seed, observed result and any
reproduction steps. Distinguish automated passes, player feedback and owner
decisions. Leave untested combinations open. Use the same starting state for
layout comparisons and follow the [Concept C protocol](gameplay_focused_cockpit_c.md).

| Axis | Coverage |
| --- | --- |
| Game | 2D, 3D, 4D in A and B. Add C only after prototype approval |
| Window | 1440 × 900, 1280 × 720, 1024 × 640, 800 × 500 |
| Input | Keyboard, mouse, MacBook trackpad, relative and absolute frames where applicable |
| State | Ready, playing, paused, dense board, game over, focus loss and reduced motion |

## Settings, opacity and camera

- [ ] Find Reset View near the top of Settings. Verify saved control frames
  survive restart, each reset affects only its scope, and Cancel restores the
  previous settings. Check Piece and Board visibility submenus and game-over
  motion. Keep background controls outside this scope.
- [ ] Compare the current ladder with Claude's candidate. Solid 100%, Standard
  75%, See-through 50% and Ghostly 35% stay available. Faint adds 20% and
  lowers the allowed minimum. Verify the approved registry and preset data
  independently against the RDS. Drive consumer checks from the registry.
- [ ] Cycle through each preset and wrap. Step with 7 and 8 past both limits.
  Compare Settings, stored value, profile, label and rendered fill. Check
  occupied outlines, ability to see buried cells and unchanged game hashes.
  Obtain the owner's decision on the floor separately from widget selection.
- [ ] Use 9 to fit dense boards after resizing. In 3D and 4D hold the physical
  backtick key to inspect without pausing. Verify release, focus loss and
  recovery. Check key identification on available MacBook layouts. Confirm
  Help distinguishes pause and inspection and documents shipped actions in
  each applicable Play and Explore card, including pointer and menu actions.
- [ ] Check one preferred view per supported dimension. Save, relaunch,
  explicitly recall, overwrite and clear. Check isolation and reset behavior.
  Check Side, Top and Front indicator targets, hover, drag handoff, overlap
  at compact sizes, axis interpretation and orientation after 4D re-slicing.

## Designer P0 and P1

- [ ] Confirm Game starts without Designer resources and Designer adds panels
  to the existing cockpit. Check Arrange and Play Preview, board access,
  focus, panel ergonomics and input isolation at compact sizes.
- [ ] Across dimensions test detached gameplay, appearance, camera and layout
  previews. Check Apply, Cancel, Reset, undo and redo. Loading or accepting
  a draft must leave the running game untouched until explicit launch.
- [ ] Round-trip combined presets. Reject invalid data, unsupported versions
  and wrong dimensions atomically. Retain appearance-only profile exchange.
  Confirm the new game uses validated setup and cannot be undone by edit history.
- [ ] Record missing configuration capabilities after playtesting and agree
  the next increment. Customizing the existing game remains the first priority.

## Audio, visuals and gameplay

- [ ] Repeat cancellation, playback and shutdown on an audio-enabled target
  and after engine changes. Compare repeated sessions with the headless WAV
  study. Its sample showed no sustained accumulation. Preserve Master and
  Effects volume independently. Defer Music volume until music exists.
- [ ] Obtain AV9 owner sound and appearance feedback and repeat on another
  device. Complete baseline sheet S1–S6 and applicable runtime and human checks.
- [ ] Verify ordinary 2D, 3D and 4D level progression, gravity acceleration
  and HUD cadence with Game Setup settings. Keep Learning separate.

## Decisions after evidence

Record the reviewer, evidence and decision for each open question in the
backlog. Keep A as default and B selectable pending Claude's C findings,
prototype approval, widget comparison in VIEW and a separate promotion or
retirement decision. Opposite-axis toggles, an orientation cube and alternate
inspection bindings remain ideas. Revisit only if the existing controls prove
difficult in play. No new layout, default or control is authorized here.
