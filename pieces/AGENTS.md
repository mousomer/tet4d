# Piece module guidance

Read the repository's `AGENTS.md` first; these rules add to it for `pieces/`.

- The module is independent. Its Python imports only the standard library and
  itself; its C++ includes only standard headers and `tet4d_pieces/`. Never
  import `tet4d` or include `tet4d_core` or Godot headers here.
- Consumers use the public API only: names from `tet4d_pieces`, and
  `tet4d_pieces/catalogue.hpp`. Add to the API instead of reaching into private
  modules.
- Piece data lives in `pieces/config` (plus the classic tetrominoes and debug
  rectangle spans, still in code until PR 1). Never add a piece table anywhere
  else in the repository.
- Tuning values live in config behind `_config.py`, the one validator. No magic
  numbers in new code.
- Both runtimes change together. A change to piece building updates Python and
  C++ in the same change, and `tests/test_native.py` must pass.
- A change that alters any built piece updates `tests/fixtures/`, `CHANGELOG.md`
  and `VERSION` in the same change.
- Run `bash pieces/verify.sh` before handing off. Generated headers come from
  `tools/generate.py`; never edit them by hand.
