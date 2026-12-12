# Tet4D

Tet4D is a playable 2D/3D/4D Tetris-like project about learning to think spatially beyond ordinary 3D intuition.

The current professional-core product is the **Godot 4.7.2 game**: polished
bounded 2D, 3D, and 4D live play with NEXT, Ghost, Hold, replay, setup,
settings, display, and accessibility infrastructure.

The **Python/pygame implementation** remains reference authority for inherited
semantics that have not been transferred, and it retains topology, sandbox,
and simulation tools not yet integrated into the Godot product. It is not the
current professional-core release shell.

![4D game mode](img.png)

## What Tet4D Is

Tet4D began as a higher-dimensional Tetris experiment: falling pieces, slices, rotations, projections, and the attempt
to make four-dimensional structure playable rather than merely diagrammed. It now has three connected parts:

- **Game:** the Godot bounded 2D/3D/4D professional-core product.
- **Structure explorer:** topology and sandbox tools for inspecting how spaces connect and transform.
- **Reference and simulation tools:** Python-owned inherited semantics,
  topology experiments, and higher-dimensional simulation work.

## Python Reference / Legacy Tools

From the repo root:

```bash
scripts/bootstrap_env.sh
"$(./scripts/resolve_python_env.sh)" front.py
```

Or launch a specific Python frontend:

```bash
PY="$(./scripts/resolve_python_env.sh)"
"$PY" front.py --frontend 2d
"$PY" front.py --frontend 3d
"$PY" front.py --frontend 4d
"$PY" cli/front.py --topology-playground
"$PY" cli/front.py --topology-playground 4
```

## What You Can Do in Python

- `front.py` launches the full game and project tools.
- `--frontend 2d`, `--frontend 3d`, and `--frontend 4d` open the playable Python front ends.
- `cli/front.py --topology-playground` opens the Topology Playground, which remains in Python.
- `cli/front.py --topology-playground 4` opens the 4D topology playground path.

## Godot Product Quick Start

From the repo root, on a machine that is already set up:

```bash
./scripts/build_godot_tet4d_core.sh
godot --headless --editor --path godot/Tet4D.Godot --quit
godot --path godot/Tet4D.Godot res://scenes/game_bootstrap.tscn
```

The second command imports the project once per checkout. This starts the
game. For the Designer shell (Design Laboratory and Presentation Designer),
pass `res://scenes/designer_bootstrap.tscn` instead. On a new machine, follow
[Setting Up Godot From Scratch](#setting-up-godot-from-scratch) first.

Godot provides:

- `Live Plain 2D`
- `Live Plain 3D`
- `Live Plain 4D`
- `Replay Demos` for exported gameplay, topology, and endgame traces, in the
  Designer shell only (`Advanced / Diagnostics`); the game has no replay screen

Godot does not currently host the Topology Playground. That remains a Python
reference/tooling path outside the professional-core release gate.

Build the current macOS 13+ Universal release candidate with the exact pinned
Godot 4.7.2 editor and matching export templates:

```bash
GODOT_BIN=/path/to/Godot packaging/godot/build_macos.sh
```

See `docs/RELEASE_INSTALLERS.md` for the product families, artifact checks,
outside-tree smoke procedures, and current platform evidence.

## Repository branches

The three long-lived branches are `master` for the product, `design` for
visual-design integration, and `learning` for educational material. `design`
was previously named `graphical-design`. Keep each local branch synchronized
with its matching remote. Temporary work branches are removed after delivery;
`learning` stays separate and is never merged into `master`.

Each branch requires a unique reason note. These are the durable notes for the
permanent branches; preserve them as local Git descriptions after cloning.

| Branch | Reason for a separate branch | Base/target and lifetime |
| --- | --- | --- |
| `master` | Accepted product and release baseline, separate from design experiments and independently released learning material. | Default product integration target; retained while the product is maintained. |
| `design` | Integrate and playtest visual design changes before product acceptance, keeping experimental cockpit and board presentation work separate from `master`. | Visual-design integration target; reviewed product deliveries may target `master`; retained while this integration lane is needed. |
| `learning` | Independently versioned tutorials and offline educational releases with their own gate, separate from game implementation. | Learning-only integration target; never merged into `master`; retained while educational material is maintained. |

Temporary branches record their specific scope, base/target, need for isolation
and removal condition in a local Git description and a durable PR/task note.
See [change governance](docs/governance/CHANGE_GOVERNANCE.md#branch-reason-notes).

Run `./scripts/install_git_hooks.sh` in each clone to install shared creation
and push guards. They remain active across branch switches and linked worktrees.
Before creating a branch, set `branch.<name>.description` with these non-empty
labelled lines: `Branch:`, `Base/target:`, `Scope:`, `Why separate:` and
`Completion/removal:`. The `Branch:` value must match the name being created.
Missing/incomplete notes and copied scope/reason pairs are rejected before the
ref is created or published. Inspect existing notes with
`"$(./scripts/resolve_bootstrap_python.sh)" tools/governance/check_branch_reasons.py --all`.
Reinstall after hook changes; client hooks do not cover GitHub web/API actions
or clients that deliberately disable them. Normal content gates still apply;
branch deletion alone remains exempt.
For copying/renaming, Git does not reliably invoke the creation hook. Set the
destination note first and run the checker with `--copy SOURCE DESTINATION` or
`--rename SOURCE DESTINATION`; these guarded commands check before creating the
destination and keep its note intact. Direct raw `git branch -c/-m` bypasses
that creation check, but cannot bypass the installed push guard.

## Learning and tutorials

The learning material lives on the [`learning` branch](https://github.com/mousomer/tet4d/tree/learning/learning): Chapter 1 (gluing edges and recognizing topological surfaces), Chapter 2 (curvature, seam traversal and Mercator maps), Chapter 3 (seam comparisons), the square-gluing viewers and the surface sequences. Each `learning-vN` release on the [releases page](https://github.com/mousomer/tet4d/releases) carries its offline browser edition. Learning changes go to that branch, never to master.

## Why This Exists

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

## Setup

```bash
scripts/bootstrap_env.sh
```

So that `git blame` skips formatting-only commits, point it at the ignore list
once per clone:

```bash
git config blame.ignoreRevsFile .git-blame-ignore-revs
```

No activation is needed, and nothing should invoke a bare `python3`/`python`
from `PATH`. Governed scripts resolve the interpreter themselves; to get it for
a command of your own, ask the resolver:

```bash
"$(./scripts/resolve_python_env.sh)" -m pytest -q
```

To select one already-approved runtime interpreter for every worktree on a
machine, declare it once in the inherited workspace overlay:

```bash
mkdir -p "${XDG_CONFIG_HOME:-$HOME/.config}/workspace-governance"
cat > "${XDG_CONFIG_HOME:-$HOME/.config}/workspace-governance/tet4d-workspace.local.json" <<'JSON'
{"schema_version": 1, "interpreter": "/absolute/path/to/bin/python"}
JSON
```

Add `"execution_mode": "source"` there when that interpreter holds no editable
install of this project: every worktree then imports its own `src`, and
switching between them costs no reinstall. Ask the resolver for both at once:

```bash
eval "$(./gov env)"
```

It is keyed by workspace identity, so a worktree inherits it wherever it lives,
and it both starts governance and is certified: a fresh worktree with no `.venv`
and no bootstrap variables can run `./gov check` and `./gov doctor` from this
declaration alone. A repository `.governance/workspace.local.json` still
overrides the certified selection per checkout. It does not certify one shared
editable environment for multiple worktrees: each checkout still needs its own
editable-origin-valid environment.

`bootstrap_env.sh` is the only command that changes a Python environment, and
what it builds follows the declared mode: installed mode creates `.venv` and
installs this checkout editable into it, source mode synchronises declared
dependencies into the shared interpreter and installs no project, so no
worktree needs a `.venv` of its own. `verify_local.sh` creates nothing; it
reports an unready environment and runs the gate.

`bootstrap_env.sh` needs an approved interpreter to create the environment
from. It uses `GOVERNANCE_PYTHON`, else `$WORKSPACE_VENV/bin/python`, else the
inherited workspace overlay interpreter, else an existing `.venv`; on a machine
with none of those, declare the overlay above, export `WORKSPACE_VENV`, or set
`PYTHON_BOOTSTRAP_BIN` to a Python satisfying `requires-python`. See
`docs/architecture/workspace_governance_v0_1.md` for the full contract.

## Run Commands

Python launcher:

```bash
PY="$(./scripts/resolve_python_env.sh)"
"$PY" front.py
"$PY" front.py --frontend 2d
"$PY" front.py --frontend 3d
"$PY" front.py --frontend 4d
"$PY" cli/front.py --topology-playground
"$PY" cli/front.py --topology-playground 4
```

Godot front end:

```bash
./scripts/build_godot_tet4d_core.sh
godot --path godot/Tet4D.Godot res://scenes/game_bootstrap.tscn
```

Godot tests:

```bash
godot --headless --path godot/Tet4D.Godot --script tests/run_tests.gd
```

Native core build and parity tests:

```bash
./scripts/test_godot_tet4d_core.sh
native/tet4d_core/build/tests/geometry_core_tests --geometry-parity
native/tet4d_core/build/tests/query_core_tests --query-parity
```

Python-golden gameplay parity checks:

```bash
eval "$(./gov env)"
"$PYTHON_BIN" tools/migration/compare_cpp_gameplay_trace.py --all-plain-2d
"$PYTHON_BIN" tools/migration/compare_cpp_gameplay_trace.py --all-plain-nd
```

Primary verification gate:

```bash
CODEX_MODE=1 ./scripts/verify.sh
```

## Known Limitations

- Python remains reference authority for inherited, untransferred semantics;
  authority is subsystem-specific rather than language-global.
- Godot is the current bounded 2D/3D/4D professional-core product shell.
- Native C++ powers accepted live sessions plus geometry/query helpers and
  owns authoritative Hold under `AE-0055`.
- Topology Playground, broader topology editing, and Python-first development flows still live in the Python launcher.
- The current supported release target is a macOS 13+ Universal Godot app/ZIP.
  Linux and Windows Godot artifacts are development-configured but not
  runtime-accepted release targets. The Python/PyInstaller desktop packages are
  an active, separately named product family; macOS arm64, Linux amd64, and
  Windows x64 package/install/runtime/removal proof is complete from one
  integrated source SHA. The unified release workflow now builds these three
  installers plus the four explicitly named Godot Designer packages from one
  source SHA and emits a checksum manifest after all seven pass.

## More Docs

- Documentation map:
  - `docs/CONFIGURATION_REFERENCE.md`
  - `docs/USER_SETTINGS_REFERENCE.md`
  - `docs/RELEASE_INSTALLERS.md`
- Godot shell notes: `godot/Tet4D.Godot/README.md`
- Philosophy and motivation: `docs/philosophy/PHILOSOPHY.md`
- Canonical governance: `AGENTS.md` and the six owners under `docs/governance/`
- Reusable governance pack: [docs/WORKSPACE_GOVERNANCE_PACK.md](docs/WORKSPACE_GOVERNANCE_PACK.md)
- Product requirements: `docs/rds/`
- Current open work: `docs/BACKLOG.md`

## Developer References

- Packaging:
  - `packaging/godot/build_macos.sh`
- Verification:
  - `scripts/ci_check.sh`
  - `tools/governance/scan_secrets.py`
  - `tools/governance/check_pygame_ce.py`
- Runtime config:
  - `config/gameplay/score_analyzer.json`
  - `config/project/io_paths.json`
  - `config/project/constants.json`
  - `config/project/policy/manifests/secret_scan.json`

## Setting Up Godot From Scratch

These steps take a machine with nothing installed to the running game on the
`design` branch. Every platform needs the same pieces: git and a C++
compiler, Python 3.11 or newer, the exact pinned Godot 4.7.2, a Python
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

**3. Godot 4.7.2, exactly.** Download it, check it, install it, and put a
`godot` command on your `PATH`:

```bash
cd ~/Downloads
curl -fLO https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_macos.universal.zip
echo "c58a24e31d720be9d62f60cb5627c4e695fb72f21b0cfe1bc9ccaa9a3b3ba63e  Godot_v4.7.2-stable_macos.universal.zip" | shasum -a 256 -c
unzip -q Godot_v4.7.2-stable_macos.universal.zip
mv Godot.app /Applications/
mkdir -p ~/.local/bin
ln -sf /Applications/Godot.app/Contents/MacOS/Godot ~/.local/bin/godot
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.zshrc
source ~/.zshrc
godot --version
```

The last line must print `4.7.2.stable.official.ed1daf0bf`.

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
declaration above. See [Setup](#setup) for what the declaration means.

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
`Godot 4.7.2 verification passed.`:

```bash
GODOT_BIN=/Applications/Godot.app/Contents/MacOS/Godot scripts/verify_godot_4_7.sh
```

### Linux

For Ubuntu 24.04 or a similar x86-64 distribution with a desktop session and
Vulkan drivers. Run each block in a terminal, in order.

**1. Build tools, git and Python.** Ubuntu 24.04's Python 3.12 is new enough:

```bash
sudo apt update
sudo apt install -y git build-essential curl unzip python3 python3-venv
```

**2. Godot 4.7.2, exactly:**

```bash
mkdir -p ~/opt/godot ~/.local/bin && cd ~/opt/godot
curl -fLO https://github.com/godotengine/godot/releases/download/4.7.2-stable/Godot_v4.7.2-stable_linux.x86_64.zip
echo "cadd3204e728a35d3f13adb7fd0d7902636b79f6b95c40c265eb73b6c35329e4  Godot_v4.7.2-stable_linux.x86_64.zip" | sha256sum -c
unzip -q Godot_v4.7.2-stable_linux.x86_64.zip
chmod +x Godot_v4.7.2-stable_linux.x86_64
ln -sf ~/opt/godot/Godot_v4.7.2-stable_linux.x86_64 ~/.local/bin/godot
echo 'export PATH="$HOME/.local/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc
godot --version
```

It must print `4.7.2.stable.official.ed1daf0bf`.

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
GODOT_BIN=~/opt/godot/Godot_v4.7.2-stable_linux.x86_64 scripts/verify_godot_4_7.sh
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

**2. Godot 4.7.2, exactly.** Download
`Godot_v4.7.2-stable_win64.exe.zip` from the
[4.7.2 release](https://github.com/godotengine/godot/releases/tag/4.7.2-stable)
and check it in PowerShell before unpacking:

```powershell
(Get-FileHash .\Godot_v4.7.2-stable_win64.exe.zip -Algorithm SHA512).Hash.ToLower()
```

It must print
`83decd58fdf67b9d657958a1ae6bf1929c20785315a81effe245874cdc57acb709bf868e00778a96984338c1b29dafdb453c6847747694621c6ecf5da2259993`.
Unpack it to a `Godot` folder in your user folder. That folder holds `Godot_v4.7.2-stable_win64.exe` and
`Godot_v4.7.2-stable_win64_console.exe`; use the console one for the commands
below so its output shows in the terminal.

**3. Open Git Bash** and give the console build a short name for this session:

```bash
GODOT=~/Godot/Godot_v4.7.2-stable_win64_console.exe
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
