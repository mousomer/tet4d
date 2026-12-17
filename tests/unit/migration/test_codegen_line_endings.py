"""Native codegen source digests must not depend on checkout line endings.

Windows runners check text out with CRLF (core.autocrlf); the native build
runs each generator's --check there, so a raw-byte digest would go stale.
"""

import importlib.util
from pathlib import Path

import pytest

ROOT = Path(__file__).resolve().parents[3]
GENERATORS = [
    "tools/codegen/generate_cleanup_scoring_defaults.py",
]
# pieces/tools/generate.py has the same check in pieces/tests/test_generate.py.


def _load(relative_path):
    path = ROOT / relative_path
    spec = importlib.util.spec_from_file_location(path.stem, path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


@pytest.mark.parametrize("relative_path", GENERATORS)
def test_crlf_checkout_renders_the_committed_header(
    relative_path, tmp_path, monkeypatch
):
    generator = _load(relative_path)
    lf_bytes = generator.SOURCE.read_bytes().replace(b"\r\n", b"\n")
    crlf_source = tmp_path / generator.SOURCE.name
    crlf_source.write_bytes(lf_bytes.replace(b"\n", b"\r\n"))
    monkeypatch.setattr(generator, "SOURCE", crlf_source)
    assert generator.render() == generator.OUTPUT.read_text()
