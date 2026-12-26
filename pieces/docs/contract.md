# tet4d_pieces contract

Normative contract for the piece module, version 0.3.0 (`pieces/VERSION`).
Authority: transfer record AT-0001 in
`docs/architecture/authority_transfer_protocol.md`.

## Scope

The module owns piece definitions, piece configuration and piece building:

- every piece set's shapes, names, colour ids, labels, options and defaults;
- reading and validating `pieces/config`;
- lifting 2D shapes into 3D and 4D, embedding 3D shapes into 4D, seeded random
  connected cells, Python debug rectangles and Large Debug Block expansion;
- the catalogue each runtime offers.

It does not own piece order (the shuffled bag and its seeds), spawn position,
rotation, movement, gravity, locking, colours, or Explorer piece transport.
Those keep their owners; the module hands them shapes.

## Data

| File | Holds |
| --- | --- |
| `config/piece_sets.json` | Fixed shape lists: `pieces_3d`, `pieces_4d_5` to `pieces_4d_8`, `pieces_4d_balanced`, `pieces_4d_five_cell` |
| `config/debug_blocks.json` | Large Debug Block recipes |
| `config/generators.json` | Random-cell parameters per dimension and the colour cycle |

`python/tet4d_pieces/_config.py` is the one validator. The runtime loaders,
`tools/validate.py` and `tools/generate.py` all call it, so a file that loads
also generates. Each file carries `version`; only version 1 is accepted.

Every piece is one connected shape, and no set repeats a shape under rotation.
`tests/test_validate.py` checks this and names the pieces that shipped before
the rule. A new piece may not join that list.

## Two runtimes

- **Python** (`python/tet4d_pieces`): the reference engine and the tools. It
  imports only the standard library.
- **C++** (`native/`): compiled into the `tet4d_core` GDExtension. It includes
  only standard headers and its own. `tools/generate.py` embeds the config at
  build time as `native/include/tet4d_pieces/generated/*.hpp`; each header
  records the SHA-256 of its source's LF bytes, so CRLF checkouts match.

Both runtimes build identical pieces for every set they share, checked by
`tests/test_native.py`. Until PR 1 of the debug-block plan the sets differ:
Python alone offers random cells, debug rectangles and the 6-, 7- and 8-cell
4D sets; C++ alone offers Large Debug Blocks.

## Public API

Python consumers import names from `tet4d_pieces` only. C++ consumers include
`tet4d_pieces/catalogue.hpp` only. `tests/test_independence.py` enforces both,
and that no product source outside `pieces/` keeps its own copy of a set.

## Compatibility

A change that alters any built piece changes fixed-seed sequences and golden
traces. It needs updated fixtures in `tests/fixtures/`, a `CHANGELOG.md` entry
and a version bump. The fixtures were dumped from the pre-module engine, so
they also prove the extraction changed nothing.

## Large Debug Blocks

Opt-in test catalogues `large_debug_3d` and `large_debug_4d` are selectable in
Change Setup. They do not change production defaults. Generation uses the
validated board dimensions: full transverse slab, thick slab, half-width cuboid
and quarter-width column. Gravity is Y; every transverse axis is retained in 4D.
Spans use ceiling division and remain within the board. `config/debug_blocks.json`
owns piece identities, colours, height and transverse divisors; the generator
supplies native data. The same catalogue function feeds setup spawn validation
and session draws. Ordinary spawning, hold, previews, rotation, scoring and
clear receipts remain with the native core. Debug pieces may fail rotations that
do not fit; gameplay collision rules are unchanged.

These recipes are new opt-in test data, not inherited Python debug rectangles
or production scoring/movement. Full slabs must clear through actual native hard
drops in 3D and 4D. Mixed pieces must retain survivors for animation tests.
Setup choices must reach native configuration; invalid shapes stay rejected
before allocation. Default catalogue hashes and RNG behaviour remain unchanged.
A recipe change needs regeneration and a native rebuild.

## Catalogue interchange

The one-way tet4d.learning.v1 export records the source commit, module version and
SHA-256 of production_sets.json (named shapes, four-axis coordinates, palette IDs
and benchmark candidates) and benchmark_results.json (scores and native pose
counts). Reference candidates are experiments. Only the production catalogue
defines shipped sets. Regenerate after catalogue or benchmark changes.

The standalone editor writes tet4d.piece-set.v1 with format, id, label and an
ordered pieces array. Each record contains name, blocks (integer coordinates
in game axis order) and color_id. This describes the exported file only.
