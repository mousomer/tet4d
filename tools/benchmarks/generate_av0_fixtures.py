"""Generate AV0 oracle inputs without changing gameplay/golden trace schemas."""

from __future__ import annotations

import argparse
import hashlib
import itertools
import json
from pathlib import Path

from tet4d.engine.core.model.board import BoardND

ROOT = Path(__file__).resolve().parents[2]
CONFIG = ROOT / "godot/Tet4D.Godot/tests/fixtures/av0/baseline_config.json"


def encoded(value: object) -> bytes:
    return (json.dumps(value, sort_keys=True, indent=2) + "\n").encode()


def receipt_cases(config: dict) -> list[dict]:
    """Use unique temporary tokens to follow the owning oracle's survivors.

    Tokens are only oracle bookkeeping, not new gameplay IDs or color rules.
    These exercise board-clear primitives, not legal piece placement/session events.
    """
    cases = []
    for rank, shape in config["reference_shapes"].items():
        dimension = int(rank)
        coordinates = list(itertools.product(*(range(v) for v in shape)))
        for levels in config["clear_levels"]:
            source = {p for p in coordinates if p[1] in levels}
            for y in config["survivors_y"]:
                point = (0, y, *([0] * (dimension - 2)))
                source.add(point)
            # Explicit just-locked subset; it may be disconnected because this
            # is a clearing-primitive fixture, never a claim of a legal piece.
            inserted = {max(p for p in source if p[1] == y) for y in levels}
            ordered = sorted(source)
            tokens = {p: index + 1 for index, p in enumerate(ordered)}
            colors = {
                p: token % config["fixture_color_cycle"] + 1
                for p, token in tokens.items()
            }
            board = BoardND(tuple(shape), dict(tokens))
            count = board.clear_planes(1)
            destination = {token: p for p, token in board.cells.items()}
            removed = sorted(p for p, _ in board.last_cleared_cells)
            cases.append(
                {
                    "id": f"clear_{rank}d_" + ("_".join(map(str, levels)) or "none"),
                    "dimension": dimension,
                    "shape": shape,
                    "gravity_axis": 1,
                    "source_kind": "post_lock_board_primitive",
                    "pre_lock_cells": [
                        {"position": list(p), "color_id": colors[p]}
                        for p in ordered
                        if p not in inserted
                    ],
                    "just_locked_cells": [
                        {"position": list(p), "color_id": colors[p]}
                        for p in sorted(inserted)
                    ],
                    "expected": {
                        "layers": board.last_cleared_levels,
                        "count": count,
                        "cleared_cells": [
                            {"position": list(p), "color_id": colors[p]}
                            for p in removed
                        ],
                        "survivors": [
                            {
                                "source": list(p),
                                "destination": list(destination[tokens[p]]),
                                "color_id": colors[p],
                            }
                            for p in ordered
                            if tokens[p] in destination
                        ],
                    },
                }
            )
    return cases


def performance_boards(config: dict) -> list[dict]:
    contract = json.loads(
        (ROOT / "contracts/board_extent_contract_v1.json").read_text()
    )
    boards = []
    for mode in contract["modes"]:
        rank = mode["rank"]
        for kind, shape, dense in [
            ("default_dense", mode["canonical_default_shape"], True),
            ("maximum_dense", mode["axis_maxima"], True),
            ("extreme_dense", config["extreme_shapes"][str(rank)], True),
            ("maximum_sparse", mode["axis_maxima"], False),
        ]:
            cells = []
            for index, point in enumerate(
                itertools.product(*(range(v) for v in shape))
            ):
                # Explicit render load, not a reachable gameplay state or native fixture.
                selected = (
                    index % config["dense_modulus"] != 0
                    if dense
                    else index % config["sparse_modulus"] == 0
                )
                if selected:
                    cells.append(
                        {
                            "position": list(point),
                            "color_id": index % config["colors"] + 1,
                        }
                    )
            boards.append(
                {
                    "id": f"{rank}d_{kind}",
                    "dimension": rank,
                    "shape": shape,
                    "fixture_kind": "synthetic_render_load_not_gameplay",
                    "locked_cells": cells,
                }
            )
    return boards


def generate(destination: Path) -> dict:
    config = json.loads(CONFIG.read_text())
    destination.mkdir(parents=True, exist_ok=True)
    payloads = {
        "clear_receipts.json": {
            "contract_version": 1,
            "oracle": "BoardND.clear_planes",
            "cases": receipt_cases(config),
        },
        "performance_boards.json": {"boards": performance_boards(config)},
    }
    digests = {}
    for name, value in payloads.items():
        data = encoded(value)
        (destination / name).write_bytes(data)
        digests[name] = hashlib.sha256(data).hexdigest()
    manifest = {
        "schema_version": 1,
        "config_sha256": hashlib.sha256(CONFIG.read_bytes()).hexdigest(),
        "files": digests,
    }
    (destination / "manifest.json").write_bytes(encoded(manifest))
    return manifest


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    args = parser.parse_args()
    print(json.dumps(generate(args.output), indent=2))
