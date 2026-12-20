from pathlib import Path

import pytest

from tools.governance.scan_history_credentials import scan_bundle, sensitive


@pytest.mark.parametrize(
    "data",
    [
        b"sb_" + b"secret_" + b"X" * 32,
        b"sbp" + b"_" + b"A" * 40,
        b"ey" + b"J" + b"B" * 28 + b"." + b"A" * 20 + b"." + b"C" * 30,
        b"postgresql" + b"://user:example@localhost/db",
        b'{"refresh_token":"' + b"X" * 20 + b'"}',
    ],
)
def test_private_patterns(data):
    assert sensitive(data)


def test_scans_export_and_chunk_boundary(tmp_path: Path, capsys):
    key = tmp_path / "tet4d-public.txt"
    key.write_bytes(b"sb_" + b"publishable_" + b"A" * 25)
    assert not scan_bundle(tmp_path)
    binary = tmp_path / "game.pck"
    binary.write_bytes(bytes(1024 * 1024 - 4) + b"sb_" + b"secret_" + b"K" * 32)
    assert scan_bundle(tmp_path)
    binary.write_bytes(b"ordinary data")
    key.write_bytes(b"invalid")
    assert scan_bundle(tmp_path)
    assert not capsys.readouterr().out
