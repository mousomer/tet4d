"""Score 4D piece sets by letting a bot play them, and record the results.

Reads ``sets.json`` (boards, player models and the sets to compare), builds
``playout.cpp`` with the system C++ compiler and writes ``results.json``. The
scores compare sets with each other; they do not predict a person's score.

    "$PYTHON_BIN" pieces/bench/compare_sets.py                 # every board
    "$PYTHON_BIN" pieces/bench/compare_sets.py --board standard --games 20
"""

from __future__ import annotations

import argparse
import json
import os
import shutil
import statistics
import subprocess
import sys
import tempfile
from pathlib import Path

BENCH = Path(__file__).resolve().parent
sys.path.insert(0, str(BENCH.parent / "python"))

from tet4d_pieces._config import piece_sets
from tet4d_pieces._shapes import embed_cells

CONFIG = BENCH / "sets.json"
RESULTS = BENCH / "results.json"
DIMENSION = 4
COMPILER_CANDIDATES = ("clang++", "c++", "g++")
Cells = tuple[tuple[int, ...], ...]


def load_sets(config: dict) -> dict[str, dict[str, Cells]]:
    """Resolve every benchmarked set to named 4D shapes, in its spawn pose."""
    lists = {
        key: {r.name: tuple(embed_cells(r.cells, DIMENSION)) for r in records}
        for key, records in piece_sets().items()
    }
    named: dict[str, Cells] = {
        name: tuple(tuple(cell) for cell in cells)
        for name, cells in config["shapes"].items()
    }
    named |= lists["pieces_4d_five_cell"] | lists["pieces_4d_balanced"]
    return {
        set_id: (
            lists[entry["list"]]
            if "list" in entry
            else {name: named[name] for name in entry["pieces"]}
        )
        for set_id, entry in config["sets"].items()
    }


def build(directory: Path) -> Path:
    compiler = os.environ.get("CXX") or next(
        (found for name in COMPILER_CANDIDATES if (found := shutil.which(name))), None
    )
    if compiler is None:
        raise SystemExit("no C++ compiler: install clang++ or g++, or set CXX")
    binary = directory / "playout"
    source = str(BENCH / "playout.cpp")
    flags = ["-std=c++17", "-O3", "-Wall", "-Wextra", "-pthread"]
    subprocess.run([compiler, *flags, source, "-o", str(binary)], check=True)
    return binary


def play(
    binary: Path, config: dict, board: dict, player: dict, sets: dict, games: int
) -> dict[str, dict]:
    tuning = board["tuning"]
    lines = [
        " ".join(
            str(value)
            for value in (
                *board["dims"],
                config["seed"],
                games,
                board["max_cells"],
                player["max_turns"],
                player["attention"],
                tuning["rounds"],
                tuning["population"],
                tuning["games"],
                len(sets),
            )
        )
    ]
    for set_id, pieces in sets.items():
        lines.append(f"{set_id} {len(pieces)}")
        for cells in pieces.values():
            flat = " ".join(str(value) for cell in cells for value in cell)
            lines.append(f"{len(cells)} {flat}")
    output = subprocess.run(
        [str(binary)],
        input="\n".join(lines),
        capture_output=True,
        text=True,
        check=True,
    ).stdout
    return {row["set"]: row for row in map(json.loads, output.splitlines())}


def summary(row: dict, max_cells: int) -> dict[str, float]:
    cleared = [game[2] / max_cells for game in row["games"]]
    spread = statistics.stdev(cleared) if len(cleared) > 1 else 0.0
    return {
        "cleared": round(statistics.mean(cleared), 3),
        "standard_error": round(spread / len(cleared) ** 0.5, 3),
        "survived": round(statistics.mean(game[6] for game in row["games"]), 3),
        "median_pieces": statistics.median(game[0] for game in row["games"]),
        "holes": round(statistics.mean(game[4] for game in row["games"]), 1),
    }


def main(argv: list[str] | None = None) -> int:
    config = json.loads(CONFIG.read_text(encoding="utf-8"))
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--board", action="append", choices=config["boards"])
    parser.add_argument("--games", type=int, default=config["games"])
    parser.add_argument(
        "--output", type=Path, help="default: results.json, full runs only"
    )
    args = parser.parse_args(argv)
    boards = args.board or list(config["boards"])
    full = boards == list(config["boards"]) and args.games == config["games"]
    output = args.output or (RESULTS if full else None)

    sets = load_sets(config)
    results: dict[str, dict] = {}
    with tempfile.TemporaryDirectory() as scratch:
        binary = build(Path(scratch))
        for board_id in boards:
            board = config["boards"][board_id]
            for player_id, player in config["players"].items():
                rows = play(binary, config, board, player, sets, args.games)
                print(f"\n{board_id} / {player_id}")
                for set_id, row in rows.items():
                    score = summary(row, board["max_cells"])
                    results.setdefault(set_id, {}).setdefault(board_id, {})[
                        player_id
                    ] = score
                    print(
                        f"  {set_id:<20} cleared {score['cleared']:.3f}"
                        f" ±{score['standard_error']:.3f}"
                        f"  finished {score['survived']:.2f}"
                        f"  holes {score['holes']:.1f}",
                        flush=True,
                    )
    if output:
        payload = {"version": 1, "games": args.games, "results": results}
        output.write_text(json.dumps(payload, indent=1) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
