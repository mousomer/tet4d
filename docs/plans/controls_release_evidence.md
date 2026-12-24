# Unified controls: release evidence (K7)

Role: `reference`
Status: `active`
Source of truth: `docs/rds/RDS_KEYBINDINGS.md`
Supersedes: `none`

Covers K0–K6a and the 4D turning fix. Unlimited pitch in Play 3D/4D (K6b)
stays off: it needs `--play-tilt-trial`, and its timed runs are still to do.
This records evidence only. It does not publish a release.

## Version tested

- Base: `ef15aac848e094183ed33d4110eeae39474e6029` (`master`).
- On top of it: `7650ab7ca9b80e6549f32b5818acb0be46d4b12c`, which removes two copied key lists.
- Machine: MacBook with Apple M1 Pro, Godot 4.7.2 stable, 2026-12-24.

## Results

| Check | Command | Result |
|---|---|---|
| Native core | `./scripts/test_godot_tet4d_core.sh` | Pass |
| Key contract | `./scripts/check_keybinding_contract.sh` | Pass |
| Godot suite | `./scripts/verify_godot_4_7.sh`, four shards | Pass, no script errors |
| Repository | `CODEX_MODE=1 ./scripts/verify.sh` | Pass |
| Guides | All 14 steps, injected keys and mouse | Pass at three window sizes |
| Rendered boards and Help | Six boards, at the same three sizes | Captured; no script errors |
| macOS package | `./packaging/godot/build_macos.sh` | Pass: universal build, two clean starts |
| Packaged game | Launched in a window on all six boards | Boards draw, no errors |

The guide windows were 960×540, 1280×720 and 1440×900 points on a Retina
display. A 1920×1080-point window does not fit this display, so it is untested.
Captures were inspected at 1280×720 (four boards) and 1440×900 (three guide
steps and Play 4D); Help was inspected only in a 720×450-point window.

## macOS package

- Built from `1936dc942d10f527cb82445fcb81113e6ef09ce1`, including the native
  changes of #301, with the checksum-verified Godot 4.7.2 export templates.
- `Tet4D-0.10.0-macos-universal.zip`, SHA-256
  `8c5df7e9a61f030a38b51be28cd3ed93334dd2daee14de965a144f3db9fe9bcd`.
- Signed ad hoc and not notarized, so another Mac will warn when opening it.
- Run on Apple silicon only. The Intel half is present but was not run, and no
  keys were pressed in the packaged game.

## Removed key copies

| Copy | Now read from | Proof |
|---|---|---|
| `PhysicalKeyFallback.SHELL_KEYCODES` | `SHELL_ACTION_SPECS` and `ACTION_SPECS` | The same 57 keys before and after |
| Zoom keys in `_event_is_typed_zoom` | `ACTION_SPECS` | The same keys for both actions |

The replay viewer, main menu and slice inspector keep their own keys. They are
separate contexts that the controls plan leaves for later work.

## Not verified

- **Windows and Linux.** Not run, including AltGr with Ctrl soft drop.
- **Real keyboards.** Keys here were injected. Not tried on hardware: Ctrl+arrows
  with Spaces, Option+I dead keys, Fn+F1, F11 and non-US layouts.
- **Play tilt.** No timed run has been recorded.

## Known limit

In a window near 720×450 points the 2D and 3D guides step aside to keep the
board visible, while the guide still holds the game. Enlarging the window brings
the guide back.

## Rollback

Revert the merge commits newest first: #304 (`ef15aac8`), then #303
(`108a37fe`). Both were tested against `master` without conflicts in that
order. #300 (K6a), #298 (K5), #296 and #295 (K4), and #293 (K3) come next in
turn; their full sequence was not tested, and reverting one out of order
conflicts. View Reset (`0`) works in every version, and
an unreadable movement choice falls back to View.
