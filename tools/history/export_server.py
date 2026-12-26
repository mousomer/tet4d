"""Export every player's results from a Tet4D backend as CSV. Requires jsonschema.

The scope is the whole database: every class, teacher and account with results.
There is no filter, and nothing in the files says who belongs to which class.

Reads the output of backend/tools/statistics.mjs from standard input. A key file
turns each player id into a code. The same key gives the same codes, so exports of
different dates can be compared. Whoever holds the key and the database can undo it.
"""

import argparse
import hashlib
import hmac
import json
import os
import re
import secrets
import sys
from pathlib import Path

if __package__ in (None, ""):
    sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from tools.history.export_history import COLUMNS, append_player, decode_text, write


def read_lines(text):
    """Accept JSON lines, or the JSON reply of a provider's query command."""
    try:
        reply = json.loads(text)
    except json.JSONDecodeError:
        reply = None
    if isinstance(reply, dict) and isinstance(reply.get("rows"), list):
        reply = reply["rows"]
    if isinstance(reply, list):
        rows = [json.loads(row["line"]) for row in reply]
    else:
        rows = [json.loads(line) for line in text.splitlines() if line.strip()]
    if not rows or rows[-1] != {"end": len(rows) - 1}:
        raise ValueError("Incomplete input")
    return rows[:-1]


def export(text, key, output):
    players = {}
    for row in read_lines(text):
        records, daily = players.setdefault(row["player"], ([], []))
        # One player has a profile of their own on every computer they use.
        doc = decode_text(row["body"], row["profile"])
        (daily if "day" in doc else records).append(doc)
    if not players:
        raise ValueError("No completed results")

    def code(value):
        return hmac.new(key, value.encode(), hashlib.sha256).hexdigest()[:24]

    rows = {name: [] for name in COLUMNS}
    for name, player in sorted((code("player:" + p), p) for p in players):
        append_player(rows, name, *players[player], lambda r: code("record:" + r))
    write(rows, output)
    return rows


def read_key(path, create):
    if create:
        with os.fdopen(
            os.open(path, os.O_WRONLY | os.O_CREAT | os.O_EXCL, 0o600), "w"
        ) as file:
            file.write(secrets.token_hex(32) + "\n")
    text = path.read_text(encoding="utf-8").strip()
    if not re.fullmatch("[0-9a-f]{64}", text):
        raise ValueError("The key file is damaged")
    return bytes.fromhex(text)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path, help="an empty directory")
    parser.add_argument("--key", type=Path, required=True, help="keep this file")
    parser.add_argument("--new-key", action="store_true", help="create the key file")
    args = parser.parse_args()
    found = export(sys.stdin.read(), read_key(args.key, args.new_key), args.output)
    names = {row[1] for table in ("games", "activities") for row in found[table]}
    names |= {row[0] for row in found["short_totals"]}
    print(f"{len(names)} players, {len(found['games'])} games")
