# Changelog

## 0.10.0 — 2026-12-12

- Add audiovisual feedback AV0–AV9 (#252–#262): config-driven sound cues with
  Audio settings, sequential completion pops, falling-cell cleanup, the
  endgame glass shatter with a Game Over Motion preference, and batched
  endgame rendering for dense boards.
- Make level progression configurable (#247, #251): clears per level per mode
  under Game Setup → Advanced Game, uncapped earned levels, and a native
  gravity curve whose base, floor and exponent live in tuning config.
- Apply the Stage 56H playtest fixes (#238–#248): guide final steps, Settings
  focus, Explorer view turns on Option+1–6, a GAME OVER banner over the board,
  per-dimension How to Play, one meaning per key across 2D/3D/4D/Explorer, a
  new order on random Restart, and Restart keeping the live board.
- Cycle Tab through Play 2D/3D/4D in the cockpit and Explore 2D/3D/4D in the
  Explorer (#263).
- Remove Replay Demos from the game product; it stays a Designer diagnostic
  under Advanced / Diagnostics. Recorded traces and parity checks are
  unchanged.
- Integrate the graphical-language redesign P0–P3 (#201–#203, #224), compact
  five-slice 4D tiling (#226, #229), the small-window board floor (#227) and
  the multi-display safe-area fix (#179).
- Extend the Explorer: topology contracts and rotation semantics (#172–#176),
  native piece transport (#177), the 2D topology Explorer (#181), cellwise
  recovery (#184) and 2D helper wiring (#187).
- Add the Stage 56H human playtest sheet and launcher (#237).
- Align all product export versions to 0.10.0 and Android version code 1000.
- Human acceptance still open: owner sound/appearance acceptance for AV9 and
  Stage 56H sign-off. Automated verification does not stand in for either.

## 0.9.2 — 2026-11-03

- Repair Windows release jobs to bind the approved Python interpreter in Bash and pass it explicitly to the native build.

- Add the bounded practice Explorer with stable panels, piece replacement, and unified clickable VIEW helpers for all six 4D view planes.
- Preserve helper fit and panel state across camera, basis, and piece actions.
- Add fullscreen shortcuts and improve menu sizing.
- Compact Settings and Designer typography, spacing, dropdowns, and lists.
- Verify Explorer Shift+number bindings with their declared modifier and keep them distinct from plain view keys.
- Align all product export versions to 0.9.2 and Android version code 902; release through the complete registered CI/CD package matrix and checksum-validated publication workflow.

## 2026-08-31

### Fixed

1. Design Laboratory catalogue actions now distinguish `Apply Live`,
   `Set as A`, and `Set as B`. Frozen A/B assignment is independent of the
   shown arm, so assigning A while B is visible preserves B and keeps B shown.
   Toggle, reset, blind labels, candidate edit/save, evaluation, capture, and
   session restoration preserve exact assignment and true provenance.
2. Comparison creation now accepts the catalogue's canonical fixed-seed live
   scenarios as well as replay fixtures, so the default scenario can start a
   comparison instead of being rejected by a replay-only guard.
3. The animated-style deterministic-isolation test now pauses Live 4D before
   awaiting presentation frames. Slow CI can no longer mistake an ordinary
   gravity tick for animation-driven gameplay mutation.

### Integration

1. PR #75 was opened against the published pre-fix integration head to
   obtain a diagnostic full matrix. Every selected lane passed except the
   Godot lane's timing race above; the dependent integration and aggregate
   gates failed as designed. The rewritten final head then passed every fresh
   required lane and was squash-merged as `eb112dc2`.
2. The unmerged integration history was rewritten to retain the Windows
   candidate documentation, metadata, and validator tests without the 39 MB
   ZIP. Generated candidates now remain outside Git in Actions, release, or
   canonical candidate asset storage.
3. Content-aware review deleted 22 obsolete remote branches and retained
   `codex/explosion-architecture-inventory` because it still has unique
   implementation work and code conflicts against integrated master.

### Packaging

1. Python/PyInstaller is restored as an active, separately named product
   family. The unchanged macOS builder produced a 0.7.5 arm64 DMG from
   integrated master, and the mounted app passed an isolated runtime smoke from
   outside the checkout. Its embedded PyInstaller executable is ad-hoc signed,
   while the outer bundle is unsigned and not notarized. Windows and Linux
   real-runner proof remains required before the release workflow may be
   unified.
2. The first three-runner proof built all Python packages and accepted macOS
   and Linux end to end. The installed Windows GUI-subsystem executable emitted
   a successful runtime smoke, but the PowerShell harness read an unset
   `$LASTEXITCODE`; it now waits for the process and checks its actual exit code
   before continuing to uninstall verification.
3. The corrected proof then passed macOS arm64, Linux amd64, and Windows x64 at
   exact integrated master `d542d682`, including project version checks,
   outside-checkout launch, and mount/removal or install/uninstall. Unified
   Python-plus-Designer release orchestration is now permitted.
4. Release orchestration now builds the three Python installers and four Godot
   Designer artifacts from one exact SHA, rejects a tag that disagrees with
   `pyproject.toml`, and produces a seven-artifact checksum/source-SHA manifest
   before tag publication. Explicit product-family filenames and truthful
   unsigned simulator-only iPadOS status are part of the enforced contract.
   The historical `0.8.0` publication label remains documented as a release
   label/project-version mismatch; it is not silently promoted to project
   version truth.
5. The first integrated unified dispatch retained three green Python packages
   but exposed two clean-run blockers before manifest assembly: cache-free
   Android/iPadOS semantic tests could not self-construct
   `PresentationProfile`, and PowerShell split Windows 7-Zip's output switch.
   This run is diagnostic; final unified evidence requires both narrow fixes
   and a fresh all-platform dispatch.
6. The next integrated dispatch confirmed both fixes reached their intended
   boundaries, including cache-free tablet semantics, but exposed a separate
   tablet command-shape defect: YAML folding combined with explicit shell
   continuation made the Android and iPadOS script paths leading-space command
   names. Both workflow steps now require unambiguous block-form invocation and
   a packaging regression contract before the final all-platform proof.
7. That dispatch also compiled and exported the Windows Designer before its
   strict package validator found the runner checkout marker. The disposable
   Windows project had copied ignored `.godot` state produced by the preceding
   direct test; the Android and iPadOS builders share that exposure. Disposable
   platform copies now require cache exclusion before import/export rather than
   weakening host-path validation.
8. PR #80 corrected the tablet invocation and disposable-project isolation
   boundaries and passed the full exact-head matrix. Its integrated follow-up
   reached Android native compilation, where pinned `godot-cpp` required NDK
   `28.1.13356709` instead of the runner's newest preinstalled NDK. Android
   release orchestration now requires that exact native-binding toolchain pin.
9. The same integrated follow-up compiled the iPadOS arm64 device archive but
   exposed that the builder never assembled the XCFramework named by the
   GDExtension descriptor. iPadOS release packaging now requires separate
   device and universal-simulator archives combined explicitly with
   `xcodebuild -create-xcframework`; a lone device archive is not accepted.
10. Windows in that dispatch compiled and exported successfully before strict
    validation found a runner path in `.godot` cache regenerated during import.
    All four Designer presets now exclude `.godot/*` as well as `tests/*`;
    copied-cache removal and strict host-path rejection remain enforced.
11. PR #81 integrated those three release corrections with a green exact-head
    matrix. Its integrated follow-up resolved the binding-owned NDK pin but
    found Android command-line tools absent from PATH. Android release setup now
    resolves the exact `sdkmanager` under `$ANDROID_HOME` and invokes it without
    an unbounded `yes` pipeline before asserting the pinned Clang toolchain.
12. The same integrated dispatch isolated the remaining Windows host-path leak
    to hosted MSVC native output: the equivalent MinGW package validates, while
    MSVC release debug information records an absolute PDB path in the DLL.
    Windows native links now require `/PDBALTPATH:%_PDB%`, preserving compiler
    source maps while embedding only the PDB basename; strict validation also
    reports the specific archive member that contains any forbidden marker.
    A later bounded-context proof identified the residual marker as godot-cpp's
    runtime `__FILE__` value, so MSVC builds now trim the repository root from
    those diagnostics with a backslash-normalized directory prefix while
    retaining their repository-relative source suffix. The trim option is also
    forwarded through the child `CL` environment so godot-cpp compilation
    cannot lose it when SCons clones its construction environment.
13. Unified dispatch 33426937123 proved Android now resolves and installs its
    exact binding-owned NDK, then exposed the next native-build boundary: the
    inline POSIX `ar` command for pinned `godot-cpp` exceeded the hosted process
    argument limit. Android now shares Linux's existing SCons response-file
    archive command without changing archive contents, ABI, or semantics.
14. The first Android response-file proof removed the operating-system argument
    limit but exposed SCons's fallback logging behavior: without a second
    `TEMPFILE` argument it prints the full expanded command. The archive wrapper
    now supplies `ARCOMSTR`, retaining compact library-link logs while executing
    the unchanged response-file command.
15. Android native packaging now creates the disposable add-on `bin` directory
    before staging the successfully linked arm64 GDExtension. Clean checkouts do
    not carry ignored generated directories, so package assembly no longer
    depends on prior host builds creating them incidentally.
16. Android APK validation now follows Godot 4.7.2's actual sparse-project
    layout: individually stored `assets/` resources plus
    `assets/assets.sparsepck` metadata. The prior conventional-`.pck` assumption
    rejected an APK that Godot had already exported, aligned, signed, and
    verified; required laboratory assets and machine-path hygiene remain strict.
17. iPadOS release staging now creates the disposable add-on `bin` directory
    before copying the generated XCFramework. This preserves the framework's
    directory name for descriptor resolution; release validation now asserts
    Godot's canonical nested Xcode-project framework location.
18. Windows release packaging now explicitly disables pinned godot-cpp's
    default MSVC debug records. `template_release` previously still added
    `/Zi` and `/DEBUG:FULL`; the production portable DLL ships no PDB, while
    existing compiler/linker path maps and strict host-path rejection remain.

## 2026-08-30

### Added

1. The Design Laboratory now targets three distribution platforms from one
   implementation: Windows, Android tablet, and iPadOS, both tablets intended
   for landscape use with a physical keyboard. The catalogue, scenarios, A/B
   model, evaluation schema, nomination bundle, and repository-side validator
   are unchanged and platform independent; platform reaches an exported bundle
   only as provenance, which a new cross-platform test asserts.
2. A platform adapter boundary resolves platform identity, export transport,
   handheld safe-area insets, and system Back behaviour from one authority.
   Android offers a nominated bundle to the system document picker and iPadOS
   exposes it in the Files app, so an installed application never needs the
   development repository to surrender a design.
3. Android and iPadOS export presets, build scripts, configuration and artifact
   validators, and CI jobs. Android runs on `ubuntu-latest` and iPadOS on
   `macos-latest`, which carry the Android and Xcode toolchains a development
   host may lack.

### Fixed

1. Android release packaging previously supplied only debug-keystore editor
   settings while invoking `--export-release`. The disposable build now injects
   its ephemeral test key into the release fields of a structured staged preset;
   the tracked preset remains credential-free.
2. iPadOS silently inherited Godot's App Store release-method default. The
   source preset now sets integer enum `1`, generated Xcode export options are
   validated as Development, and the team-ID override remains external.
3. The local iPad configuration-only PCK checksum was presented without naming
   its reduced descriptor. Configuration and release exports are now distinct
   validated artifact classes; only release mode may claim the complete iOS
   descriptor and native framework.
4. The canonical live action contract was registered by logical keycode only,
   so an external keyboard reporting a logical keycode different from the
   physical key position the binding was designed around resolved nothing. A
   narrow positional fallback now runs only for characters the contract does not
   claim, so it cannot make one key press dispatch two actions and is inert on a
   US-layout desktop keyboard.
5. Android's system Back gesture would have quit the process by engine default,
   discarding an in-flight comparison session. It now follows the same
   deterministic ladder as Escape and is inert at the main menu.
6. `display/window/handheld/orientation` is an integer enum; a string value is
   silently ignored and falls back to a single pinned landscape orientation. It
   is now set numerically to Sensor Landscape and asserted by both tablet
   validators.

### Known limits

1. The Android APK does not build on the implementation host: Godot 4.7.2
   requires a Java SDK and an Android SDK with `platform-tools` and
   `build-tools` unconditionally, plus the NDK for the arm64 GDExtension.
2. The iPadOS application does not compile on the implementation host, which
   has Command Line Tools but no Xcode and therefore no iPhoneOS SDK. The Xcode
   configuration project itself exports and validates; that reduced artifact
   is not release-payload evidence.
3. No emulator, simulator, device, or physical-keyboard acceptance has been
   performed on any platform.

## 2026-08-29

### Added

1. The main-menu Design Laboratory now provides ten deterministic live,
   replay, and sphere-like 4D scenarios; a merged shipped/user preset catalog;
   frozen blind A/B comparison; immutable evaluation provenance; paired PNG
   capture; and non-mutating proposal export.
2. Shipped styles remain read-only while `Duplicate / Edit` creates a mutable
   candidate and opens it in the established live Presentation Designer.
3. The separately named `Tet4D Designer` Windows x86-64 portable ZIP now has
   an exact Godot export preset, MinGW-aware native build, structural validator,
   focused Windows CI tests, and bounded packaged startup. Direct clean-machine
   Windows acceptance remains pending and is not implied by local cross-builds.

## 2026-08-25

### Release

1. Independent final blocker re-acceptance passed for the Tet4D 0.7.5 macOS
   13+ Universal 2 candidate, closing Stage 54G and setting
   `PROFESSIONAL_CORE_GAME_READY` to `YES`. The accepted ZIP remains ad-hoc
   signed and non-notarized; Developer ID signing and notarization are separate
   public-distribution prerequisites.

## 2026-08-24

### Changed

1. Stage 54G defines the current professional-core release path as a Godot
   4.7.1 macOS 13+ Universal app/ZIP with consistent `Tet4D` 0.7.5 metadata,
   an explicit release GDExtension deployment target, artifact inspection, and
   current release-workflow coverage.
2. The prior Python/PyInstaller `.dmg`, `.deb`, and `.msi` builders are retained
   as a legacy Python-product path and are no longer presented or published as
   the current Godot professional-core release.

### Fixed

1. Returning from Main Menu through Advanced / Diagnostics and Replay Demos to
   Viewer now restores the canonical 2D, 3D, or 4D live presentation through
   the app lifecycle owner while preserving the authoritative native session,
   pause state, Hold, NEXT, Ghost, and gameplay hash.

## 2026-04-15

### Release
1. Published `tet4d 0.7.5` as the packaged-runtime smoke and frozen-path regression follow-up to `0.7.4`.

### Fixed
1. PyInstaller bundles now pin the lazy `tet4d.ai.playbot.*` package exports as hidden imports, so frozen Windows launcher/setup flows no longer crash on `ModuleNotFoundError: tet4d.ai.playbot.dry_run`.
2. Frozen keybinding startup now accepts the split root contract where bundled defaults stay under `_internal/keybindings` while writable profile directories live under the per-user data root, preventing startup failures like `path must be within keybindings directory`.
3. Packaging scripts now smoke-run the freshly built packaged runtime through `--runtime-smoke-check`, and focused regression coverage now ties frozen writable-path contracts to the keybinding/runtime startup seam.

## 2026-04-15

### Release
1. Published `tet4d 0.7.4` as the frozen-packaging follow-up to `0.7.3`.

### Fixed
1. PyInstaller bundles now pin the lazy `tet4d.ai.playbot.*` package exports as hidden imports, so frozen Windows launcher/setup flows no longer crash on `ModuleNotFoundError: tet4d.ai.playbot.dry_run`.
2. Frozen keybinding startup now accepts the split root contract where bundled defaults stay under `_internal/keybindings` while writable profile directories live under the per-user data root, preventing startup failures like `path must be within keybindings directory`.
3. Packaging scripts now smoke-run the freshly built packaged runtime through `--runtime-smoke-check`, and focused regression coverage now ties frozen writable-path contracts to the keybinding/runtime startup seam.

## 2026-04-15

### Release
1. Published `tet4d 0.7.3` after redirecting frozen writable state to the user data root and closing the remaining score-analysis path regression.

### Fixed
1. Frozen installs now route writable runtime state through a platform user-data root while keeping bundled config, assets, and defaults on the bundle root.
2. Score-analysis logging no longer forces writable outputs back under `PROJECT_ROOT`, and regression tests now reject that path-resolution anti-pattern.

## 2026-04-14

### Release
1. Published `tet4d 0.7.2` after fixing the remaining Windows MSI packaging path and retiring the Node 20 artifact-action warning in release packaging.

### Fixed
1. Release packaging now uses current GitHub artifact actions, removing the Node 20 deprecation warning from the installer workflow.
2. The Windows MSI authoring now generates explicit payload components and feature wiring for the frozen PyInstaller bundle, allowing the Windows installer job to complete and upload the `.msi` artifact.

## 2026-04-14

### Release
1. Published `tet4d 0.7.1` as the Windows installer follow-up to `0.7`.

### Fixed
1. Frozen launcher dispatch now imports packaged `cli.*` modules directly in desktop bundles, so installed Windows builds no longer depend on source-tree `runpy.run_path(...)` execution.
2. The Windows MSI now uses WiX install-directory UI, so users can choose a non-default install location during setup.
3. The Windows MSI now creates Start Menu and Desktop shortcuts that target the installed `tet4d.exe` with the correct working directory.

## 2026-04-12

### Release
1. Published `tet4d 0.7` with the flattened launcher/settings IA, full-ND
   endgame relic motion, and hardened single-file Windows MSI packaging.

### Changed
1. `Play` now keeps direct `Play` / `Setup` actions on the same `2D` / `3D` /
   `4D` rows, while `Settings` now routes through the flatter `Game`,
   `Display`, `Audio`, `Keyboard Bindings`, and `Legacy Topology Editor Menu`
   IA without the older wrapper pages.
2. `Game` settings now keep gameplay, geometry, movement, endgame, and pace
   controls on one scrolling shared-shell screen, and keybindings now uses the
   same menu typography family as the rest of the shared menu shell.

### Fixed
1. Windows packaging now hard-fails if WiX emits any external `*.cab`, builds
   the MSI through a fresh temporary output directory under
   `build/packaging/windows/out`, and only moves the validated MSI into
   `artifacts/installers` after stale-output cleanup and post-build checks.
2. Release packaging uploads are now installer-type-specific, so the Windows
   job can publish only `*.msi` artifacts and cannot leak stray CAB sidecars.
3. Endgame relic motion now advances in full ND state before projection, so
   ongoing `wrap_all`, `invert_all`, and `sphere` behavior plus optional
   collisions all operate on the same ND relic positions and velocities.

## 2026-03-30

### Fixed
1. Windows packaging now embeds the WiX cabinet payload into the generated
   `.msi`, so installer runs no longer fail with a missing external
   `cab1.cab`.

## 2026-03-21

### Release
1. Published `tet4d 0.6.1` as the patch follow-up to `animations_and_sandbox`.

### Changed
1. The integrated local topology-explorer and gameplay follow-up branch state is now the canonical `master` / `true-animations` release state.

### Fixed
1. Folded the post-`0.6` local branch integration changes into the released branch line instead of leaving them only in a dirty local checkout.
2. Re-synchronized maintenance docs and the remaining stale topology-lab menu expectation against the integrated branch state before release.

## 2026-03-21

### Release
1. Published `tet4d 0.6` from the `animations_and_sandbox` release line.

### Added
1. Shared rotation-animation mode is now a first-class gameplay setting across `2D`, `3D`, and `4D`.
2. The topology playground now has one current-authority manifest for the accepted `Editor` / `Sandbox` / `Play` architecture and the current Play drop-policy contract.

### Changed
1. Explorer/topology-playground entry now opens in `Sandbox` by default, while switching back to `Editor` preserves the remembered sandbox/topology situation.
2. Explorer shell controls are now workspace-scoped: explicit Editor trace visibility, explicit sandbox neighbor search, and an external minimal movement/rotation helper.
3. `3D` / `4D` sandbox rendering now follows the same visible-piece contract as `2D`, with full piece boxes and toggle-gated neighbor dots.
4. GitHub Actions now use the Node 24-compatible `actions/checkout@v5` and `actions/setup-python@v6` lines.

### Fixed
1. Editor probe movement, trace, and projection targeting now stay aligned across seam traversal.
2. `3D` / `4D` sandbox piece visibility no longer depends on neighbor overlays or hidden-slice exact matches.
3. ND sandbox neighbor markers now render all visible legal neighbor dots without truncating early projected cells.
4. Clean-clone CI and the topology-explorer shell/tests are now aligned, so the accepted sandbox-first/current-neighbor contract is reproducible outside the dirty local worktree.

## 2026-03-07

### Release
1. Published `tet4d 0.4` desktop installers for:
   - Windows x64: `.msi`
   - macOS x64: `.dmg`
   - macOS arm64: `.dmg`
   - Linux amd64: `.deb`

### Added
1. Config-documented tutorial board profiles with exact tutorial-only dimensions for `2D`, `3D`, and `4D`.
2. Mouse orbit and mouse zoom tutorial stages in both `3D` and `4D`, including gated completion rules and explicit on-screen prompts.
3. Generated configuration reference governance:
   - full config inventory in `docs/CONFIGURATION_REFERENCE.md`
   - user-facing settings view in `docs/USER_SETTINGS_REFERENCE.md`
   - drift checks wired into `scripts/verify.sh`
4. Canonical rotation-kick system with configurable permissiveness and score-factor integration.
5. Larger dedicated 4D piece-set variants (`True 4D (7-cell)` and `True 4D (8-cell)`).

### Changed
1. Piece rotation semantics now use center-of-piece rotation from one canonical engine transform owner.
2. Tutorial board sizing is now independent of player gameplay settings and defined by tutorial config instead of runtime min-clamping.
3. Tutorial mouse-operation stages now require sustained interaction instead of single quick gestures.
4. Tutorial overlay placement in `3D` and `4D` is constrained to a safe side lane so it no longer obstructs the game board.
5. Release packaging now builds native installer artifacts instead of archive bundles:
   - Windows: `.msi`
   - macOS: `.dmg`
   - Linux: `.deb`
6. Release workflow now builds all installer targets on GitHub and publishes tagged assets to the GitHub release.
7. 4D tutorial and exploration profiles were compacted to smaller fixed boards, and tutorial copy was simplified to plain-language `Do this`/`Tip`/`USE` prompts.

### Fixed
1. Stability Watch workflow bootstrap now installs the project correctly for the `src/` layout.
2. Windows packaging now fails fast with a clear message when the host lacks `.NET 6+` for WiX.
3. Accidentally tracked configuration-reference scratch fixtures were removed from the repository and ignored going forward.
4. Canonical tech-debt tracking and `CURRENT_STATE.md` were resynchronized before the `0.4` release.
## 2026-02-21

### Added
1. Menu graph linting contract:
   - runtime linter module: `tetris_nd/menu_graph_linter.py`
   - CLI tool: `tools/lint_menu_graph.py`
   - regression test: `tetris_nd/tests/test_menu_graph_linter.py`

### Changed
1. Menu structure config now includes graph-defined menus and explicit entrypoints:
   - `config/menu/structure.json` (`menu_entrypoints`, `menus`)
2. Menu config validation now supports graph-first menu payloads with legacy fallback compatibility:
   - `tetris_nd/menu_config.py`
3. New generic menu runtime primitives were introduced:
   - `tetris_nd/menu_runner.py` (`MenuRunner`, `ActionRegistry`)
4. Launcher menu flow now runs through graph navigation and action dispatch; hardcoded play picker removed:
   - `front.py`
5. Pause menu flow now runs through graph navigation and action dispatch while preserving pause decisions/status behavior:
   - `tetris_nd/pause_menu.py`
6. CI/contract hooks now include menu graph linting:
   - `scripts/ci_check.sh`
   - `tools/validate_project_contracts.py`
   - `config/project/policy/manifests/canonical_maintenance.json`
7. Menu policy tests now assert graph IA and play-route capacity:
   - `tetris_nd/tests/test_menu_policy.py`

## 2026-02-20

### Changed
1. Keybinding file load/save flow now uses one shared IO/context resolver:
   - `tetris_nd/keybindings.py` (`_resolve_keybindings_io_context`)
2. Menu config validation logic now uses shared primitive validators to reduce duplication:
   - `tetris_nd/menu_config.py` (`_require_object`, `_require_bool`, `_require_int`, `_require_number`)
3. Removed test-only wrapper exports from ND planner module:
   - `tetris_nd/playbot/planner_nd.py`
   - tests now import scoring/simulation helpers directly from `tetris_nd/playbot/planner_nd_core.py`
4. Removed obsolete menu-guide compatibility shim:
   - deleted `tetris_nd/menu_gif_guides.py`
   - canonical guide module remains `tetris_nd/menu_control_guides.py`
5. Stage-2 config-validation dedup:
   - `tetris_nd/menu_config.py` now uses shared string-list and object/string validators for row/action/scope/category paths.
6. Stage-2 keybinding profile handling dedup:
   - `tetris_nd/keybindings.py` now uses shared dimension constants and clone helper flow for profile cloning/materialization.
7. Stage-2 playbot enum boilerplate reduction:
   - `tetris_nd/playbot/types.py` now uses shared typed helpers for enum label and index resolution.
8. Keybinding persistence path simplification:
   - `tetris_nd/keybindings.py` now treats `small` as the canonical root-file profile (`keybindings/{2d,3d,4d}.json`) and drops legacy fallback/dual-write branches.
9. Stage-3 dead-code cleanup:
   - removed unreferenced helpers from:
     - `tetris_nd/runtime_config.py` (`playbot_policy_payload`, `audio_sfx_payload`)
     - `tetris_nd/topology.py` (`topology_mode_index`)
     - `tetris_nd/topology_designer.py` (`reset_topology_designer_cache`)
10. Stage-3 validator dedup:
   - `tetris_nd/menu_config.py` now reuses shared primitive validators in launcher item, setup field, and split-rule validation paths.
11. Stage-4 launcher flow dedup:
    - `tetris_nd/launcher_play.py` now uses a shared `_launch_mode_flow` path for 2D/3D/4D startup/run/return orchestration.
12. Stage-4 playbot tooling simplification:
    - removed benchmark wrapper exports from `tetris_nd/playbot/types.py`,
    - `tools/bench_playbot.py` and `tools/analyze_playbot_policies.py` now read benchmark thresholds/history path directly from `tetris_nd/runtime_config.py`.
13. Stage-5 runtime config cleanup:
    - removed unused `STATE_DIR` constant/import path from `tetris_nd/runtime_config.py`,
    - consolidated repeated dimension-bucket and name-normalization lookup paths in runtime-config accessors.
14. Stage-6 external icon-pack integration:
    - added external action-icon mapping config: `config/help/icon_map.json`,
    - normalized SVG icon pack under `assets/help/icons/transform/svg`,
    - updated `tetris_nd/control_icons.py` to load SVG action icons first and keep procedural fallback for missing/unmapped actions,
    - updated help asset contract/docs: `config/project/policy/manifests/help_assets_manifest.json`, `docs/help/HELP_INDEX.md`, `docs/PROJECT_STRUCTURE.md`, and canonical-maintenance rules.
15. Desktop packaging baseline added for no-system-Python local installs:
    - canonical PyInstaller spec: `packaging/pyinstaller/tet4d.spec`,
    - local OS build scripts: `packaging/scripts/build_macos.sh`, `packaging/scripts/build_linux.sh`, `packaging/scripts/build_windows.ps1`,
    - CI packaging matrix workflow: `.github/workflows/release-packaging.yml`.
16. Desktop packaging documentation and release contracts updated:
    - added `docs/RELEASE_INSTALLERS.md`,
    - added `docs/rds/RDS_PACKAGING.md`,
    - updated `README.md`, `docs/RELEASE_CHECKLIST.md`, `docs/PROJECT_STRUCTURE.md`, `docs/README.md`, and `docs/RDS_AND_CODEX.md`.
17. Canonical maintenance contract expanded to include packaging artifacts and workflow:
    - `config/project/policy/manifests/canonical_maintenance.json`.
18. Font initialization stack was unified with profile-driven values:
    - added shared font module `tetris_nd/font_profiles.py`,
    - removed duplicated `GfxFonts` + `init_fonts()` implementations from `tetris_nd/gfx_game.py`, `tetris_nd/frontend_nd.py`, and `tetris_nd/front3d_render.py`,
    - launcher now initializes fonts through one shared profile factory in `front.py`,
    - per-mode visual values preserved (`2d` panel font `18`, `nd` panel font `17`).
19. Repository hygiene cleanup completed:
    - removed tracked non-source artifacts (`.idea/`, `app.log`, legacy GIF help assets, duplicate icon-source pack directory),
    - updated `.gitignore`, help assets docs, project-structure docs, backlog, and general RDS cleanup policy wording.
20. Full git-history purge executed for removed artifacts across refs, followed by force-push synchronization.
21. Post-purge secret scan sweep re-run through `python3 tools/scan_secrets.py`.

## 2026-02-19

### Added
1. Local environment bootstrap script:
   - `scripts/bootstrap_env.sh`
   - creates/updates `.venv` and installs runtime + local quality tools (`pygame-ce`, `ruff`, `pytest`).
2. Canonical contract regex rules support in:
   - `tools/validate_project_contracts.py`
   - manifest fields: `must_match_regex` and `must_not_match_regex`.
3. Control UI helper parity/caching regression tests:
   - `tetris_nd/tests/test_control_ui_helpers.py`
4. Repository secret scanning policy and scanner:
   - `config/project/policy/manifests/secret_scan.json`
   - `tools/scan_secrets.py`
5. Shared project config/path loader for safe repo-relative resolution:
   - `tetris_nd/project_config.py`
6. Security/config governance document:
   - `docs/SECURITY_AND_CONFIG_PLAN.md`
7. Advanced topology profile definitions:
   - `config/topology/designer_presets.json`
8. Topology designer resolver/export helpers:
   - `tetris_nd/topology_designer.py`
9. Topology designer test coverage:
   - `tetris_nd/tests/test_topology_designer.py`
10. 4D render profiling tool:
    - `tools/profile_4d_render.py`
11. Gap-closure execution plan artifact:
    - `docs/history/plans/PLAN_4D_RENDER_GAPS_2026-02-19.md`
12. Dead-code/dedup cleanup planning artifact:
    - `docs/history/plans/PLAN_UNREFERENCED_HELPERS_AND_CODE_REDUCTION_2026-02-19.md`
13. Help/menu restructure `M1` artifacts:
    - `config/help/topics.json`
    - `config/help/action_map.json`
    - `config/schema/help_topics.schema.json`
    - `config/schema/help_action_map.schema.json`
    - `tetris_nd/help_topics.py`
    - `tetris_nd/tests/test_help_topics.py`

### Changed
1. `scripts/ci_check.sh` is now hermetic for lint/test tools:
   - removed global command fallback for `ruff`/`pytest`,
   - requires those modules in the selected `PYTHON_BIN`.
2. Project contract rules now assert the ci runner behavior and block stale pass-count snapshots in docs.
3. Control icon rendering now uses cached pre-rendered surfaces keyed by `(action,width,height)`:
   - `tetris_nd/control_icons.py`
4. Dimensional helper control rows were refactored to shared row-spec builders with unchanged output contracts:
   - `tetris_nd/control_helper.py`
5. Shared cross-screen text/gradient helpers extracted to:
   - `tetris_nd/ui_utils.py`
6. Keybindings UI flow split into dedicated input/view helpers:
   - `tetris_nd/keybindings_menu_input.py`
   - `tetris_nd/keybindings_menu_view.py`
7. Shared ND setup->runtime launcher orchestration extracted to:
   - `tetris_nd/launcher_nd_runner.py`
8. Playbot lookahead scaffolding now uses shared helper logic:
   - `tetris_nd/playbot/lookahead_common.py`
9. Runtime playbot-policy validation refactored from monolith paths into section validators:
   - `tetris_nd/runtime_config_validation.py`
10. Pause/settings menu rows are now externally configured and validated:
   - `config/menu/structure.json`
   - `tetris_nd/menu_config.py`
   - `tetris_nd/pause_menu.py`
11. Local CI now runs secret scanning before lint/tests:
    - `scripts/ci_check.sh` calls `tools/scan_secrets.py`.
12. Runtime path consumers now use shared safe path resolution from `tetris_nd/project_config.py`:
    - `tetris_nd/keybindings.py`
    - `tetris_nd/menu_settings_state.py`
    - `tetris_nd/runtime_config.py`
    - `tetris_nd/score_analyzer.py`
13. Selected hardcoded constants were externalized to `config/project/constants.json` and consumed by:
    - `tetris_nd/gfx_game.py`
    - `tetris_nd/front3d_render.py`
    - `tetris_nd/front4d_render.py`
    - `tetris_nd/text_render_cache.py`
    - `tetris_nd/ui_utils.py`
14. Shared projected-grid rendering now includes cache-keyed lattice segment caching for static camera states:
    - `tetris_nd/projection3d.py`
    - `tetris_nd/grid_mode_render.py`
15. Gradient background drawing in projection renderer now uses shared cached gradient path:
    - `tetris_nd/projection3d.py` -> `tetris_nd/ui_utils.py`.
16. Pause-menu action handling was simplified to a compact action-code dispatcher:
    - reduced duplicated per-action handlers in `tetris_nd/pause_menu.py`.
17. Shared projection cache-key builders were added and reused in 3D/4D renderers:
    - `tetris_nd/projection3d.py`
    - `tetris_nd/front3d_render.py`
    - `tetris_nd/front4d_render.py`
18. Dead projected-grid drawing helpers were removed from `tetris_nd/projection3d.py` after cached-segment path adoption.
19. Score-analyzer validation/update code was consolidated and deduplicated in `tetris_nd/score_analyzer.py`.
20. Added setup-selectable topology presets (`bounded`,`wrap_all`,`invert_all`) for 2D/3D/4D gameplay, with gravity-axis wrapping disabled by default.
21. Menu defaults/structure and persisted settings now include `topology_mode` per dimension.
22. Added deterministic engine-side topology handling for wrapped and inverted edge modes in 2D/ND gameplay paths.
23. Small-profile rotation defaults were replanned to keyboard-pair ladder:
    - 2D: `Q/W`
    - 3D: `Q/W`, `A/S`, `Z/X`
    - 4D: `Q/W`, `A/S`, `Z/X`, `R/T`, `F/G`, `V/B`.
24. Default system bindings were deconflicted from the new 4D small rotation ladder:
    - restart moved to `Y`,
    - toggle-grid moved to `C`.
25. Setup flows now support hidden advanced topology controls per dimension:
    - `topology_advanced`
    - `topology_profile_index`
26. 2D/3D/4D config builders now support profile-driven per-axis/per-edge topology rules.
27. Topology engine now supports explicit edge-rule payloads (per-axis neg/pos behavior) while preserving deterministic mapping.
28. Additional animation timing constants were externalized to `config/project/constants.json` with code-level fallbacks:
    - rotation tween duration,
    - 2D clear effect duration,
    - 3D/4D clear effect durations.
29. Menu schema/defaults were expanded for topology designer fields:
    - `config/menu/defaults.json`
    - `config/menu/structure.json`
    - `config/schema/menu_settings.schema.json`
30. Safe project I/O path config now includes topology export target:
    - `config/project/io_paths.json`
    - `tetris_nd/project_config.py`
31. Rotation-animation overlay rendering now routes through topology-aware mapping (bounded/wrap/invert parity) in:
    - `tetris_nd/gfx_game.py`
    - `tetris_nd/front3d_render.py`
    - `tetris_nd/front4d_render.py`
    - `tetris_nd/topology.py`
32. Invert-boundary seam movement was stabilized for seam-straddling ND pieces via deterministic piece-level fallback mapping in:
    - `tetris_nd/topology.py`
    with regression tests:
    - `tetris_nd/tests/test_topology.py`
    - `tetris_nd/tests/test_game_nd.py`
33. 4D camera/view hyperplane turns (`xw`/`zw`) implemented as render-only animated view controls in:
    - `tetris_nd/front4d_render.py`
    - `tetris_nd/front4d_game.py`
34. 4D keybinding camera actions extended and wired:
    - `view_xw_neg/view_xw_pos/view_zw_neg/view_zw_pos`
    - defaults in `tetris_nd/keybindings_defaults.py`
    - shipped bindings in `keybindings/4d.json` and profile files.
35. 4D camera/view helper grouping updated to expose new view-plane controls:
    - `tetris_nd/control_helper.py`
    - `tetris_nd/keybindings_catalog.py`
36. Added test coverage for the new 4D view-plane features:
    - `tetris_nd/tests/test_front4d_render.py`
    - `tetris_nd/tests/test_nd_routing.py`
    - `tetris_nd/tests/test_gameplay_replay.py`
    - `tetris_nd/tests/test_control_ui_helpers.py`
    - `tetris_nd/tests/test_keybindings.py`
37. 4D projection cache keys now include total `W` size in render extras to prevent stale cross-config lattice/helper cache reuse:
    - `tetris_nd/front4d_render.py`
38. 4D per-layer zoom fit now runs through hyper-view transforms (`xw`/`zw` + centered `w` layer) to keep outer layers visible:
    - `tetris_nd/front4d_render.py`
39. Added 4D render regressions for cache-key separation and hyper-view zoom bounds:
    - `tetris_nd/tests/test_front4d_render.py`
40. Added projection-lattice cache observability helpers for test/profiling validation:
    - `tetris_nd/projection3d.py`
41. Added black-box 4D frame-cache regression for cross-config `W`-size separation:
    - `tetris_nd/tests/test_front4d_render.py`
42. Profiler/benchmark output paths are now restricted to project-root-local destinations:
    - `tools/profile_4d_render.py`
    - `tools/bench_playbot.py`
    - `tools/analyze_playbot_policies.py`
43. Removed definition-only unreferenced helpers from:
    - `tetris_nd/frontend_nd.py`
    - `tetris_nd/menu_keybinding_shortcuts.py`
    - `tetris_nd/menu_model.py`
    - `tetris_nd/project_config.py`
    - `tetris_nd/score_analyzer.py`
44. Project contract validator now enforces help-topic/action-map consistency against known bindable actions:
    - `tools/validate_project_contracts.py`
    - coverage is checked for `config/help/topics.json` + `config/help/action_map.json`
45. Added shared menu/help layout-zone engine and migrated help rendering from fixed coordinates to zone-based layout:
    - `tetris_nd/menu_layout.py`
    - `tetris_nd/help_menu.py`
46. Added regression coverage for compact/non-overlapping layout-zone contracts:
    - `tetris_nd/tests/test_menu_layout.py`
47. Added configurable help layout tokens under project constants:
    - `config/project/constants.json` (`layout.help.*`)
48. Help topic selection now uses context/dimension-filtered data from help registry config:
    - `tetris_nd/help_topics.py` (`help_topics_for_context`, `normalize_help_context`)
49. Help pages now render live action-key rows from runtime bindings + action-topic contract:
    - `tetris_nd/help_menu.py`
    - `config/help/action_map.json`
50. Help overflow handling now uses explicit subpage paging (`[`/`]`, `PgUp`/`PgDn`) instead of silent truncation:
    - `tetris_nd/help_menu.py`
51. Added M3 help coverage tests and quick/full lane validation:
    - `tetris_nd/tests/test_help_menu.py`
    - `tetris_nd/tests/test_help_topics.py`
    - `tools/validate_project_contracts.py`
52. Pause menu actions are now sourced from config and validated against supported runtime actions:
    - `config/menu/structure.json` (`pause_menu_actions`)
    - `tetris_nd/menu_config.py`
    - `tetris_nd/pause_menu.py`
53. Launcher/pause parity entrypoints are now contract-enforced in menu config validation:
    - `tetris_nd/menu_config.py` (`_enforce_menu_entrypoint_parity`)
54. Help compact-window policy is now explicit and threshold-driven:
    - `tetris_nd/help_menu.py` (`is_compact_help_view`)
    - `config/project/constants.json` (`layout.help.compact_*_threshold`)
55. Added M4 regression coverage for parity and compact rendering:
    - `tetris_nd/tests/test_menu_policy.py`
    - `tetris_nd/tests/test_help_menu.py`
56. Added setup-menu dedup regression coverage for the 3D adapter path:
    - `tetris_nd/tests/test_front3d_setup.py`
57. Setup-menu dedup follow-up completed by replacing duplicated 3D setup render/value/config paths with shared ND setup logic:
    - `tetris_nd/front3d_setup.py` (thin adapter)
    - `tetris_nd/frontend_nd.py` (shared implementation)
58. Fixed 4D hyper-view board-slot mapping so quarter-turn `xw`/`zw` view rotations swap displayed `w`-layer board boxes deterministically:
    - added hyper-view-aware layer order + layer-rect mapping in `tetris_nd/front4d_render.py`,
    - ensured frame/grid/helper/piece rendering use the same layer-to-rect mapping.
59. Reworked 4D `xw`/`zw` view behavior to basis-driven board decomposition:
    - renderer now derives layer axis/count and per-layer board dims from signed-axis basis,
    - all per-layer paths (grid/shadow, cells, helper marks, clear animation) share one 4D->(layer,cell3) mapping in `tetris_nd/front4d_render.py`.
60. Fixed 4D input mapping so `move_w_neg/move_w_pos` follow current basis layer axis (identity=`w`, `xw`=`x`, `zw`=`z`) while keeping arrow movement viewer-relative:
    - `tetris_nd/frontend_nd.py`
    - `tetris_nd/front4d_game.py`
    - `tetris_nd/front4d_render.py`
61. Fixed exploration rotation render regression by preserving fractional tween coordinates in 4D cube-face rendering:
    - `tetris_nd/front4d_render.py`
62. Hardened 4D frame clear path to avoid stale panel artifacts when displayed layer count decreases:
    - `tetris_nd/front4d_render.py`
63. Added `macbook` built-in key profile (no function-key dependency for 4D view defaults), and compact-profile 4D `w` movement now defaults to `N`/`/`:
    - `tetris_nd/keybindings_defaults.py`
    - `tetris_nd/keybindings.py`
    - `keybindings/4d.json`
    - `keybindings/profiles/small/4d.json`
    - `keybindings/profiles/macbook/*.json`
64. Removed slicing controls/state across ND runtime and UI:
    - removed `SliceState` and slice dispatch from `tetris_nd/frontend_nd.py`,
    - removed slice HUD/highlight dependency in `tetris_nd/front4d_render.py`,
    - removed slice groups from keybinding/runtime/help models (`tetris_nd/keybindings.py`, `tetris_nd/control_helper.py`, `tetris_nd/keybindings_menu_model.py`, `config/help/*`).
65. Pause `Settings` now reuses the shared launcher settings hub instead of a duplicate pause-only settings implementation:
    - `tetris_nd/pause_menu.py` now routes `settings` action through `run_settings_hub_menu`,
    - pause summary label updated to `Audio + Display + Analytics`,
    - obsolete `pause_settings_rows` config/runtime path removed from `config/menu/structure.json` and `tetris_nd/menu_config.py`.
66. Launcher settings row layout is now fully config-driven:
    - row schema added to `config/menu/structure.json` (`settings_hub_layout_rows`),
    - strict validation/accessor added in `tetris_nd/menu_config.py`,
    - hardcoded settings row definitions removed from `tetris_nd/launcher_settings.py`.
67. Camera defaults moved to numeric mappings:
    - 3D camera defaults now use top-row digits `1-0` for yaw/pitch/zoom/projection/reset.
    - 4D camera defaults now use top-row digits `1-0` for view/yaw/pitch/zoom plus numeric keypad for advanced actions (`yaw fine`,`projection`,`reset`).
    - full-profile 4D movement defaults were adjusted to avoid collisions with numeric camera keys.

### Documentation
1. Setup flow in `README.md` now uses `scripts/bootstrap_env.sh` as canonical quick start.
2. `docs/BACKLOG.md`, `docs/GUIDELINES_RESEARCH.md`, and `docs/RDS_AND_CODEX.md` updated to mark the P2/P3 guardrail items closed.
3. `docs/rds/RDS_TETRIS_GENERAL.md` updated with bootstrap script and closure notes.
4. `docs/FEATURE_MAP.md` updated to document helper icon caching behavior.
5. Backlog and RDS status entries now mark the simplification batch as completed and verified (`ruff`, `C901`, `pytest`).
6. Added and linked repository-level security/config policy docs and config files in README + docs indexes.
7. RDS + feature docs updated for advanced topology-designer behavior, hidden-menu gating, and deterministic profile export path.
8. Backlog updated to close boundary-warping designer and animation-constant externalization follow-ups.
9. Added planning documentation for future 4D view/camera hyperplane rotations (`xw`/`zw`) in backlog and RDS/keybinding specs.
10. Updated RDS/backlog/feature-map docs to mark 4D `xw/zw` view-plane turns as implemented and tested.
11. Added explicit 4D testing requirements for full local CI and render profiling in:
    - `docs/rds/RDS_4D_TETRIS.md`
12. Normalized open `P3` backlog entries to structured ID/cadence/trigger/done format in:
    - `docs/BACKLOG.md`
13. Updated keybinding/4D/general/menu RDS and feature/help docs for no-slice architecture (`game/camera/system` grouping and no manual layer slicing controls).
13. Canonical maintenance contract now validates backlog structure markers/regex for active `P3` entries in:
    - `config/project/policy/manifests/canonical_maintenance.json`
14. Added active backlog/RDS follow-up for help and menu IA restructuring (`BKL-P2-006`) in:
    - `docs/BACKLOG.md`
    - `docs/rds/RDS_MENU_STRUCTURE.md`
15. Added active backlog follow-up for unreferenced-helper cleanup and setup-menu deduplication (`BKL-P2-007`) in:
    - `docs/BACKLOG.md`
    - `docs/history/plans/PLAN_UNREFERENCED_HELPERS_AND_CODE_REDUCTION_2026-02-19.md`
16. Updated `BKL-P2-007` scope after cleanup completion:
    - unreferenced-helper removal marked complete,
    - remaining scope narrowed to setup-menu render/value deduplication.
17. Added sourced help/menu restructuring report and phased execution plan:
    - `docs/history/plans/PLAN_HELP_AND_MENU_RESTRUCTURE_2026-02-19.md`
18. Updated `docs/rds/RDS_MENU_STRUCTURE.md` research basis with ARIA APG, Microsoft menu/flyout guidance, Material menu guidance, and content-structure references.
19. Expanded `BKL-P2-006` with concrete execution milestones and linked plan artifact in `docs/BACKLOG.md`.
20. Refreshed `docs/GUIDELINES_RESEARCH.md` to reflect current open gaps and current web-guideline source set.
21. Added implementation-status update for help/menu restructure plan (`M1` done; `M2`-`M4` pending):
    - `docs/history/plans/PLAN_HELP_AND_MENU_RESTRUCTURE_2026-02-19.md`
22. Updated menu/help RDS and backlog to record `M1` completion and keep remaining phases explicit:
    - `docs/rds/RDS_MENU_STRUCTURE.md`
    - `docs/BACKLOG.md`
23. Updated help/menu planning/backlog status to mark `M2` complete and keep `M3`-`M4` open:
    - `docs/history/plans/PLAN_HELP_AND_MENU_RESTRUCTURE_2026-02-19.md`
    - `docs/BACKLOG.md`
    - `docs/rds/RDS_MENU_STRUCTURE.md`
    - `docs/RDS_AND_CODEX.md`
    - `docs/rds/RDS_TETRIS_GENERAL.md`
24. Updated help/menu planning + RDS/backlog status to mark `M3` complete and keep `M4` open:
    - `docs/history/plans/PLAN_HELP_AND_MENU_RESTRUCTURE_2026-02-19.md`
    - `docs/BACKLOG.md`
    - `docs/rds/RDS_MENU_STRUCTURE.md`
    - `docs/RDS_AND_CODEX.md`
    - `docs/rds/RDS_TETRIS_GENERAL.md`
    - `docs/help/HELP_INDEX.md`
    - `docs/FEATURE_MAP.md`
25. Updated help/menu planning + RDS/backlog status to mark `M4` complete:
    - `docs/history/plans/PLAN_HELP_AND_MENU_RESTRUCTURE_2026-02-19.md`
    - `docs/BACKLOG.md`
    - `docs/rds/RDS_MENU_STRUCTURE.md`
    - `docs/rds/RDS_TETRIS_GENERAL.md`
    - `docs/RDS_AND_CODEX.md`
    - `docs/help/HELP_INDEX.md`
    - `docs/FEATURE_MAP.md`
26. Updated backlog/RDS/plan status to close setup-menu dedup follow-up (`BKL-P2-007`):
    - `docs/BACKLOG.md`
    - `docs/rds/RDS_TETRIS_GENERAL.md`
    - `docs/RDS_AND_CODEX.md`
    - `docs/GUIDELINES_RESEARCH.md`
    - `docs/history/plans/PLAN_UNREFERENCED_HELPERS_AND_CODE_REDUCTION_2026-02-19.md`
27. Updated 4D RDS/backlog to capture the `xw`/`zw` board-slot permutation requirement and closure:
    - `docs/rds/RDS_4D_TETRIS.md`
    - `docs/BACKLOG.md`
28. Added and completed basis-decomposition implementation plan for 4D `xw`/`zw` rotations:
    - `docs/history/plans/PLAN_4D_VIEW_BASIS_DECOMPOSITION_2026-02-19.md`
29. Updated 4D RDS and backlog to replace superseded panel-permutation semantics with basis-driven decomposition semantics:
    - `docs/rds/RDS_4D_TETRIS.md`
    - `docs/BACKLOG.md`
30. Updated keybinding/4D RDS and feature map for `macbook` profile, compact `w` movement keys, and basis-aware `move_w` semantics:
    - `docs/rds/RDS_KEYBINDINGS.md`
    - `docs/rds/RDS_4D_TETRIS.md`
    - `docs/FEATURE_MAP.md`
31. Added regression-fix execution plan artifact:
    - `docs/history/plans/PLAN_4D_REGRESSION_FIXES_2026-02-19.md`
32. Keybinding editor section model now splits gameplay actions into `Gameplay / Translation` and `Gameplay / Rotation` (no slice section).
33. Help live-key rendering now mirrors the same split (`System`, `Gameplay / Translation`, `Gameplay / Rotation`, `Camera / View`).
34. Side-panel control helpers now hide exploration-only translation rows unless exploration mode is active.
35. Shipped profile keybinding files were sanitized to remove legacy `slice` groups:
    - `keybindings/profiles/*/3d.json`
    - `keybindings/profiles/*/4d.json`
36. Dead no-op keybinding compatibility code removed:
    - unused `_merge_bindings` in `tetris_nd/keybindings.py`
    - unreachable grouped-loader branch in `tetris_nd/keybindings.py`
37. Added regression coverage for keybinding section split:
    - `tetris_nd/tests/test_keybindings_menu_model.py`
    - `tetris_nd/tests/test_help_menu.py`
    - `tetris_nd/tests/test_control_ui_helpers.py`

## 2026-02-18

### Added
1. Main keybindings section menu now separates `General` bindings from dimension-specific sections (`2D`,`3D`,`4D`).
2. Canonical maintenance contract file:
   - `config/project/policy/manifests/canonical_maintenance.json`
3. Contract validator script and regression test:
   - `tools/validate_project_contracts.py`
- `tetris_nd/tests/test_project_contracts.py`
4. Canonical maintenance artifacts connected and source-controlled:
   - `config/schema/menu_settings.schema.json`
- `config/schema/save_state.schema.json`
- `docs/migrations/menu_settings.md`
- `docs/migrations/save_state.md`
- `config/project/policy/manifests/replay_manifest.json`
- `docs/help/HELP_INDEX.md`
- `config/project/policy/manifests/help_assets_manifest.json`
- `docs/RELEASE_CHECKLIST.md`
5. Playbot repeated stability checker:
   - `tools/check_playbot_stability.py`
- wired into `scripts/ci_check.sh`
6. Score-analyzer protocol/persistence tests:
   - `tetris_nd/tests/test_score_analyzer.py` expanded with event/summary validation and file-write checks.
7. Scheduled stability-watch workflow:
   - `.github/workflows/stability-watch.yml`
8. Keybinding/menu decomposition helpers:
   - `tetris_nd/key_display.py`
- `tetris_nd/keybindings_menu_model.py`
9. Menu split-policy regression tests:
   - `tetris_nd/tests/test_menu_policy.py`
10. Exploration mode for `2D/3D/4D` setup flows:
   - no gravity/locking/clears,
   - minimal fitting board dimensions per selected piece set,
   - hard-drop repurposed to piece cycling for movement/rotation practice.
11. Gameplay help shortcut:
   - default `F1` system action opens Help directly during gameplay.
12. Per-action control icon renderer:
   - `tetris_nd/control_icons.py` used in keybinding rows and in-game helper rows.
13. Explicit pygame provider compatibility guard:
   - `tools/check_pygame_ce.py`verifies`pygame-ce`install and rejects legacy`pygame` shadowing.

### Changed
1. `General` scope behavior in keybindings menu now treats shared/system actions as cross-dimension operations.
2. Keybinding scope order config updated to include `general` (`config/menu/structure.json`).
3. Help/workflow text and RDS/docs references updated to describe `General/2D/3D/4D` keybinding sections.
4. Local CI script now enforces contract validation before test execution.
5. 4D dry-run validation hardening: deterministic debug fallback path and stronger default budget floor for debug-set dry runs.
6. Unified settings menu now includes `Analytics`category with persisted`Score logging` toggle.
7. `tetris_nd/launcher_settings.py` simplified to a single active unified-settings flow (legacy dead paths removed).
8. Help/control rendering for narrow windows improved:
   - `tetris_nd/help_menu.py` now stacks control-guide panels on narrow layouts.
   - `tetris_nd/control_helper.py` now renders bounded key/action columns to avoid overlap.
9. Menu settings category docs now include `Analytics`in`config/menu/structure.json`.
10. Control-guide rendering switched from animated GIF playback to simple arrow diagrams (rendered in-code).
11. Side-panel hierarchy updated so low-priority diagnostics (bot/analyzer lines) render in the lowest section.
12. Runtime config module decomposed: validation logic extracted to `tetris_nd/runtime_config_validation.py`.
13. Added configurable settings IA split policy in `config/menu/structure.json` (`settings_split_rules`).
14. Stability watch uses a longer 4D dry-run window (`max_pieces=40`) in`tools/check_playbot_stability.py`.
15. Keybinding stack simplification:
   - removed dead legacy control-line generation in `tetris_nd/keybindings.py`,
   - unified key-name rendering through `tetris_nd/key_display.py`,
   - reduced duplication in `tetris_nd/keybindings_menu.py` via shared model helpers.
16. Control-guide renderer naming normalized to `menu_control_guides.py`(with compatibility shim in`menu_gif_guides.py`).
17. Settings IA split policy is now enforced at config-load time using `settings_category_metrics`+`settings_split_rules`in`tetris_nd/menu_config.py`.
18. Help menu expanded with a dedicated menu-parity/settings-policy page.
19. Launcher settings subtitle and layout checks now validate top-level category policy from config.
20. Removed oversized combined guide panels from launcher/settings/pause/keybindings screens to prevent text/guide overlap.
21. 4D helper grid rendering now uses layer-local marks only (helper lines appear only on occupied W-layer boards).
22. Help menu was rebuilt into a fuller multi-page reference covering all modes, keys, features, settings, slicing, workflows, and troubleshooting.
23. Complexity hotspots were refactored to pass `C901` checks:
   - `front2d.py` (`run_game_loop`)
   - `tetris_nd/control_icons.py` (`draw_action_icon`)
   - `tetris_nd/loop_runner_nd.py` (`run_nd_loop`)
24. Local CI script now includes:
   - explicit `pygame-ce` compatibility check,
   - explicit complexity gate (`ruff --select C901`),
   - `.venv`-preferred Python selection with optional module/command fallback for lint/test runners.
25. RDS runtime headers were normalized to Python `3.11-3.14`+`pygame-ce` in 2D/3D/4D and Keybindings RDS files.
26. Backlog/guideline docs were synchronized to remove stale fixed pass-count snapshots and to track active maintenance items.
27. Macbook default 4D camera advanced controls no longer require keypad keys:
   - `yaw_fine_neg/yaw_fine_pos` -> `-`/`=`,
   - `cycle_projection` -> `P`,
   - `reset` -> `Backspace`.
28. Launcher IA was reworked to user-friendly top-level actions:
   - `Play`,`Continue`,`Settings`,`Controls`,`Help`,`Bot`,`Quit`,
   - `Play` now opens an explicit 2D/3D/4D mode picker,
   - `Continue` launches last-used mode setup directly.
29. Pause menu was simplified to core actions and aligned with launcher naming:
   - `Resume`,`Restart`,`Settings`,`Controls`,`Help`,`Bot`,`Back To Main Menu`,`Quit`.

### Documentation
1. Updated backlog and RDS references for the keybindings scope split.
2. Added/updated usage and feature map entries to reflect the new keybinding menu structure.
3. Added canonical-maintenance rule documentation in README, feature map, backlog, and RDS guidance.
4. Updated project-structure/docs index to include canonical schema/migration/replay/help/release artifacts.
5. Updated analyzer/menu RDS status and backlog mappings to reflect phase-2 completion and current open follow-up items.
6. Backlog and RDS gap sections updated to reflect closure of all previously open gap items.
7. Help index and asset manifest updated to document arrow-diagram renderer as the primary guide source.
8. README/help docs updated for exploration mode, `F1` gameplay help access, and icon-based control guidance.
9. Added rehaul planning artifacts for next menu/keybinding pass:
   - `docs/history/plans/PLAN_MENU_REHAUL_V2_2026-02-20.md`
   - RDS/backlog updates for `BKL-P1-005` (macbook no-keypad camera defaults) and `BKL-P1-006` (menu rehaul v2).
10. Updated RDS/feature docs to reflect implemented menu IA and no-keypad macbook camera defaults.
