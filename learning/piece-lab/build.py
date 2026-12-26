"""Build the offline Piece Lab from a verified production snapshot."""
import argparse
import hashlib
import itertools
import json
from pathlib import Path

LAB = Path(__file__).resolve().parent
DATA = LAB / "data"


def snapshot(name):
    meta = json.loads((DATA / "provenance.json").read_text())
    content = (DATA / name).read_bytes()
    if meta["schema"] != "tet4d.learning.v1" or hashlib.sha256(content).hexdigest() != meta["sha256"][name]:
        raise ValueError(f"Incompatible or damaged snapshot: {name}")
    return json.loads(content)


DIMENSION = 4
OUTPUT = LAB / "index.html"
SCRIPTS = (
    "geometry",
    "axes",
    "set_facts",
    "app",
    "bot",
    "sets",
    "lesson_scenes",
    "lesson_guides",
    "lesson_experiments",
    "lessons",
)
# Lists whose names label catalogue shapes, most useful name first.
NAMED_LISTS = (
    "pieces_4d_balanced",
    "pieces_4d_five_cell",
    "pieces_4d_5",
    "pieces_4d_6",
    "pieces_4d_7",
    "pieces_3d",
)
# The game's piece colours by color_id: TRACE_COLOR_PALETTE in replay_visuals.gd.
COLOURS = (
    (199, 199, 199),
    (0, 255, 255),
    (255, 255, 0),
    (161, 0, 240),
    (0, 255, 0),
    (255, 0, 0),
    (0, 0, 255),
    (255, 166, 0),
    (82, 235, 166),
)
Cells = tuple[tuple[int, ...], ...]


def _settled(cells) -> Cells:
    low = [min(axis) for axis in zip(*cells)]
    return tuple(sorted(tuple(v - m for v, m in zip(cell, low)) for cell in cells))


def _rotations() -> list[tuple[tuple[int, ...], tuple[int, ...]]]:
    found = []
    for order in itertools.permutations(range(DIMENSION)):
        swaps = sum(a > b for a, b in itertools.combinations(order, 2))
        for signs in itertools.product((1, -1), repeat=DIMENSION):
            if (swaps + signs.count(-1)) % 2 == 0:
                found.append((order, signs))
    return found


ROTATIONS = _rotations()


def canonical(cells) -> Cells:
    """The smallest of the shape's 192 turned forms; equal shapes agree on it."""
    return min(
        _settled([tuple(s * cell[a] for a, s in zip(order, signs)) for cell in cells])
        for order, signs in ROTATIONS
    )


def _span(cells) -> int:
    return sum(len(set(axis)) > 1 for axis in zip(*cells))


def load_catalogue() -> list[dict]:
    source = LAB / "data" / "catalogue.json"
    pieces = json.loads(source.read_text(encoding="utf-8"))["pieces"]
    ids = {tuple(map(tuple, p["cells"])): p["id"] for p in pieces}
    names: dict[str, list[str]] = {}
    lists = snapshot("production_sets.json")["lists"]
    for key in NAMED_LISTS:
        for record in lists[key]:
            shape = ids.get(canonical(record["blocks"]))
            if shape and record["name"] not in names.setdefault(shape, []):
                names[shape].append(record["name"])
    return [
        {**p, "span": _span(p["cells"]), "catalogue_names": names.get(p["id"], [])}
        for p in pieces
    ]


def game_data(catalogue: list[dict]) -> dict:
    source = snapshot("production_sets.json")["sets"]
    ids = {tuple(map(tuple, p["cells"])): p["id"] for p in catalogue}
    entries = json.loads((DATA / "sets.json").read_text())["sets"]
    sets = []
    for entry in entries:
        raw = source[entry["id"]]
        pieces = [{"id": ids.get(canonical(p["blocks"])), **p} for p in raw["pieces"]]
        sets.append({"label": raw["label"], **entry, "pieces": pieces})
    bench = snapshot("benchmark_results.json")
    del bench["poses"]
    return {"colours": COLOURS, "sets": sets, "bench": bench}


def _script_json(value: object) -> str:
    return json.dumps(value, separators=(",", ":"), ensure_ascii=False).replace(
        "</", "<\\/"
    )


def data_script() -> str:
    catalogue = load_catalogue()
    return (
        f"const catalogue={_script_json(catalogue)};\n"
        # The lessons count and compare only shapes that span all four axes.
        "const pieces=catalogue.filter(p=>p.span===4);\n"
        f"const GAME_DATA={_script_json(game_data(catalogue))};\n"
    )


def render() -> str:
    def read(name: str) -> str:
        return (LAB / "src" / name).read_text(encoding="utf-8")

    scripts = [data_script(), *(read(f"{name}.js") for name in SCRIPTS)]
    return (
        '<!doctype html>\n<html lang="en">\n<head>\n<meta charset="utf-8">\n'
        '<meta name="viewport" content="width=device-width,initial-scale=1">\n'
        "<title>Tet4D Piece Lab</title>\n"
        f"<style>\n{read('style.css')}</style>\n</head>\n<body>\n{read('body.html')}"
        + "".join(f"<script>\n{script}</script>\n" for script in scripts)
        + "</body>\n</html>\n"
    )


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output", type=Path, default=OUTPUT)
    args = parser.parse_args(argv)
    args.output.parent.mkdir(parents=True, exist_ok=True)
    args.output.write_text(render(), encoding="utf-8")
    print(args.output)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
