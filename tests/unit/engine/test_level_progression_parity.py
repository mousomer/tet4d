"""Keep the shared native/Godot parity corpus tied to the Python oracle."""

import json
from pathlib import Path

from tet4d.engine.gameplay.leveling import compute_speed_level


def test_native_level_progression_corpus_matches_reference():
    root = Path(__file__).resolve().parents[3]
    corpus = json.loads(
        (root / "godot/Tet4D.Godot/tests/fixtures/level_progression.json").read_text()
    )
    assert len(corpus["cases"]) >= 14
    for case in corpus["cases"]:
        assert compute_speed_level(**case["inputs"]) == case["expected"]
