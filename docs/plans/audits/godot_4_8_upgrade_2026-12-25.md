# Godot 4.8 Baseline Upgrade Audit

Date: 2026-12-25
Branch: `claude/godot-4-8-baseline`
Scope: engine and toolchain baseline only: pins, bindings, CI, packaging
scripts, operator documentation and one project setting

## Decision

Tet4D targets Godot `4.8-stable` (`4.8.stable.official.6b1d9928d`, engine commit
`6b1d9928daae3867beddb1110a99468b4b09cf34`, published 2026-12-10). The owner made
4.8 the baseline on 2026-12-25. The policy-pack `selection_rule` moves from the
newest 4.7 patch to the newest 4.8 patch.

`godot-cpp` advances from `5ffd70e34d0ab87009a9f0ffa3361bc8f4b09731` to
`7d69bf214ce5f4bd2a75ce9047f606bdd536e679`, upstream's sync with 4.8-stable. The
extension's `compatibility_minimum` and `api_version` move to `4.8`.

No gameplay, replay, state-hash, scoring or persistence code changes.

## What changed besides version numbers

- **macOS editor.** 4.8 has no universal editor download. The manifest pins
  `macos_arm64` and `macos_x86_64`, and the macOS jobs pick one by the runner's
  machine type. The macOS export template also holds separate binaries, which the
  exporter joins. `build_macos.sh` now fails unless the exported app itself, not
  only the native library, covers both architectures.
- **Bindings layout.** godot-cpp now keeps one API file per version. The verifier
  compares the engine's API with `extension_api-4-8.json`.
- **Version-neutral names.** `scripts/verify_godot_4_7.sh` is now
  `scripts/verify_godot.sh`, and the CI job `godot-4-7` is now `godot`. Dated
  records keep the old names.
- **Fullscreen.** 4.8 adds its own `Alt+Enter` toggle. The game already has one
  that saves the player's choice, so
  `display/window/size/enable_toggle_fullscreen_shortcut` is off.

## Upgrade guide review

Source: "Upgrading from Godot 4.7 to Godot 4.8" in the official documentation.
Searches of the project, native code and packaging found no use of the removed
or incompatible calls. The new Android build folder layout applies only to
Gradle builds, which this project does not use. The other changed defaults apply
only to newly created projects.

## Release input checksums

The editor SHA-256 values are the asset digests GitHub publishes for the official
4.8-stable release. The Windows editor and export-template SHA-512 values come
from the release's `SHA512-SUMS.txt`. CI verifies each archive it downloads.

## Local evidence

macOS on Apple M1 Pro, 2026-12-25:

- `build_godot_tet4d_core.sh`: clean, no compiler warnings;
  `test_godot_tet4d_core.sh`: passed.
- `verify_godot.sh` with the official 4.8 editor: all four shards passed, 141 test
  scripts in total, with an exact extension-API match and 59 topology parity cases.
- `CODEX_MODE=1 ./scripts/verify.sh`: passed.
- `build_macos.sh` with the checksum-verified 4.8 templates: passed, including
  both isolated clean starts. The app and native library are `arm64` and
  `x86_64`, minimum macOS 13.0, ad-hoc signed. The packaged game also ran in a
  real window without errors.

## Not verified

- The Intel half of the macOS package was inspected, not run.
- No Windows, Android or iPadOS export was built with the 4.8 templates.
- The Android and iPadOS file-layout notes in the packaging documents were
  observed on 4.7.2 and still say so.
- The hosted macOS package lane is paused, and the release workflow runs only
  when dispatched, so neither exercises the new macOS editor pins on this change.
