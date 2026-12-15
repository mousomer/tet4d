"""Print Godot dependency candidates as source, line, mechanism, target (TSV)."""

import re
from collections.abc import Iterator
from pathlib import Path

PROJECT = Path(__file__).resolve().parents[1] / "godot" / "Tet4D.Godot"
# Consume strings and comments before matching names inside them.
TOKEN = re.compile(
    r"""\#[^\n]*|(?P<string>"{3}.*?"{3}|'{3}.*?'{3}|"(?:\\.|[^"\\])*"|'(?:\\.|[^'\\])*')"""
    r"""|\bextends\s+(?P<delimiter>["'])(?P<base>[^"'\n]+)(?P=delimiter)"""
    r"""|(?P<load>\b(?:preload|load)\s*\(\s*)(?:(?P<quote>["'])(?P<path>res://[^"'\n]+)(?P=quote)\s*\))?"""
    r"|(?P<name>\b[A-Za-z_]\w*)",
    re.DOTALL,
)
RESOURCE = re.compile(
    r'^\s*\[ext_resource\b[^\n]*?\bpath="res://([^"]+)"', re.MULTILINE
)


def references(project: Path) -> Iterator[tuple[str, int, str, str]]:
    scripts = {
        file.relative_to(project).as_posix(): file.read_text(encoding="utf-8")
        for file in sorted((project / "scripts").rglob("*.gd"))
    }
    classes = {}
    for source, code in scripts.items():
        for name in re.findall(r"^class_name\s+(\w+)", code, re.MULTILINE):
            if name in classes:
                raise ValueError(
                    f"Ambiguous class {name} in {source} and {classes[name]}"
                )
            classes[name] = source

    for source, code in scripts.items():
        line, offset = 1, 0
        for token in TOKEN.finditer(code):
            line += code.count("\n", offset, token.start())
            offset = token.start()
            if base := token["base"]:
                target = (
                    base.removeprefix("res://")
                    if base.startswith("res://")
                    else (project / source)
                    .parent.joinpath(base)
                    .resolve()
                    .relative_to(project.resolve())
                    .as_posix()
                )
                yield source, line, "extends", target
            elif token["load"]:
                path = token["path"]
                kind = token["load"].split("(")[0].strip() if path else "unresolved"
                yield source, line, kind, path.removeprefix("res://") if path else "?"
            elif token["name"] in classes and classes[token["name"]] != source:
                yield source, line, "class", classes[token["name"]]

    yield from _resources(project)


def _resources(project: Path) -> Iterator[tuple[str, int, str, str]]:
    for folder in ("scenes", "themes", "scripts"):
        for file in sorted((project / folder).rglob("*")):
            if file.suffix in {".tscn", ".tres"}:
                source = file.relative_to(project).as_posix()
                code = file.read_text(encoding="utf-8")
                for match in RESOURCE.finditer(code):
                    yield (
                        source,
                        code.count("\n", 0, match.start(1)) + 1,
                        "resource",
                        match[1],
                    )


if __name__ == "__main__":
    for edge in references(PROJECT):
        print(*edge, sep="\t")
