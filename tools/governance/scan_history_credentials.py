"""Scan source, Git blobs and macOS history exports. Never report matched data."""

import argparse
import os
import re
import subprocess
from pathlib import Path

RULES = {
    b"sb_secret_": rb"sb_secret_[\w-]{16,}",
    b"sbp_": rb"sbp_[\w-]{20,}",
    b"eyJ": rb"eyJ[\w-]{10,}\.[\w-]{12,}\.[\w-]{12,}",
    b"postgres": rb"postgres(?:ql)?://[^\s:@/]{1,80}:[^\s@/]{4,128}@",
    b"Bearer ": rb"Bearer [\w.-]{24,}",
    b"-----BEGIN": rb"-----BEGIN (?:[A-Z]+ )*PRIVATE KEY-----\s+[A-Za-z0-9+/=\s]{64,}",
    b"gh": rb"(?:github_pat_|gh[pousr]_)[\w-]{20,}",
    b"refresh_token": rb"""refresh_token["']?\s*[:=]\s*["'][\w.-]{12,}["']""",
}
PATTERNS = [(prefix, re.compile(rule)) for prefix, rule in RULES.items()]


def sensitive(data):
    return any(prefix in data and regex.search(data) for prefix, regex in PATTERNS)


def scan_file(path):
    if path.name == "tet4d-public.txt":
        return not re.fullmatch(
            rb"sb_publishable_[\w-]{20,}", path.read_bytes().strip()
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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--history", action="store_true")
    parser.add_argument("--bundle", type=Path)
    args = parser.parse_args()
    if args.history:
        return int(bool(scan_history()))
    if args.bundle:
        bundles = [args.bundle]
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
    print("History credential scan passed. Packages scanned", len(bundles))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
