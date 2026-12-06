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


def _resolve(value, max_int_token):
    # The machine's largest integer cannot travel as a JSON number; the corpus
    # names it with a token and each reader substitutes its own platform limit.
    return sys.maxsize if value == max_int_token else value


def test_native_level_progression_corpus_matches_reference():
    corpus = _load_corpus()
    token = corpus["max_int_token"]
    assert len(corpus["cases"]) >= 14
    for case in corpus["cases"]:
        inputs = {key: _resolve(value, token) for key, value in case["inputs"].items()}
        assert compute_speed_level(**inputs) == _resolve(case["expected"], token)


def test_corpus_integers_survive_binary64_decoding():
    corpus = _load_corpus()
    token = corpus["max_int_token"]
    assert any(token in case["inputs"].values() for case in corpus["cases"])
    for case in corpus["cases"]:
        for value in [*case["inputs"].values(), case["expected"]]:
            if value == token or isinstance(value, bool):
                continue
            assert isinstance(value, int)
            assert abs(value) <= sys.maxsize
            # Godot decodes JSON numbers as floats: anything that does not
            # round-trip would reach the native API as a different integer.
            assert int(float(value)) == value
