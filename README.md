# Tet4D

Tet4D is a playable 2D/3D/4D Tetris-like game about learning to think spatially
beyond ordinary 3D intuition.

![4D play: the board shown as four W slices, with the next piece, hold and score beside it](docs/design/screenshots/graphical_language_p3/concept-a-4d.png)

## Download and play

Get the files from the [latest release](https://github.com/mousomer/tet4d/releases/latest).

| You want | Platform | File |
| --- | --- | --- |
| The game | macOS 13 or newer, Apple Silicon or Intel | `tet4d-godot-game-<version>-macos-universal.zip` |
| The Designer | Windows 10 or 11, 64-bit | `tet4d-designer-<version>-windows-x86_64.zip` |
| The Designer | Android tablet, arm64 | `tet4d-designer-<version>-android-arm64.apk` |
| The Designer | iPad | `tet4d-designer-<version>-ipados-xcodeproject.zip`, an Xcode project you build and sign yourself |
| The Python edition | Linux x86-64, macOS Apple Silicon, Windows x64 | `tet4d-python-<version>-…` as `.deb`, `.dmg` or `.msi` |

Each release also carries a manifest with the checksum of every file.

**First launch on macOS.** The game is not notarized by Apple, so macOS blocks
it the first time. Unzip it, move `Tet4D.app` to Applications and open it once.
When macOS refuses, Control-click the app and choose **Open**. On macOS 15 and
later, open **System Settings → Privacy & Security** instead and click
**Open Anyway**. macOS remembers the choice.

The game is released for macOS only for now. Windows and Linux players can
build it from source, as described [below](#build-from-source).

## What you get

- **The game.** Live 2D, 3D and 4D play with next-piece preview, ghost piece,
  hold, configurable level progression, sound, and display and accessibility
  settings. The Explorer lets you steer a piece through 2D, 3D and 4D boards
  whose edges are glued together, to learn how those spaces connect.
- **The Designer.** The same game, plus tools for tuning how it looks: the
  Presentation Designer, the Design Laboratory for comparing styles, and
  replays of recorded games and topology traces.
- **The Python edition.** The original implementation. It still holds the
  reference rules for gameplay that has not moved to the new engine, and the
  Topology Playground, which the Godot game does not have yet.

![3D play: the falling piece above its ghost, with the controls for every key along the bottom](docs/design/screenshots/graphical_language_p3/concept-a-3d.png)

## Controls

Each key keeps one meaning across 3D, 4D and the Explorer. Higher dimensions
add keys rather than changing existing ones.

| Action | Keys |
| --- | --- |
| Move left and right | A / D or the arrow keys |
| Move forward and back (3D, 4D) | W / S or the arrow keys |
| Move along the fourth axis (4D) | Q / E |
| Rotate in the screen plane | R / T |
| Rotate in the other 3D planes | F / G and V / B |
| Rotate through the fourth axis (4D) | Y / U, H / J and N / M |
| Soft drop / hard drop | Shift / Space |
| Hold | C |
| Pause / restart | P / Backspace |
| Camera (3D, 4D) | Left drag rotates, right drag pans, the wheel zooms. I / K / O / L turn the view, + / - zoom, 9 fits the board and 0 resets |
| Next mode | Tab |
| Full screen | F11 |

In 2D, Left and Right move, and R / T or W / S rotate. **Help** in the game's
navigation bar lists every key, including the 4D view turns.

## Build from source

You need git, a C++ compiler, Python 3.11 or newer and the exact Godot 4.8.
On a machine that already has them:

```bash
scripts/bootstrap_env.sh
./scripts/build_godot_tet4d_core.sh
godot --headless --editor --path godot/Tet4D.Godot --quit
godot --path godot/Tet4D.Godot res://scenes/game_bootstrap.tscn
```

The third command imports the project once per checkout. Without a scene
argument Godot opens the Designer at `res://scenes/designer_bootstrap.tscn`.
Building release packages is covered in `docs/RELEASE_INSTALLERS.md`, starting
from `packaging/godot/build_macos.sh` for the macOS game.

### Starting from scratch

The steps below take a machine with nothing installed to the running game on the
`design` branch. Every platform needs the same pieces: git and a C++
compiler, Python 3.11 or newer, the exact pinned Godot 4.8, a Python
environment with the pinned SCons, the native `tet4d_core` library built for
your machine, and one Godot import of the project.

How far each set of steps has been checked:

- **macOS:** run end to end on a fresh clone (Apple Silicon).
- **Linux:** the same steps CI runs on Ubuntu 24.04, not yet run end to end on
  a desktop.
- **Windows:** the same steps the Windows release job runs, not yet run end to
  end on a clean machine.

The pinned Godot downloads and their checksums come from
`config/project/policy_pack.json`. Use those exact builds; the test suite
rejects any other version.

### macOS

Run each block in Terminal, in order.

**1. Apple command line tools** (git and the C++ compiler):

```bash
xcode-select --install
```

**2. Python 3.11 or newer.** Install it from
[python.org](https://www.python.org/downloads/macos/) or with Homebrew
(`brew install python@3.13`). It is used only to create the project's own
environment in step 5. Use its versioned command (`python3.13` below; match
the version you installed): the `python3` that comes with the command line
tools is too old.

**3. Godot 4.8, exactly.** Download it, check it, install it, and put a
`godot` command on your `PATH`. Godot 4.8 has separate Apple Silicon and Intel
downloads; the first lines pick yours:

```bash
cd ~/Downloads
case "$(uname -m)" in
  arm64) ARCH=arm64; SUM=dfeed8673bc0795672fd895cec7ec0b0a7fe11185b1bff75cfe9883af6f1868a ;;
  *) ARCH=x86_64; SUM=257f25b6b488a922db01ada7bb417284d77b8655cde27bb7f52a2835db39fdde ;;
esac
curl -fLO "https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_macos.$ARCH.zip"
echo "$SUM  Godot_v4.8-stable_macos.$ARCH.zip" | shasum -a 256 -c
unzip -q "Godot_v4.8-stable_macos.$ARCH.zip"
mv Godot.app /Applications/
mkdir -p ~/.local/bin
ln -sf /Applications/Godot.app/Contents/MacOS/Godot ~/.local/bin/godot
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
godot --version
```

The last line must print `4.8.stable.official.6b1d9928d`.

**4. Get the code** on the design branch:

```bash
mkdir -p ~/workspace && cd ~/workspace
git clone --branch design https://github.com/mousomer/tet4d.git
cd tet4d
```

**5. Create the Python environment.** Make one virtual environment for the
project and declare it once for every checkout on this machine. Then let the
bootstrap script install the pinned dependencies into it, including SCons:

```bash
python3.13 -m venv ~/venvs/tet4d
~/venvs/tet4d/bin/python -m pip install packaging
mkdir -p ~/.config/workspace-governance
printf '{"schema_version": 1, "interpreter": "%s", "execution_mode": "source"}\n' \
  "$HOME/venvs/tet4d/bin/python" > ~/.config/workspace-governance/tet4d-workspace.local.json
scripts/bootstrap_env.sh
./gov check
```

`./gov check` must report `"status": "ok"`. The bootstrap check needs
`packaging` in the new environment before it can certify it, so install that
first. `PYTHON_BOOTSTRAP_BIN` does not work for a first bootstrap; use the
declaration above. See the [workspace governance contract](docs/architecture/workspace_governance_v0_1.md) for what the declaration means.

**6. Build the native core.** This also fetches the `godot-cpp` submodule and
takes a few minutes the first time:

```bash
./scripts/build_godot_tet4d_core.sh
```

It ends with `scons: done building targets.` and leaves
`godot/Tet4D.Godot/addons/tet4d_core/bin/libtet4d_core.macos.template_debug.framework`.

**7. Import the project once.** Godot builds its class cache on import.
Without it the scripts fail with `Could not find type ...` parse errors:

```bash
godot --headless --editor --path godot/Tet4D.Godot --quit
```

**8. Play.**

```bash
godot --path godot/Tet4D.Godot res://scenes/game_bootstrap.tscn
```

Running without the scene argument opens the Designer
(`res://scenes/designer_bootstrap.tscn`).

**Optional: run the Godot test suite.** It takes several minutes and ends with
`Godot 4.8 verification passed.`:

```bash
GODOT_BIN=/Applications/Godot.app/Contents/MacOS/Godot scripts/verify_godot.sh
```

### Linux

For Ubuntu 24.04 or a similar x86-64 distribution with a desktop session and
Vulkan drivers. Run each block in a terminal, in order.

**1. Build tools, git and Python.** Ubuntu 24.04's Python 3.12 is new enough:

```bash
sudo apt update
sudo apt install -y git build-essential curl unzip python3 python3-venv
```

**2. Godot 4.8, exactly:**

```bash
mkdir -p ~/opt/godot ~/.local/bin && cd ~/opt/godot
curl -fLO https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_linux.x86_64.zip
echo "df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893  Godot_v4.8-stable_linux.x86_64.zip" | sha256sum -c
unzip -q Godot_v4.8-stable_linux.x86_64.zip
chmod +x Godot_v4.8-stable_linux.x86_64
ln -sf ~/opt/godot/Godot_v4.8-stable_linux.x86_64 ~/.local/bin/godot
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
godot --version
```

It must print `4.8.stable.official.6b1d9928d`.

**3. Get the code**, as on macOS:

```bash
mkdir -p ~/workspace && cd ~/workspace
git clone --branch design https://github.com/mousomer/tet4d.git
cd tet4d
```

**4. Create the Python environment**, as on macOS with the system Python:

```bash
python3 -m venv ~/venvs/tet4d
~/venvs/tet4d/bin/python -m pip install packaging
mkdir -p ~/.config/workspace-governance
printf '{"schema_version": 1, "interpreter": "%s", "execution_mode": "source"}\n' \
  "$HOME/venvs/tet4d/bin/python" > ~/.config/workspace-governance/tet4d-workspace.local.json
scripts/bootstrap_env.sh
./gov check
```

**5. Build, import and play:**

```bash
./scripts/build_godot_tet4d_core.sh
godot --headless --editor --path godot/Tet4D.Godot --quit
godot --path godot/Tet4D.Godot res://scenes/game_bootstrap.tscn
```

The build leaves `libtet4d_core.linux.template_debug.x86_64.so` under
`godot/Tet4D.Godot/addons/tet4d_core/bin/`. If Godot cannot start Vulkan, add
`--rendering-driver opengl3` to the last command.

**Optional: run the Godot test suite:**

```bash
GODOT_BIN=~/opt/godot/Godot_v4.8-stable_linux.x86_64 scripts/verify_godot.sh
```

### Windows

For 64-bit Windows 10 or 11. The repository scripts are Bash scripts, so
everything after step 4 runs in **Git Bash**, as the Windows release job does.

**1. Install the tools:**

- [Git for Windows](https://git-scm.com/download/win), which includes Git Bash.
- [Python 3.13](https://www.python.org/downloads/windows/) from python.org.
  Keep the `py` launcher option selected.
- [Visual Studio 2022 Build Tools](https://visualstudio.microsoft.com/downloads/#build-tools-for-visual-studio-2022)
  with the **Desktop development with C++** workload. SCons finds this
  compiler on its own.

**2. Godot 4.8, exactly.** Download
`Godot_v4.8-stable_win64.exe.zip` from the
[4.8 release](https://github.com/godotengine/godot/releases/tag/4.8-stable)
and check it in PowerShell before unpacking:

```powershell
(Get-FileHash .\Godot_v4.8-stable_win64.exe.zip -Algorithm SHA512).Hash.ToLower()
```

It must print
`77434f7784af1cdec189904028a8ba1fe491c101d95eed480f9fe09d960eb33c06bd1115b03f5ad70a644315973b869296eb1cc9b8be45940b0acce4a0dd9b7a`.
Unpack it to a `Godot` folder in your user folder. That folder holds `Godot_v4.8-stable_win64.exe` and
`Godot_v4.8-stable_win64_console.exe`; use the console one for the commands
below so its output shows in the terminal.

**3. Open Git Bash** and give the console build a short name for this session:

```bash
GODOT=~/Godot/Godot_v4.8-stable_win64_console.exe
"$GODOT" --version
```

**4. Get the code:**

```bash
mkdir -p ~/workspace && cd ~/workspace
git clone --branch design https://github.com/mousomer/tet4d.git
cd tet4d
```

**5. Create the Python environment.** On Windows, install the project's
dependencies straight into its own environment and pass that interpreter to
the build, as the Windows release job does:

```bash
py -3.13 -m venv ~/venvs/tet4d
~/venvs/tet4d/Scripts/python.exe -m pip install --upgrade pip
~/venvs/tet4d/Scripts/python.exe -m pip install -e ".[dev]"
```

**6. Build, import and play:**

```bash
PYTHON_BIN=~/venvs/tet4d/Scripts/python.exe ./scripts/build_godot_tet4d_core.sh
"$GODOT" --headless --editor --path godot/Tet4D.Godot --quit
"$GODOT" --path godot/Tet4D.Godot res://scenes/game_bootstrap.tscn
```

The build leaves `libtet4d_core.windows.template_debug.x86_64.dll` under
`godot/Tet4D.Godot/addons/tet4d_core/bin/`.

### Updating and troubleshooting (all platforms)

After `git pull`, rebuild the native core when anything under `native/`
changed, and repeat the import when scripts were added or renamed. A new
worktree needs both; the Python environment is set up once per machine.

| Symptom | Fix |
|---|---|
| `Could not find type ...` or `... not declared in the current scope` | Run the import step. |
| `Nonexistent function ... in base 'Nil'` from `tet4d_core_bridge.gd` | The native core is missing. Run the build step. |
| `PYTHON_BIN: unbound variable` from the build script | The Python environment is not declared or not ready. Redo the environment step and check `./gov check`. |
| `interpreter version <unknown> cannot certify` from bootstrap | Install `packaging` into the new environment first. |
| `godot-cpp mismatch` from the test suite | `git submodule update --init native/third_party/godot-cpp` |
| `godot: command not found` | Open a new terminal, or rerun the `PATH` lines of the Godot step. |

The game keeps its log in `logs/godot.log` and its settings in
`shell_settings.json` under its data folder:
`~/Library/Application Support/Tet4D` on macOS, `~/.local/share/Tet4D` on
Linux and `%APPDATA%\Tet4D` on Windows.

## Python edition

![The Python edition's 4D mode: six W slices with the key list beside them](img.png)

After the environment step above, launch the Python front ends from the
repository root:

```bash
PY="$(./scripts/resolve_python_env.sh)"
"$PY" front.py                      # menu with every mode and tool
"$PY" front.py --frontend 4d        # also 2d or 3d
"$PY" cli/front.py --topology-playground
```

Never call a bare `python3` or `python` from `PATH`. Governed scripts resolve
the interpreter themselves, and `./scripts/resolve_python_env.sh` prints it for
commands of your own.

## Why this exists

Tet4D is motivated by a philosophical question:

**Is ordinary 3D spatial intuition a fixed ceiling, or a trained habit?**

A strong Kantian reading treats Euclidean 3D space as a necessary form of human spatial experience: higher dimensions
can be calculated, projected, and reasoned about, but not truly inhabited by intuition.

Thomas Reid points in the opposite direction. His “geometry of visibles” suggests that practical spatial understanding
is not simply read off the eye. It is stabilized through vision, touch, movement, correction, and repeated action in
the world.

Tet4D turns that question into an artifact. If spatial intuition is trained by action, then a structured 4D world is
not only something to visualize. It is something a player might gradually learn to move inside.

For the longer philosophical background, see
[docs/philosophy/PHILOSOPHY.md](docs/philosophy/PHILOSOPHY.md).

## Learning and tutorials

The learning material lives on the [`learning` branch](https://github.com/mousomer/tet4d/tree/learning/learning): Chapter 1 (gluing edges and recognizing topological surfaces), Chapter 2 (curvature, seam traversal and Mercator maps), Chapter 3 (seam comparisons), the square-gluing viewers and the surface sequences. Each `learning-vN` release on the [releases page](https://github.com/mousomer/tet4d/releases) carries its offline browser edition. Learning changes go to that branch, never to master.

## For contributors and agents

- **Canonical governance:** `AGENTS.md` and the six owners under
  `docs/governance/`. Run `./gov check` before work.
- **Verification:** `CODEX_MODE=1 ./scripts/verify.sh` is the main gate. It
  does not run the Godot suite; run `scripts/verify_godot.sh` for that.
  CI entry: `scripts/ci_check.sh`. Reuse rules:
  [docs/governance/VERIFICATION.md](docs/governance/VERIFICATION.md).
- **Security checks:** `tools/governance/scan_secrets.py` with
  `config/project/policy/manifests/secret_scan.json`, and
  `tools/governance/check_pygame_ce.py` for the Python runtime.
- **Branches:** see [Repository branches](#repository-branches).
- **Python environment:** the interpreter declaration, execution modes and
  bootstrap order are in
  [docs/architecture/workspace_governance_v0_1.md](docs/architecture/workspace_governance_v0_1.md).
  Run `git config blame.ignoreRevsFile .git-blame-ignore-revs` once per clone.
- **Configuration:** `docs/CONFIGURATION_REFERENCE.md` and
  `docs/USER_SETTINGS_REFERENCE.md`. Runtime files include
  `config/gameplay/score_analyzer.json`, `config/project/io_paths.json` and
  `config/project/constants.json`.
- **Godot project notes:** [godot/Tet4D.Godot/README.md](godot/Tet4D.Godot/README.md).
- **Product requirements:** [docs/rds/](docs/rds/).
- **Open work:** [docs/BACKLOG.md](docs/BACKLOG.md). **Changes by release:**
  [docs/CHANGELOG.md](docs/CHANGELOG.md). **All docs:**
  [docs/README.md](docs/README.md).
- **Reusable governance pack:** [docs/WORKSPACE_GOVERNANCE_PACK.md](docs/WORKSPACE_GOVERNANCE_PACK.md).

## Repository branches

Three branches are permanent. This table is the durable copy of their reason
notes; restore them as local Git descriptions after cloning.

| Branch | Reason for a separate branch | Base/target and lifetime |
| --- | --- | --- |
| `master` | Accepted product and release baseline, separate from design experiments and independently released learning material. | Default product integration target; retained while the product is maintained. |
| `design` | Integrate and playtest visual design changes before product acceptance, keeping experimental cockpit and board presentation work separate from `master`. | Visual-design integration target; reviewed product deliveries may target `master`; retained while this integration lane is needed. |
| `learning` | Independently versioned tutorials and offline educational releases with their own gate, separate from game implementation. | Learning-only integration target; never merged into `master`; retained while educational material is maintained. |

Every other branch is temporary and needs its own reason note before it is
created. Run `./scripts/install_git_hooks.sh` once per clone to enforce this;
see [change governance](docs/governance/CHANGE_GOVERNANCE.md#branch-reason-notes).

## License and contributing

Tet4D is released under the [PolyForm Noncommercial License 1.0.0](LICENSE):
free for personal and other noncommercial use, not for commercial use.

The project is in beta and does not accept pull requests. Please report bugs
and send feedback through [GitHub Issues](https://github.com/mousomer/tet4d/issues).
See [CONTRIBUTING.md](CONTRIBUTING.md).
