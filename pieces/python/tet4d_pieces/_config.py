"""Read and validate the module's configuration in ``pieces/config``.

This is the module's one validator: the runtime loaders, ``tools/validate.py``
and ``tools/generate.py`` all call these functions, so a file that loads also
generates, and a file the tools reject never reaches either runtime.
"""

from __future__ import annotations

import json
from dataclasses import dataclass
from functools import lru_cache
from pathlib import Path

from ._shapes import RelCoordND

CONFIG_FILES = ("piece_sets.json", "debug_blocks.json", "generators.json")
SUPPORTED_VERSION = 1

# Shape lists in piece_sets.json and the dimension of their cells.
SHAPE_LISTS = {
    "pieces_3d": 3,
    "pieces_4d_5": 4,
    "pieces_4d_6": 4,
    "pieces_4d_7": 4,
    "pieces_4d_8": 4,
    "pieces_4d_balanced": 4,
    "pieces_4d_five_cell": 4,
}
DEBUG_RECIPE_FIELDS = ("color_id", "height", "transverse_divisor")
GENERATOR_DIMENSIONS = (2, 3, 4)
GENERATOR_MINIMUMS = {
    "cell_count": 1,
    "bag_size": 1,
    "min_cell_attempts": 0,
    "cell_attempts_per_cell": 1,
    "bag_attempts_per_piece": 1,
}


class PieceConfigError(ValueError):
    """A configuration file in ``pieces/config`` is missing or invalid."""


@dataclass(frozen=True)
class ShapeRecord:
    name: str
    cells: tuple[RelCoordND, ...]
    color_id: int


@dataclass(frozen=True)
class DebugRecipe:
    name: str
    color_id: int
    height: int
    transverse_divisor: int


@dataclass(frozen=True)
class RandomCellParams:
    cell_count: int
    bag_size: int
    min_cell_attempts: int
    cell_attempts_per_cell: int
    bag_attempts_per_piece: int


@dataclass(frozen=True)
class Generators:
    color_cycle: int
    random_cells: dict[int, RandomCellParams]

    def random_params(self, ndim: int) -> RandomCellParams:
        """Parameters for ``ndim``; dimensions above the last share its values."""
        return self.random_cells[min(ndim, GENERATOR_DIMENSIONS[-1])]


def config_dir() -> Path:
    """Locate ``pieces/config`` above this package.

    In a source checkout that is the repository's ``pieces/config``; in a frozen
    build the bundle root carries the same ``pieces/config`` tree.
    """
    here = Path(__file__).resolve()
    for candidate in here.parents:
        directory = candidate / "pieces" / "config"
        if (directory / CONFIG_FILES[0]).is_file():
            return directory
    raise PieceConfigError(f"pieces/config not found above {here}")


def _require(condition: bool, message: str) -> None:
    if not condition:
        raise PieceConfigError(message)


def _is_int(value: object) -> bool:
    return type(value) is int


def _object(payload: object, where: str) -> dict[str, object]:
    _require(isinstance(payload, dict), f"{where}: expected an object")
    assert isinstance(payload, dict)
    return payload


def _check_version(payload: dict[str, object], where: str) -> None:
    _require(
        payload.get("version") == SUPPORTED_VERSION,
        f"{where}: version must be {SUPPORTED_VERSION}",
    )


def _shape_record(record: object, dimension: int, where: str) -> ShapeRecord:
    entry = _object(record, where)
    _require(
        set(entry) == {"name", "blocks", "color_id"},
        f"{where}: keys must be name, blocks and color_id",
    )
    name = entry["name"]
    _require(isinstance(name, str) and name.strip() == name and bool(name), where)
    blocks = entry["blocks"]
    _require(isinstance(blocks, list) and bool(blocks), f"{where}: blocks empty")
    assert isinstance(blocks, list)
    cells: list[RelCoordND] = []
    for cell in blocks:
        _require(
            isinstance(cell, list)
            and len(cell) == dimension
            and all(_is_int(value) for value in cell),
            f"{where}: every cell needs {dimension} integers",
        )
        cells.append(tuple(cell))
    _require(len(set(cells)) == len(cells), f"{where}: duplicate cell")
    color_id = entry["color_id"]
    _require(_is_int(color_id) and color_id >= 1, f"{where}: color_id must be >= 1")
    assert isinstance(name, str) and isinstance(color_id, int)
    return ShapeRecord(name=name, cells=tuple(cells), color_id=color_id)


def validate_piece_sets(payload: object) -> dict[str, tuple[ShapeRecord, ...]]:
    where = "piece_sets.json"
    data = _object(payload, where)
    _check_version(data, where)
    _require(
        set(data) == {"version", *SHAPE_LISTS},
        f"{where}: keys must be version, {', '.join(SHAPE_LISTS)}",
    )
    lists: dict[str, tuple[ShapeRecord, ...]] = {}
    for key, dimension in SHAPE_LISTS.items():
        records = data[key]
        _require(isinstance(records, list) and bool(records), f"{where}: {key} empty")
        assert isinstance(records, list)
        parsed = tuple(
            _shape_record(record, dimension, f"{where}: {key}[{index}]")
            for index, record in enumerate(records)
        )
        names = [record.name for record in parsed]
        _require(len(set(names)) == len(names), f"{where}: {key} repeats a name")
        lists[key] = parsed
    return lists


def validate_debug_blocks(payload: object) -> tuple[DebugRecipe, ...]:
    where = "debug_blocks.json"
    data = _object(payload, where)
    _check_version(data, where)
    _require(set(data) == {"version", "pieces"}, f"{where}: keys are version, pieces")
    pieces = data["pieces"]
    _require(isinstance(pieces, list) and bool(pieces), f"{where}: pieces empty")
    assert isinstance(pieces, list)
    recipes: list[DebugRecipe] = []
    for index, record in enumerate(pieces):
        entry = _object(record, f"{where}: pieces[{index}]")
        _require(
            set(entry) == {"name", *DEBUG_RECIPE_FIELDS},
            f"{where}: pieces[{index}] keys are name, {', '.join(DEBUG_RECIPE_FIELDS)}",
        )
        name = entry["name"]
        _require(
            isinstance(name, str) and name.isidentifier(),
            f"{where}: pieces[{index}] name must be an identifier",
        )
        for field in DEBUG_RECIPE_FIELDS:
            value = entry[field]
            _require(
                _is_int(value) and value >= 1,
                f"{where}: pieces[{index}] {field} must be an integer >= 1",
            )
        recipes.append(DebugRecipe(**entry))  # type: ignore[arg-type]
    names = [recipe.name for recipe in recipes]
    _require(len(set(names)) == len(names), f"{where}: repeated name")
    return tuple(recipes)


def validate_generators(payload: object) -> Generators:
    where = "generators.json"
    data = _object(payload, where)
    _check_version(data, where)
    _require(set(data) == {"version", "random_cells"}, f"{where}: unexpected keys")
    random_cells = _object(data["random_cells"], f"{where}: random_cells")
    _require(
        set(random_cells) == {"color_cycle", "dimensions"},
        f"{where}: random_cells keys are color_cycle, dimensions",
    )
    color_cycle = random_cells["color_cycle"]
    _require(_is_int(color_cycle) and color_cycle >= 1, f"{where}: color_cycle")
    dimensions = _object(random_cells["dimensions"], f"{where}: dimensions")
    expected = {str(dimension) for dimension in GENERATOR_DIMENSIONS}
    _require(set(dimensions) == expected, f"{where}: dimensions are 2, 3 and 4")
    params: dict[int, RandomCellParams] = {}
    for dimension in GENERATOR_DIMENSIONS:
        entry = _object(dimensions[str(dimension)], f"{where}: {dimension}")
        _require(set(entry) == set(GENERATOR_MINIMUMS), f"{where}: {dimension} keys")
        for field, minimum in GENERATOR_MINIMUMS.items():
            value = entry[field]
            _require(
                _is_int(value) and value >= minimum,
                f"{where}: {dimension}.{field} must be an integer >= {minimum}",
            )
        params[dimension] = RandomCellParams(**entry)  # type: ignore[arg-type]
    assert isinstance(color_cycle, int)
    return Generators(color_cycle=color_cycle, random_cells=params)


def read_config_bytes(name: str, directory: Path | None = None) -> bytes:
    """Read a config file with git's LF line endings, whatever the checkout."""
    path = (directory or config_dir()) / name
    try:
        return path.read_bytes().replace(b"\r\n", b"\n")
    except OSError as exc:
        raise PieceConfigError(f"cannot read {path}") from exc


def parse_config(name: str, raw: bytes) -> object:
    try:
        return json.loads(raw.decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError) as exc:
        raise PieceConfigError(f"{name}: not valid UTF-8 JSON") from exc


def validate_config_dir(directory: Path | None = None) -> None:
    """Validate every module config file; raise ``PieceConfigError`` on the first."""
    validators = (validate_piece_sets, validate_debug_blocks, validate_generators)
    for name, validator in zip(CONFIG_FILES, validators):
        validator(parse_config(name, read_config_bytes(name, directory)))


@lru_cache(maxsize=1)
def piece_sets() -> dict[str, tuple[ShapeRecord, ...]]:
    name = CONFIG_FILES[0]
    return validate_piece_sets(parse_config(name, read_config_bytes(name)))


@lru_cache(maxsize=1)
def debug_blocks() -> tuple[DebugRecipe, ...]:
    name = CONFIG_FILES[1]
    return validate_debug_blocks(parse_config(name, read_config_bytes(name)))


@lru_cache(maxsize=1)
def generators() -> Generators:
    name = CONFIG_FILES[2]
    return validate_generators(parse_config(name, read_config_bytes(name)))
