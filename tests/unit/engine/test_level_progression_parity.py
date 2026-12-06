"""Keep the shared native/Godot parity corpus tied to the Python oracle."""

import json
import sys
from pathlib import Path

from tet4d.engine.gameplay.leveling import compute_speed_level


def _load_corpus():
    root = Path(__file__).resolve().parents[3]
    return json.loads(
        (root / "godot/Tet4D.Godot/tests/fixtures/level_progression.json").read_text()
    )


def test_native_level_progression_corpus_matches_reference():
    corpus = _load_corpus()
    assert len(corpus["cases"]) >= 14
    for case in corpus["cases"]:
        assert compute_speed_level(**case["inputs"]) == case["expected"]


def test_corpus_integers_survive_binary64_decoding():
    corpus = _load_corpus()
    for case in corpus["cases"]:
        for value in [*case["inputs"].values(), case["expected"]]:
            if isinstance(value, bool):
                continue
            assert isinstance(value, int)
            assert abs(value) <= sys.maxsize
            # Godot decodes JSON numbers as floats: anything that does not
            # round-trip would reach the native API as a different integer.
            assert int(float(value)) == value
