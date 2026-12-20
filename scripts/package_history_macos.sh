#!/usr/bin/env bash
# Private arm64 development export with the macOS session adapter.
set -euo pipefail
cd "$(dirname "$0")/.."
eval "$(./gov env)"
: "${TET4D_MACOS_TEMPLATE:?Set TET4D_MACOS_TEMPLATE to the matching macos.zip}"
: "${TET4D_DEV_PUBLISHABLE_KEY:?Set the development publishable key}"
[[ "$TET4D_DEV_PUBLISHABLE_KEY" =~ ^sb_publishable_[a-zA-Z0-9_-]+$ ]] || exit 2
out="${1:-$PWD/state/m3/Tet4D-Accounts.app}"
[[ "$out" == /*.app && ! -e "$out" ]] || { echo "Choose a new absolute .app path"; exit 2; }
mkdir -p "$(dirname "$out")"
work=$(mktemp -d "${TMPDIR:-/tmp}/tet4d-accounts.XXXXXXXX")
trap '"$PYTHON_BIN" -c "import shutil,sys; shutil.rmtree(sys.argv[1])" "$work"' EXIT
game="$work/game"
cp -R godot/Tet4D.Godot "$game"
cpp=native/third_party/godot-cpp
addon="$game/addons/session"
mkdir -p "$addon" "$game/.godot"
clang++ -dynamiclib -std=c++17 -fobjc-arc -framework Foundation -framework Security \
  -framework LocalAuthentication -I "$cpp/include" -I "$cpp/gen/include" \
  godot/history_macos/session.mm "$cpp/bin/libgodot-cpp.macos.template_debug.arm64.a" \
  -o "$addon/session.dylib"
cat > "$addon/session.gdextension" <<'EXT'
[configuration]
entry_symbol = "tet4d_history_init"
compatibility_minimum = "4.7"
[libraries]
macos.debug = "res://addons/session/session.dylib"
EXT
printf '\nres://addons/session/session.gdextension\n' >> "$game/.godot/extension_list.cfg"
"$PYTHON_BIN" - "$game" <<'PY'
import os,sys
from pathlib import Path
root=Path(sys.argv[1])
p=root/'project.godot'
p.write_text(p.read_text().replace('res://scenes/trace_replay.tscn','res://scenes/game_bootstrap.tscn').replace('custom_user_dir_name="Tet4D"','custom_user_dir_name="Tet4D-History-Development"'))
p=root/'export_presets.cfg'
p.write_text(p.read_text().replace('binary_format/architecture="universal"', 'binary_format/architecture="universal"\ncustom_template/debug="'+os.environ["TET4D_MACOS_TEMPLATE"]+'"',1))
PY
"${GODOT_BIN:-godot}" --headless --path "$game" --export-debug "macOS Universal" "$out"
printf '%s' "$TET4D_DEV_PUBLISHABLE_KEY" > "$out/Contents/Resources/tet4d-public.txt"
codesign --force --deep --sign - "$out"
codesign --verify --deep --strict "$out"
"$PYTHON_BIN" tools/governance/scan_secrets.py --bundle "$out"
