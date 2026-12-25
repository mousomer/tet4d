#!/usr/bin/env bash
# Stage 56H test-sheet launcher: opens the game product from one checkout with a
# chosen profile and window size, and prints the revision under test.
#
#   tools/qa-sheets/stage-56h/launch.sh [--checkout DIR] [--profile fresh|qa|qa-reset|saved]
#                                       [--size WxH] [--scale N] [--requires COMMIT]
#                                       [-- extra game args]
#
# --checkout  repository checkout to run (default: this script's checkout)
# --profile   fresh: a new empty profile every launch (first-run experience)
#             qa: a persistent scratch profile kept between launches
#             qa-reset: empty the qa profile first, then launch it
#             saved: your real profile (~/Library/Application Support/Tet4D)
# --size      window client size in points, e.g. 1440x900 or 1280x720; applies
#             to fresh/qa/qa-reset only (saved keeps your remembered size)
# --requires  stop unless the checkout contains this commit, so a sheet cannot
#             be marked against a build without the change it tests
# --scale     display scale (default 2, a Retina display; use 1 on a 1x monitor)
set -euo pipefail

checkout="$(cd "$(dirname "$0")/../../.." && pwd)"
profile="fresh"
size=""
scale="2"
requires=""
extra=()
while [[ $# -gt 0 ]]; do
  case "$1" in
    --checkout) checkout="$(cd "$2" && pwd)"; shift 2 ;;
    --profile) profile="$2"; shift 2 ;;
    --size) size="$2"; shift 2 ;;
    --scale) scale="$2"; shift 2 ;;
    --requires) requires="$2"; shift 2 ;;
    --) shift; extra=("$@"); break ;;
    *) echo "launch.sh: unknown argument $1" >&2; exit 2 ;;
  esac
done

godot_bin="${GODOT_BIN:-$(command -v godot || true)}"
if [[ -z "$godot_bin" ]]; then
  echo "launch.sh: godot not found; set GODOT_BIN" >&2
  exit 1
fi
project="$checkout/godot/Tet4D.Godot"
if [[ ! -f "$project/project.godot" ]]; then
  echo "launch.sh: $checkout is not a tet4d checkout" >&2
  exit 1
fi

if [[ -n "$requires" ]] && ! git -C "$checkout" merge-base --is-ancestor "$requires" HEAD 2>/dev/null; then
  echo "launch.sh: $checkout does not contain $requires, the change this sheet tests; update it first" >&2
  exit 1
fi

# Resolve the temp root: macOS $TMPDIR runs through the /var symlink and ends in
# "/". Godot's renderer then rejects user:// at start-up ("Can't create shader
# cache folder") although ordinary file writes still work.
tmp_root="$(cd "${TMPDIR:-/tmp}" && pwd -P)"
qa_home="$tmp_root/tet4d-56h-qa-profile"
case "$profile" in
  fresh) run_home="$(mktemp -d "$tmp_root/tet4d-56h-fresh.XXXXXX")" ;;
  qa) run_home="$qa_home" ;;
  qa-reset) rm -rf "$qa_home"; run_home="$qa_home" ;;
  saved) run_home="$HOME" ;;
  *) echo "launch.sh: --profile must be fresh, qa, qa-reset or saved" >&2; exit 2 ;;
esac

if [[ "$profile" != "saved" ]]; then
  settings_dir="$run_home/Library/Application Support/Tet4D"
  mkdir -p "$settings_dir"
  if [[ -n "$size" ]]; then
    if [[ ! "$size" =~ ^([0-9]+)x([0-9]+)$ ]]; then
      echo "launch.sh: --size must look like 1440x900" >&2
      exit 2
    fi
    px_w=$(( BASH_REMATCH[1] * scale ))
    px_h=$(( BASH_REMATCH[2] * scale ))
    settings="$settings_dir/shell_settings.json"
    if [[ -f "$settings" ]]; then
      "${PYTHON_BIN:-python3}" - "$settings" "$px_w" "$px_h" <<'EOF'
import json, sys
path, w, h = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
data = json.load(open(path))
data.setdefault("settings", {})["display.windowed_size"] = [w, h]
data["settings"]["display.window_mode"] = "windowed"
json.dump(data, open(path, "w"), indent=2)
EOF
    else
      printf '{"schema_version": 3, "settings": {"display.window_mode": "windowed", "display.windowed_size": [%d, %d]}}\n' \
        "$px_w" "$px_h" > "$settings"
    fi
  fi
elif [[ -n "$size" ]]; then
  echo "launch.sh: --size is ignored with --profile saved (your remembered size is used)" >&2
fi

revision="$(git -C "$checkout" rev-parse --short=8 HEAD)"
branch="$(git -C "$checkout" rev-parse --abbrev-ref HEAD)"
dirty=""
if [[ -n "$(git -C "$checkout" status --porcelain -- godot native)" ]]; then
  dirty=" (UNCOMMITTED godot/native changes: results do not identify a revision)"
fi
echo "Tet4D 56H test build: $branch @ $revision$dirty"
echo "Profile: $profile ($run_home)${size:+ · window ${size} points}"

HOME="$run_home" exec "$godot_bin" --path "$project" res://scenes/game_bootstrap.tscn ${extra[@]+"${extra[@]}"}
