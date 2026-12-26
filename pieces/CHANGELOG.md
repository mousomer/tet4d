# Changelog

## 0.3.0 — 2026-12-26

The six-cell and seven-cell 4D sets reach the game.

- `standard_4d_6` and `standard_4d_7` are now in the native runtime too.
- `FORK6` was in two separate parts. One cell moved, from `(0, 1, 1, 1)` to
  `(0, 0, 1, 0)`, and it is now one shape. This changes fixed-seed Python games
  that use `standard_4d_6`. No recorded trace uses that set.
- `bench/` scores both sets.

## 0.2.0 — 2026-12-26

A new default 4D set for the game, a harder one, and a catalogue export. No existing piece
changed: the fixtures only gain entries.

- New sets in both runtimes: `balanced_4d` (`pieces_4d_balanced`) and
  `five_cell_4d` (`pieces_4d_five_cell`). The game deals
  `balanced_4d` by default. The Python default stays `standard_4d_5`, which golden
  traces and tutorials use.
- New check in `tests/test_validate.py`: every piece is one connected shape and
  no set repeats a shape. It lists the shipped exceptions: `TEE4`, `CORK4`,
  `FORK4` and `FORK6` are in separate parts, and `STAIR4` repeats `SKEW4_B`.
- New `bench/`: a bot plays 4D sets under the game's rules and records how much
  each player model clears.

## 0.1.0 — 2026-12-16

Extracted from the game as an independent module (PR 0 of the debug-block plan,
transfer AT-0001). No built piece changed: both runtimes reproduce the
pre-module catalogues in `tests/fixtures/`.

- Config moved: `config/gameplay/piece_sets_nd.json` to `config/piece_sets.json`,
  `config/gameplay/debug_blocks.json` to `config/debug_blocks.json`.
- New `config/generators.json`: the random-cell constants that were in code.
- Python runtime `tet4d_pieces` from `pieces2d.py` and `pieces_nd.py`, with one
  validator for all three config files.
- C++ runtime from the core's `plain_piece_catalog.cpp`; its 3D and 4D shapes are
  now generated from `config/piece_sets.json` instead of hand-copied.
- `tools/generate.py` replaces `tools/codegen/generate_debug_blocks.py` and also
  writes the piece-set header.
- Tests: golden fixtures, native build and parity, independence, validator and
  generator checks; `verify.sh` runs them all.
