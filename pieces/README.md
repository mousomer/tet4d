# tet4d_pieces

The piece module: piece definitions, piece configuration and piece building for
Tet4D, independent of the game. It has its own config, tools, tests, version and
CI lane. The normative contract is [`docs/contract.md`](docs/contract.md).

## Layout

```text
pieces/
  VERSION  CHANGELOG.md  AGENTS.md  verify.sh  pytest.ini
  config/              piece_sets.json, debug_blocks.json, generators.json
  docs/contract.md     the normative contract
  tools/validate.py    the one config validator, as a command
  tools/generate.py    writes the native headers from config
  python/tet4d_pieces/ the Python runtime (standard library only)
  native/              the C++ runtime: include/, src/, tests/
  tests/               Python tests, parity, independence, golden fixtures
  bench/               a bot that plays 4D sets, and its recorded results
```

## Who uses it

- **Native core.** `native/tet4d_core/SConstruct` and
  `scripts/test_godot_tet4d_core.sh` compile `native/src/*.cpp`.
  `native/tet4d_core/src/core/plain_piece_catalog.cpp` adapts module shapes to
  the core's types; it holds no piece data.
- **Python engine.** `src/tet4d/engine/gameplay/piece_module.py` binds the
  package; `pieces2d.py` and `pieces_nd.py` re-export it and keep the falling
  `ActivePiece2D`/`ActivePieceND`.
- **Config bundle and reference.** `tools/migration/export_config_bundle.py` and
  `tools/governance/generate_configuration_reference.py` include `config/`.
- **Packaging.** `pyproject.toml` ships `tet4d_pieces` beside `tet4d`;
  `packaging/pyinstaller/tet4d.spec` bundles `config/` and `VERSION`.

## Verify

```bash
bash pieces/verify.sh
```

It validates the config, checks the generated headers, and runs the Python
tests, the native build and tests, parity and the independence checks. The
repository gate runs it as its `piece_module` step, and CI selects the Python,
native, Godot and deterministic lanes for any change under `pieces/`.

## Change a piece

1. Edit the shape in `config/piece_sets.json` (or a recipe in
   `config/debug_blocks.json`).
2. Validate and regenerate with the repository's interpreter:

   ```bash
   eval "$(./gov env)"
   "$PYTHON_BIN" pieces/tools/validate.py
   "$PYTHON_BIN" pieces/tools/generate.py
   ```

3. A changed piece changes fixed-seed sequences: update the fixtures in
   `tests/fixtures/` deliberately, add a `CHANGELOG.md` entry and bump `VERSION`.
4. Rebuild the native core and run `bash pieces/verify.sh`.

## Add a piece set

Version 0.2.0 still lists set ids, labels and factories in code. Adding a set
means a new shape list in `config/piece_sets.json`, its key in
`python/tet4d_pieces/_config.py` (`SHAPE_LISTS`), an id, label and factory in
`python/tet4d_pieces/_catalogue_nd.py`, and, for the native runtime, an entry in
`production_sets_nd()` in `native/src/catalogue.cpp`. Godot's Game Setup lists
sets in `game_setup_spec.gd` (`PIECE_SETS`). A set the game offers also needs its
id in `config/schema/game_history_v6.schema.json` and a forward migration.

PR 1 of the debug-block plan makes this config-only: set records with labels
and per-mode defaults move into `piece_sets.json`, both runtimes read them, and
Game Setup asks native for its lists.

## Compare sets

```bash
"$PYTHON_BIN" pieces/bench/compare_sets.py
```

`bench/sets.json` names the boards, player models and sets; `bench/results.json`
holds the last full run, and [`bench/README.md`](bench/README.md) reads it.

## Learning snapshot

Run `"$PYTHON_BIN" pieces/tools/export_learning_catalogue.py /tmp/catalogue`
from a clean production commit with a C++ compiler. Copy the three JSON files
to the learning branch under `learning/piece-lab/data/`. Rebuild the standalone
page there. Production never reads that snapshot.
