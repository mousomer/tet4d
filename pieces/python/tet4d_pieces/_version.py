"""The module's version: ``pieces/VERSION`` is its single owner."""

from __future__ import annotations

from ._config import config_dir


def read_module_version() -> str:
    """Read ``pieces/VERSION`` (one ``MAJOR.MINOR.PATCH`` line)."""
    return (config_dir().parent / "VERSION").read_text(encoding="utf-8").strip()


MODULE_VERSION = read_module_version()
