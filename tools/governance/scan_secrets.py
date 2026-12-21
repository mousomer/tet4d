from __future__ import annotations

import argparse
import json
import os
import re
import subprocess
from dataclasses import dataclass
from fnmatch import fnmatch
from pathlib import Path
from typing import Any

PROJECT_ROOT = Path(__file__).resolve().parents[2]
CONFIG_PATH = (
    PROJECT_ROOT / "config" / "project" / "policy" / "manifests" / "secret_scan.json"
)
# Reporting is bounded so a wide leak cannot flood CI logs. Findings never carry
# matched bytes: only pattern id, repo-relative path, and line are retained.
MAX_REPORTED_FINDINGS = 50


@dataclass(frozen=True)
class SecretPattern:
    pattern_id: str
    regex: re.Pattern[str]


@dataclass(frozen=True)
class AllowlistRule:
    path_glob: str
    pattern_ids: tuple[str, ...]
    contains: str | None


@dataclass(frozen=True)
class Finding:
    pattern_id: str
    rel_path: str
    line_no: int


def _load_json(path: Path) -> dict[str, Any]:
    try:
        raw = path.read_text(encoding="utf-8")
    except OSError as exc:
        raise SystemExit(f"Failed reading {path}: {exc}") from exc
    try:
        payload = json.loads(raw)
    except json.JSONDecodeError as exc:
        raise SystemExit(f"Invalid JSON in {path}: {exc}") from exc
    if not isinstance(payload, dict):
        raise SystemExit(f"{path} must contain a top-level JSON object")
    return payload


def _string_list(value: object, *, field: str) -> list[str]:
    if not isinstance(value, list) or any(not isinstance(item, str) for item in value):
        raise SystemExit(f"{field} must be a list[str]")
    return list(value)


def _compile_patterns(payload: dict[str, Any]) -> list[SecretPattern]:
    raw_patterns = payload.get("patterns")
    if not isinstance(raw_patterns, list) or not raw_patterns:
        raise SystemExit("patterns must be a non-empty list")
    compiled: list[SecretPattern] = []
    for idx, entry in enumerate(raw_patterns, start=1):
        if not isinstance(entry, dict):
            raise SystemExit(f"patterns[{idx}] must be an object")
        pattern_id = entry.get("id")
        regex_text = entry.get("regex")
        if not isinstance(pattern_id, str) or not pattern_id.strip():
            raise SystemExit(f"patterns[{idx}].id must be a non-empty string")
        if not isinstance(regex_text, str) or not regex_text.strip():
            raise SystemExit(f"patterns[{idx}].regex must be a non-empty string")
        try:
            regex = re.compile(regex_text)
        except re.error as exc:
            raise SystemExit(
                f"Invalid regex for patterns[{idx}] ({pattern_id}): {exc}"
            ) from exc
        compiled.append(SecretPattern(pattern_id.strip(), regex))
    return compiled


def _compile_allowlist(payload: dict[str, Any]) -> list[AllowlistRule]:
    raw_rules = payload.get("allowlist", [])
    if not isinstance(raw_rules, list):
        raise SystemExit("allowlist must be a list")
    rules: list[AllowlistRule] = []
    for idx, entry in enumerate(raw_rules, start=1):
        if not isinstance(entry, dict):
            raise SystemExit(f"allowlist[{idx}] must be an object")
        path_glob = entry.get("path_glob", "*")
        if not isinstance(path_glob, str) or not path_glob:
            raise SystemExit(f"allowlist[{idx}].path_glob must be a non-empty string")
        raw_ids = entry.get("pattern_ids", [])
        if not isinstance(raw_ids, list) or any(
            not isinstance(item, str) for item in raw_ids
        ):
            raise SystemExit(f"allowlist[{idx}].pattern_ids must be a list[str]")
        contains = entry.get("contains")
        if contains is not None and (not isinstance(contains, str) or not contains):
            raise SystemExit(
                f"allowlist[{idx}].contains must be a non-empty string when set"
            )
        rules.append(
            AllowlistRule(
                path_glob=path_glob,
                pattern_ids=tuple(raw_ids),
                contains=contains,
            )
        )
    return rules


def _is_binary(path: Path) -> bool:
    try:
        with path.open("rb") as stream:
            sample = stream.read(2048)
    except OSError:
        return True
    return b"\0" in sample


def _iter_candidate_files(
    *,
    scan_roots: list[str],
    exclude_dirs: set[str],
    exclude_globs: list[str],
    max_file_bytes: int,
) -> list[tuple[str, Path]]:
    candidates: list[tuple[str, Path]] = []
    for root_rel in scan_roots:
        root = (PROJECT_ROOT / root_rel).resolve()
        project_root = PROJECT_ROOT.resolve()
        if root != project_root and project_root not in root.parents:
            continue
        root_rel = _relative_path_in_project(root, project_root)
        if root_rel is not None and _under_excluded_dir(root_rel, exclude_dirs):
            continue
        # Filtering after rglob still enumerates every ignored build/state file.
        # Prune the declared exclusions before descent; retain the same file rules.
        for directory, children, names in os.walk(root, followlinks=False):
            directory_rel = _relative_path_in_project(Path(directory), project_root)
            children[:] = sorted(
                name
                for name in children
                if not _is_excluded_dir(
                    name if directory_rel in (None, ".") else f"{directory_rel}/{name}",
                    exclude_dirs,
                )
            )
            for name in sorted(names):
                path = Path(directory) / name
                rel = _relative_path_in_project(path, project_root)
                if rel is None or _should_skip_candidate(
                    path,
                    rel,
                    exclude_dirs=exclude_dirs,
                    exclude_globs=exclude_globs,
                    max_file_bytes=max_file_bytes,
                ):
                    continue
                candidates.append((rel, path))
    return candidates


def _relative_path_in_project(path: Path, project_root: Path) -> str | None:
    try:
        return path.relative_to(project_root).as_posix()
    except ValueError:
        return None


def _is_excluded_dir(rel_dir: str, exclude_dirs: set[str]) -> bool:
    # A bare name excludes that directory at any depth; an entry containing "/"
    # excludes exactly that repo-relative directory.
    return rel_dir in exclude_dirs or rel_dir.rsplit("/", 1)[-1] in exclude_dirs


def _under_excluded_dir(rel_dir: str, exclude_dirs: set[str]) -> bool:
    parts = [part for part in rel_dir.split("/") if part not in ("", ".")]
    return any(
        _is_excluded_dir("/".join(parts[: index + 1]), exclude_dirs)
        for index in range(len(parts))
    )


def _should_skip_candidate(
    path: Path,
    rel: str,
    *,
    exclude_dirs: set[str],
    exclude_globs: list[str],
    max_file_bytes: int,
) -> bool:
    if _under_excluded_dir(rel.rsplit("/", 1)[0] if "/" in rel else "", exclude_dirs):
        return True
    if any(fnmatch(rel, pattern) for pattern in exclude_globs):
        return True
    try:
        size = path.stat().st_size
    except OSError:
        return True
    if size > max_file_bytes:
        return True
    return _is_binary(path)


def _allowlisted(
    *,
    rel_path: str,
    pattern_id: str,
    token: str,
    rules: list[AllowlistRule],
) -> bool:
    for rule in rules:
        if not fnmatch(rel_path, rule.path_glob):
            continue
        if rule.pattern_ids and pattern_id not in rule.pattern_ids:
            continue
        if rule.contains is not None and rule.contains not in token:
            continue
        return True
    return False


def run_scan() -> list[Finding]:
    payload = _load_json(CONFIG_PATH)
    scan_roots = _string_list(payload.get("scan_roots", ["."]), field="scan_roots")
    exclude_dirs = set(
        _string_list(payload.get("exclude_dirs", []), field="exclude_dirs")
    )
    exclude_globs = _string_list(
        payload.get("exclude_globs", []), field="exclude_globs"
    )
    max_file_bytes = payload.get("max_file_bytes", 1_048_576)
    if (
        isinstance(max_file_bytes, bool)
        or not isinstance(max_file_bytes, int)
        or max_file_bytes <= 0
    ):
        raise SystemExit("max_file_bytes must be a positive integer")

    patterns = _compile_patterns(payload)
    allowlist_rules = _compile_allowlist(payload)

    findings: list[Finding] = []
    for rel, path in _iter_candidate_files(
        scan_roots=scan_roots,
        exclude_dirs=exclude_dirs,
        exclude_globs=exclude_globs,
        max_file_bytes=max_file_bytes,
    ):
        try:
            text = path.read_text(encoding="utf-8")
        except UnicodeDecodeError:
            continue
        except OSError:
            continue
        for pattern in patterns:
            for match in pattern.regex.finditer(text):
                token = match.group(0)
                if _allowlisted(
                    rel_path=rel,
                    pattern_id=pattern.pattern_id,
                    token=token,
                    rules=allowlist_rules,
                ):
                    continue
                line_no = text.count("\n", 0, match.start()) + 1
                findings.append(
                    Finding(
                        pattern_id=pattern.pattern_id,
                        rel_path=rel,
                        line_no=line_no,
                    )
                )
    return findings


def format_findings(findings: list[Finding], *, limit: int | None = None) -> list[str]:
    """Render findings without any matched content; bounded to ``limit`` rows."""
    if limit is None:
        limit = MAX_REPORTED_FINDINGS
    lines = [
        f"- [{finding.pattern_id}] {finding.rel_path}:{finding.line_no}"
        for finding in findings[:limit]
    ]
    omitted = len(findings) - len(lines)
    if omitted > 0:
        lines.append(f"- ... {omitted} additional finding(s) omitted")
    return lines


# Only prefixed rules apply to unrestricted bytes. Binary engine builds
# contain PEM headers as constants, so require a body in that mode.
_POLICY = _load_json(CONFIG_PATH)
PATTERNS = [
    (item["prefix"].encode(), re.compile(item["regex"].encode()))
    for item in _POLICY["patterns"]
    if "prefix" in item
]


def sensitive(data):
    return any(prefix in data and regex.search(data) for prefix, regex in PATTERNS)


def scan_file(path):
    if path.name == "tet4d-public.txt":
        return not re.fullmatch(
            _POLICY["publishable_resource"].encode(), path.read_bytes().strip()
        )
    with path.open("rb") as stream:
        tail = b""
        for block in iter(lambda: stream.read(1024 * 1024), b""):
            data = tail + block
            if sensitive(data):
                return True
            tail = data[-2048:]
    return False


def scan_bundle(root):
    if not root.is_dir():
        raise ValueError("Missing package")
    count = 0
    for path in root.rglob("*"):
        if path.is_symlink() and not path.resolve().is_relative_to(root.resolve()):
            raise ValueError("External bundle link")
        if path.is_file():
            count += 1
            if scan_file(path):
                return True
    if not count:
        raise ValueError("Empty package")
    return False


def scan_history():
    if (
        subprocess.check_output(["git", "rev-parse", "--is-shallow-repository"]).strip()
        != b"false"
    ):
        raise ValueError("Full history required")
    objects = subprocess.check_output(
        ["git", "rev-list", "--objects", "--all", "--no-object-names"]
    )
    count = hits = 0
    with subprocess.Popen(
        ["git", "cat-file", "--batch"], stdin=subprocess.PIPE, stdout=subprocess.PIPE
    ) as proc:
        # Send one request at a time to keep both pipes bounded.
        for oid in objects.splitlines():
            proc.stdin.write(oid + b"\n")
            proc.stdin.flush()
            _, kind, size = proc.stdout.readline().split()
            data = proc.stdout.read(int(size))
            if proc.stdout.read(1) != b"\n":
                raise ValueError("Incomplete object")
            if kind in (b"blob", b"commit", b"tag"):
                count += 1
                if sensitive(data):
                    print("Credential pattern in Git object", oid.decode("ascii"))
                    hits += 1
        proc.stdin.close()
        if proc.wait():
            raise ValueError("Git read failed")
    print("Git objects scanned", count, "findings", hits)
    return hits


def scan_artifacts(custom=None):
    if custom:
        bundles = [custom]
    else:
        paths = subprocess.check_output(
            ["git", "ls-files", "-z", "--cached", "--others", "--exclude-standard"]
        )
        for name in paths.split(b"\0"):
            path = Path(os.fsdecode(name))
            if path.is_file() and not path.is_symlink() and scan_file(path):
                print("Credential pattern in source", path)
                return 1
        bundles = list(Path("state/m3").rglob("*.app"))
    for bundle in bundles:
        if scan_bundle(bundle):
            print(
                "Credential pattern or invalid public resource in package", bundle.name
            )
            return 1
    print("Binary credential scan passed. Packages scanned", len(bundles))
    return 0


def main() -> int:
    findings = run_scan()
    if not findings:
        print("Secret scan passed: no potential secret patterns detected.")
        return 0

    print("Secret scan failed: potential secret patterns detected.")
    for line in format_findings(findings):
        print(line)
    return 1


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--history", action="store_true")
    modes.add_argument("--bundle", type=Path)
    args = parser.parse_args()
    if args.history:
        raise SystemExit(int(bool(scan_history())))
    raise SystemExit((0 if args.bundle else main()) or scan_artifacts(args.bundle))
