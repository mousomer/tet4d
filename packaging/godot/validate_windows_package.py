#!/usr/bin/env python3
"""Structural validation for the current Godot Windows portable package."""

from __future__ import annotations

import argparse
import sys
import tomllib
import zipfile
from pathlib import Path
from typing import NamedTuple

sys.path.insert(0, str(Path(__file__).resolve().parent))

from godot_pack import PackFormatError, read_pack_paths_from_bytes
from stage_windows_test_files import TEST_FILES

REQUIRED_PCK_RESOURCES = (
    "config/built_in_style_catalog.json",
    "config/design_scenario_catalog.json",
    "assets/tet4d_bundle/manifest.json",
    "assets/icons/tet4d_designer.svg",
    "scripts/ui/design_laboratory_panel.gdc",
)
DESIGNER_IDENTITY_MARKER = "config/tet4d_product_identity/godot_designer.tres.remap"
GAME_IDENTITY_MARKER = "config/tet4d_product_identity/godot_game.tres.remap"
DESIGNER_PRODUCT_NAME = "Tet4D Designer".encode("utf-16-le")
GAME_PRODUCT_NAME = "Tet4D".encode("utf-16-le")
REQUIRED_GAME_PCK_RESOURCES = (
    "assets/tet4d_bundle/manifest.json",
    "assets/icons/tet4d_game.svg",
    "config/graphical_language.json",
    "scenes/game_bootstrap.tscn.remap",
)
NATIVE_DLL = "libtet4d_core.windows.template_release.x86_64.dll"


class Package(NamedTuple):
    label: str
    folder: str
    executable: str
    resources: tuple[str, ...]
    marker: str
    foreign_marker: str
    product_name: bytes
    foreign_product_name: bytes = b""
    extra_files: tuple[str, ...] = ()

    def member(self, name: str) -> str:
        return f"{self.folder}/{name}"

    @property
    def binaries(self) -> tuple[str, str, str]:
        pck = Path(self.executable).with_suffix(".pck").name
        return (
            self.member(self.executable),
            self.member(NATIVE_DLL),
            self.member(pck),
        )


PACKAGES = {
    "godot_designer": Package(
        label="Designer",
        folder="Tet4D Designer",
        executable="Tet4DDesigner.exe",
        resources=REQUIRED_PCK_RESOURCES,
        marker=DESIGNER_IDENTITY_MARKER,
        foreign_marker=GAME_IDENTITY_MARKER,
        product_name=DESIGNER_PRODUCT_NAME,
    ),
    "godot_game": Package(
        label="Game",
        folder="Tet4D Windows Test",
        executable="Tet4D.exe",
        resources=REQUIRED_GAME_PCK_RESOURCES,
        marker=GAME_IDENTITY_MARKER,
        foreign_marker=DESIGNER_IDENTITY_MARKER,
        product_name=GAME_PRODUCT_NAME,
        foreign_product_name=DESIGNER_PRODUCT_NAME,
        extra_files=tuple(TEST_FILES),
    ),
}
# Official Godot templates can contain upstream compiler source paths in their
# own diagnostic strings. Reject host/repository coupling introduced by Tet4D,
# not reproducible metadata already present in the pinned upstream executable.
FORBIDDEN_PATH_MARKERS = (
    b"/" + b"Users/",
    b"workspace/personal/repos",
    b"\\Users\\",
    b"\\a\\tet4d\\tet4d",
)
MARKER_CONTEXT_BYTES = 96


def _reject_forbidden_path_markers(payloads: dict[str, bytes]) -> None:
    for marker in FORBIDDEN_PATH_MARKERS:
        for member, payload in payloads.items():
            if marker in payload:
                offset = payload.index(marker)
                context_start = max(0, offset - MARKER_CONTEXT_BYTES)
                context_end = min(
                    len(payload), offset + len(marker) + MARKER_CONTEXT_BYTES
                )
                raise ValueError(
                    "package member "
                    f"{member!r} contains development-only absolute path marker "
                    f"{marker!r} at byte {offset}; bounded context "
                    f"{payload[context_start:context_end]!r}"
                )


def _validate_pck_resources(
    pck: bytes, package: Package = PACKAGES["godot_designer"]
) -> None:
    try:
        resources = set(read_pack_paths_from_bytes(pck))
    except (PackFormatError, UnicodeDecodeError) as exc:
        raise ValueError(f"PCK resource table is invalid: {exc}") from exc
    missing_resources = [
        resource for resource in package.resources if resource not in resources
    ]
    if missing_resources:
        raise ValueError(f"PCK resource table is missing: {missing_resources}")
    if package.marker not in resources:
        raise ValueError(
            f"PCK resource table is missing the {package.label} identity marker"
        )
    if package.foreign_marker in resources:
        raise ValueError("PCK resource table carries another product's identity marker")


def _validate_source_version_contract(
    repository_root: Path, expected_version: str
) -> None:
    project_text = (repository_root / "godot/Tet4D.Godot/project.godot").read_text(
        encoding="utf-8"
    )
    export_text = (repository_root / "godot/Tet4D.Godot/export_presets.cfg").read_text(
        encoding="utf-8"
    )
    if f'config/version="{expected_version}"' not in project_text:
        raise ValueError("project.godot version disagrees with pyproject.toml")
    if export_text.count(f'="{expected_version}"') < 4:
        raise ValueError("export preset version metadata disagrees with pyproject.toml")


def validate(
    archive_path: Path, repository_root: Path, product: str = "godot_designer"
) -> dict[str, object]:
    package = PACKAGES[product]
    required = {*package.binaries, *map(package.member, package.extra_files)}
    expected_version = tomllib.loads(
        (repository_root / "pyproject.toml").read_text(encoding="utf-8")
    )["project"]["version"]
    if f"-{expected_version}-windows-x86_64.zip" not in archive_path.name:
        raise ValueError("archive filename does not match pyproject.toml version")
    with zipfile.ZipFile(archive_path) as archive:
        names = set(archive.namelist())
        missing = required - names
        if missing:
            raise ValueError(f"missing required Windows files: {sorted(missing)}")
        forbidden = sorted(
            name
            for name in names
            if name.endswith((".py", ".pyc", ".gd.uid"))
            or "/tests/" in name
            or "/.godot/" in name
        )
        if forbidden:
            raise ValueError(f"development-only files entered package: {forbidden[:5]}")
        payloads = {name: archive.read(name) for name in package.binaries}
    executable, native_dll, pck = (payloads[name] for name in package.binaries)
    if executable[:2] != b"MZ" or native_dll[:2] != b"MZ":
        raise ValueError("Windows executable or GDExtension does not have a PE header")
    if package.product_name not in executable or (
        package.foreign_product_name and package.foreign_product_name in executable
    ):
        raise ValueError(
            f"Windows executable does not carry the {package.label} product name"
        )
    _validate_pck_resources(pck, package)
    _reject_forbidden_path_markers(payloads)
    _validate_source_version_contract(repository_root, expected_version)
    return {
        "version": expected_version,
        "file_count": len(names),
        "archive_bytes": archive_path.stat().st_size,
        "python_runtime_included": False,
        "godot_editor_required": False,
    }


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("archive", type=Path)
    parser.add_argument(
        "--repository-root", type=Path, default=Path(__file__).resolve().parents[2]
    )
    parser.add_argument("--product", choices=sorted(PACKAGES), default="godot_designer")
    args = parser.parse_args()
    try:
        result = validate(
            args.archive.resolve(), args.repository_root.resolve(), args.product
        )
    except (OSError, ValueError, zipfile.BadZipFile) as exc:
        print(f"Windows package INVALID: {exc}")
        return 1
    print(
        "Windows package VALID: "
        f"{PACKAGES[args.product].folder} {result['version']} · {result['file_count']} files · "
        f"{result['archive_bytes']} bytes"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
