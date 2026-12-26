"""Export a reproducible snapshot of production sets and native benchmark evidence."""

import argparse
import hashlib
import json
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path[:0] = [str(ROOT / "python"), str(ROOT / "bench")]

import compare_sets
import tet4d_pieces
from tet4d_pieces._config import piece_sets
from tet4d_pieces._shapes import embed_cells


def reachable(config, shapes):
    selected = {k: v for k, v in shapes.items() if "list" in config["sets"][k]}
    poses = {}
    with tempfile.TemporaryDirectory() as tmp:
        binary = compare_sets.build(Path(tmp))
        for key in ("compact", "standard"):
            board = dict(config["boards"][key], max_cells=1)
            board["tuning"] = dict(board["tuning"], rounds=0)
            rows = compare_sets.play(
                binary, config, board, config["players"]["expert"], selected, 1
            )
            poses[key] = {
                k: [p["reachable"] for p in row["pieces"]] for k, row in rows.items()
            }
    return poses


def export(output):
    def git(*args):
        return subprocess.check_output(["git", *args], cwd=ROOT, text=True).strip()

    if git("status", "--porcelain", "--", ".", "../native/tet4d_core"):
        raise SystemExit("Commit piece and native changes before exporting")
    revision = git("rev-parse", "HEAD")
    config = json.loads(compare_sets.CONFIG.read_text())
    shapes = compare_sets.load_sets(config)
    lists = piece_sets()
    records = {
        key: [
            {"name": p.name, "blocks": embed_cells(p.cells, 4), "color_id": p.color_id}
            for p in group
        ]
        for key, group in lists.items()
        if key.startswith(("pieces_3d", "pieces_4d"))
    }
    sets = {}
    for key, shape in shapes.items():
        name = config["sets"][key].get("list")
        colours = (
            [p.color_id for p in lists[name]]
            if name
            else [i % 8 + 1 for i in range(len(shape))]
        )
        sets[key] = {
            "label": tet4d_pieces.piece_set_label(key),
            "pieces": [
                {"name": n, "blocks": c, "color_id": i}
                for (n, c), i in zip(shape.items(), colours, strict=True)
            ],
        }
    results = json.loads(compare_sets.RESULTS.read_text())
    bench = {
        k: [{"id": name, **v} for name, v in config[k].items()]
        for k in ("boards", "players")
    }
    bench.update(
        results=results["results"],
        games=results["games"],
        poses=reachable(config, shapes),
    )
    output.mkdir(parents=True, exist_ok=True)
    hashes = {}
    for filename, value in (
        ("production_sets.json", {"lists": records, "sets": sets}),
        ("benchmark_results.json", bench),
    ):
        content = (json.dumps(value, separators=(",", ":")) + "\n").encode()
        (output / filename).write_bytes(content)
        hashes[filename] = hashlib.sha256(content).hexdigest()
    provenance = {
        "schema": "tet4d.learning.v1",
        "source_commit": revision,
        "module_version": tet4d_pieces.__version__,
        "sha256": hashes,
    }
    (output / "provenance.json").write_text(json.dumps(provenance, indent=2) + "\n")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    export(parser.parse_args().output)
