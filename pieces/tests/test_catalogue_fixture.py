"""The Python runtime builds exactly the pieces the engine built before the move.

``fixtures/catalogue_python_v1.json`` was dumped from the engine's own
``pieces2d``/``pieces_nd`` before the module existed. A difference here is a
behaviour change: fix the code, or update the fixture in a reviewed change.
"""

from __future__ import annotations

import json
from pathlib import Path

import tet4d_pieces
from catalogue_dump import dump_python_catalogue

FIXTURE = Path(__file__).parent / "fixtures" / "catalogue_python_v1.json"


def _python_dump() -> dict[str, object]:
    # Round-trip through JSON so tuples compare equal to the fixture's lists.
    return json.loads(json.dumps(dump_python_catalogue(tet4d_pieces, tet4d_pieces)))


def test_python_catalogue_matches_pre_module_fixture():
    expected = json.loads(FIXTURE.read_text(encoding="utf-8"))
    actual = _python_dump()
    assert actual.keys() == expected.keys()
    for key in expected:
        assert actual[key] == expected[key], key


def test_module_version_is_semver():
    parts = tet4d_pieces.__version__.split(".")
    assert len(parts) == 3 and all(part.isdigit() for part in parts)
