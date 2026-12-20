from pathlib import Path

import pytest

from tools.governance.scan_secrets import scan_bundle, sensitive


@pytest.mark.parametrize(
    "data",
    [
        b"Bearer " + b"A" * 25,
        b"gh" + b"p_" + b"A" * 25,
        b"github_" + b"pat_" + b"A" * 25,
        b"-----BEGIN " + b"PRIVATE KEY-----\n" + b"A" * 70,
        b"sb_" + b"secret_" + b"X" * 32,
        b"sbp" + b"_" + b"A" * 40,
        b"ey" + b"J" + b"B" * 28 + b"." + b"A" * 20 + b"." + b"C" * 30,
        b"postgresql" + b"://user:example@localhost/db",
        b'{"refresh_token":"' + b"X" * 20 + b'"}',
    ],
    ids=lambda data: str(len(data)),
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


def test_removed_secret_in_disposable_history(tmp_path, monkeypatch, capsys):
    import subprocess

    from tools.governance.scan_secrets import scan_history

    monkeypatch.chdir(tmp_path)
    marker = "A" * 34
    subprocess.run(["git", "init", "-q"], check=True)
    for data in ["sb_" + "secret_" + marker, "clean"]:
        Path("test").write_text(data)
        subprocess.run(["git", "add", "test"], check=True)
        subprocess.run(
            [
                "git",
                "-c",
                "user.name=Test",
                "-c",
                "user.email=test@example.invalid",
                "commit",
                "-qm",
                "fixture",
            ],
            check=True,
        )
    assert scan_history() == 1
    assert marker not in capsys.readouterr().out
