# Combined AV1–AV8 playable preview

## Scope and acceptance

Owner-requested local integration preview in `/private/tmp/tet4d-combined-preview`,
branch `codex/av1-av8-combined-preview`. Base: AV7/AV8 `79e3326f`, which includes
merged design AV1–AV6 at `00027001`. Copied committed Claude inputs:

- HUD text reuse: `be0a9eec` (branch tip `330eed12` has handoff-only changes).
- Locked-cell opacity and footer fixes: `e0974b06`, `e88454c5`, `6167f467`.
- Latest design-based text scaling: `16070094`, `850fa8fa`.

This preview composes the existing audiovisual, AV7/AV8 boundary/lifecycle,
menu scaling and opacity contracts. It establishes no new gameplay, physics,
projection or font design. Native sources remain the AV7/AV8 implementation;
Godot combines the existing app/HUD controls. The typography conflict retains
Claude's sizes and AV7's additional settings/Designer control multiplicities.
The opacity help adds three rows/groups in each Controls capture, matching
Claude's `41accd00` preview baseline. The footer-only Cells button stays out of
Designer captures; no blanket rebaseline is authorized.

Acceptance: build the pinned native extension here, run the full repository
gate and canonical Godot integration suite on the combined sources, then check
windowed game bootstrap startup. Human visual/listening approval stays with the
owner. No changes to Claude worktrees/branches, shared main checkout, master or
learning, and no merge is authorized. The owner subsequently requested one squashed
draft PR into `design`, superseding the narrower AV7/AV8 draft #260. The
pre-squash local history is retained in
`/private/tmp/tet4d-combined-preview-before-squash-4e74b46c.bundle`.
AV1–AV6 already belong to the target base; this PR adds AV7/AV8 and the
completed Claude integration changes to that base.

## Playable acceptance order

1. Both A/B layouts: menus, text scaling, Settings and HUD transparency.
2. Normal 3D then 4D movement, rotation, camera, pause and responsiveness.
3. Debug slabs: bubble-wrap layer sound, completion geometry and sequential popping.
4. Survivor falling, then complete-board cleanup sound/score/visual once.
5. New game for each Game Over Motion mode: Mixed, Confined, Escape.
6. With Guide open, hard-drop a 2D game to game over: release must start and move;
   unattended gravity must stay frozen. Check pause/focus guards, then restart.
7. Relaunch persistence, repeated game over/restart and Reduced Motion.
8. Normal board performance, then large boards as a separate stress check.

## Evidence boundary

The AV7/AV8 corpus is historical evidence for `79e3326f`, not measurement of
this combined preview. Maximum-density 4D remains known slow (roughly
752–777 ms p95 there); AV9 throughput and final visual/device acceptance stay
open. Owner appearance approval of Claude's text and transparency is not
implied by automated checks. Verification results for this preview are recorded
in the handoff and coordination board after completion.

## Follow-up fixes

Claude's committed slider fix `a981c79d` is integrated into the preview. Profiles
that leave theme, UI scale and high contrast unchanged skip the whole-shell
restyle; changes to those inputs and outside changes still invalidate the cache.
Both the opacity and slider-restyle regressions remain registered. No gameplay,
native simulator, fonts, layout policy or numeric tuning changes are introduced.

Claude's committed Guide fix `b5f9b6bf` is integrated into the preview. The
first-run Guide freezes unattended gravity while the player's own moves retain
clear sounds, popping, falling and terminal release. The released cells keep
moving with Guide open. Pause, focus loss and UI-owned interactions still
suspend feedback/motion. The previous close-Guide workaround is removed.
The native game/physics implementation and gravity freeze are unchanged.

Verification for the follow-up covers the slider regression, profile/style
composition and real-window menu/opacity/endgame behavior, guided 2D game-over, gravity
freeze and pause/focus suspension. Native source and
binary are unchanged from the previously verified combined preview; no new
native implementation or capacity claim is made. Full repository checks are
rerun; prior canonical results remain evidence for the earlier preview only.

## Launch

```sh
HOME=/private/tmp/tet4d-combined-preview-home \
/Applications/Godot.app/Contents/MacOS/Godot \
  --path /private/tmp/tet4d-combined-preview/godot/Tet4D.Godot \
  --scene res://scenes/game_bootstrap.tscn
```
