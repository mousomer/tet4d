"""Offline branch-note guard, also copied into Git's shared hook directory."""

from __future__ import annotations

import argparse
import re
import subprocess
import sys
import unicodedata
from collections.abc import Sequence

FIELDS = ("Branch", "Base/target", "Scope", "Why separate", "Completion/removal")
OID = re.compile(r"(?:[0-9a-f]{40}|[0-9a-f]{64})\Z")


class NoteError(ValueError):
    """An incomplete note or an unavailable local Git context."""


def git(*args: str, missing_ok: bool = False) -> str:
    result = subprocess.run(["git", *args], capture_output=True, text=True, check=False)
    if result.returncode and not (missing_ok and result.returncode == 1):
        raise NoteError(f"Git {args[0]} failed")
    return result.stdout


def parse_note(branch: str, text: str) -> dict[str, str]:
    values: dict[str, str] = {}
    for line in text.splitlines():
        if not line.strip():
            continue
        key, separator, value = line.partition(":")
        if not separator or key not in FIELDS or key in values:
            raise NoteError(f"{branch}: use each required labelled field once")
        values[key] = value.strip()
    missing = [field for field in FIELDS if not values.get(field)]
    if missing:
        raise NoteError(f"{branch}: missing note fields: {', '.join(missing)}")
    if values["Branch"] != branch:
        raise NoteError(f"{branch}: Branch field does not match the branch name")
    if not normalize(values["Scope"]) or not normalize(values["Why separate"]):
        raise NoteError(
            f"{branch}: Scope and Why separate need words, not just punctuation"
        )
    return values


def read_note(branch: str) -> dict[str, str]:
    raw = git(
        "config",
        "--local",
        "--null",
        "--get-all",
        f"branch.{branch}.description",
        missing_ok=True,
    )
    entries = raw.rstrip("\0").split("\0") if raw else []
    if not entries:
        raise NoteError(f"{branch}: missing branch reason note")
    if len(entries) != 1:
        raise NoteError(f"{branch}: multiple branch descriptions are ambiguous")
    return parse_note(branch, entries[0])


def normalize(text: str) -> str:
    text = unicodedata.normalize("NFKC", text).casefold()
    return " ".join("".join(c if c.isalnum() else " " for c in text).split())


def purpose(note: dict[str, str]) -> tuple[str, str]:
    return normalize(note["Scope"]), normalize(note["Why separate"])


def local_branches() -> list[str]:
    return git(
        "for-each-ref", "--format=%(refname:strip=2)", "refs/heads/"
    ).splitlines()


def validate(branches: list[str], retiring: Sequence[str] = ()) -> list[str]:
    targets = set(branches)
    notes: dict[str, dict[str, str]] = {}
    errors: list[str] = []
    for branch in sorted((set(local_branches()) - set(retiring)) | targets):
        try:
            notes[branch] = read_note(branch)
        except NoteError as error:
            if branch in targets:
                errors.append(str(error))
            else:
                print(
                    f"branch-reasons: warning: {branch} has an incomplete note; duplicate coverage is partial",
                    file=sys.stderr,
                )
    seen: set[tuple[str, str]] = set()
    for branch in sorted(targets & notes.keys()):
        for other in sorted(notes):
            pair = tuple(sorted((branch, other)))
            if (
                other != branch
                and pair not in seen
                and purpose(notes[branch]) == purpose(notes[other])
            ):
                errors.append(
                    f"{branch}: duplicate purpose with {other}; reuse that branch or explain distinct isolation in Scope/Why separate"
                )
                seen.add(pair)
    return errors


def push_branches(text: str) -> list[str]:
    branches: set[str] = set()
    for line in text.splitlines():
        if not line.strip():
            continue
        parts = line.split()
        if (
            len(parts) != 4
            or not OID.fullmatch(parts[1])
            or not OID.fullmatch(parts[3])
        ):
            raise NoteError("malformed pre-push ref update")
        source, sha, destination, _old = parts
        if set(sha) == {"0"} or not destination.startswith("refs/heads/"):
            continue
        branches.add(destination.removeprefix("refs/heads/"))
        if source == "HEAD":
            source = git("symbolic-ref", "--quiet", "HEAD", missing_ok=True).strip()
        if source.startswith("refs/heads/"):
            branches.add(source.removeprefix("refs/heads/"))
    return sorted(branches)


def copy_or_rename(source: str, destination: str, rename: bool) -> list[str]:
    errors = validate([destination], [source] if rename else [])
    if errors:
        return errors
    # These Git paths can bypass creation hooks and migrate the old description.
    # Validate first, then restore only the intended destination description.
    description = git(
        "config", "--local", "--get", f"branch.{destination}.description"
    ).rstrip("\n")
    git("branch", "-m" if rename else "-c", source, destination)
    git(
        "config",
        "--local",
        "--replace-all",
        f"branch.{destination}.description",
        description,
    )
    return []


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    selection = parser.add_mutually_exclusive_group(required=True)
    selection.add_argument("--branch", nargs="+")
    selection.add_argument("--pre-push", action="store_true")
    selection.add_argument("--all", action="store_true")
    selection.add_argument("--copy", nargs=2, metavar=("SOURCE", "DESTINATION"))
    selection.add_argument("--rename", nargs=2, metavar=("SOURCE", "DESTINATION"))
    parser.add_argument("--retiring", nargs="*", default=[])
    args = parser.parse_args(argv)
    try:
        operation = args.copy or args.rename
        if operation:
            errors = copy_or_rename(*operation, rename=bool(args.rename))
        else:
            branches = args.branch or (
                local_branches() if args.all else push_branches(sys.stdin.read())
            )
            errors = validate(branches, args.retiring) if branches else []
    except NoteError as error:
        errors = [str(error)]
    for error in errors:
        print(f"branch-reasons: {error}", file=sys.stderr)
    if errors:
        print(
            "branch-reasons: set branch.<name>.description with Branch, Base/target, Scope, Why separate and Completion/removal fields; retain a durable PR/task copy",
            file=sys.stderr,
        )
    return 1 if errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
