# Changelog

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
