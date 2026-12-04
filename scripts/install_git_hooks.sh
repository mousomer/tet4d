#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v git >/dev/null 2>&1; then
  echo "git is not available; skipping hook installation."
  exit 0
fi

if ! git rev-parse --git-dir >/dev/null 2>&1; then
  echo "Not a git worktree; skipping hook installation."
  exit 0
fi

common_git_dir="$(git rev-parse --path-format=absolute --git-common-dir)"
installed_hooks="$common_git_dir/tet4d-hooks"
current_hooks="$(git config --local --get core.hooksPath || true)"
if [[ -n "$current_hooks" && "$current_hooks" != ".githooks" && "$current_hooks" != "$installed_hooks" ]]; then
  echo "Refusing to replace an unknown core.hooksPath; preserve and reconcile custom hooks first." >&2
  exit 1
fi
if [[ -z "$current_hooks" ]]; then
  for hook in "$common_git_dir"/hooks/*; do
    if [[ -f "$hook" && "$hook" != *.sample ]]; then
      echo "Refusing to hide existing default hooks; reconcile custom hooks first." >&2
      exit 1
    fi
  done
fi
for hook in .githooks/*; do
  case "${hook##*/}" in
    pre-push|reference-transaction|branch-reason-pre-push) ;;
    *) echo "Refusing to hide an unknown checkout hook." >&2; exit 1 ;;
  esac
done
bootstrap_python="$(./scripts/resolve_bootstrap_python.sh)"
mkdir -p "$installed_hooks"
chmod +x .githooks/pre-push
install -m 755 .githooks/reference-transaction "$installed_hooks/reference-transaction"
install -m 755 .githooks/branch-reason-pre-push "$installed_hooks/pre-push"
install -m 755 .githooks/pre-push "$installed_hooks/content-pre-push"
install -m 644 tools/governance/verify_outgoing.py "$installed_hooks/verify_outgoing.py"
install -m 644 tools/governance/check_branch_reasons.py "$installed_hooks/check_branch_reasons.py"
printf 'BRANCH_REASON_PYTHON=%q\n' "$bootstrap_python" > "$installed_hooks/runtime.sh"
chmod 600 "$installed_hooks/runtime.sh"
git config --local core.hooksPath "$installed_hooks"

echo "Installed shared branch-creation and pre-push guards."
echo "Outgoing checks use the installed guard and the matching checkout's verifier."

