# Piece Lab in the Godot game

Role: spec
Status: active
Source of truth: this file for the scope and order of the in-game Piece Lab
Supersedes: none
Authority: `professional_godot_game_programme.md`. Piece data and sets:
`pieces/docs/contract.md`. Explorer: `docs/architecture/bounded_practice_explorer.md`.

The standalone lab (`learning/piece-lab` on the `learning` branch) is where sets are designed. The game needs a
smaller part of it: seeing the pieces of a set, trying one, and playing a set
made in the lab. No slice below is built yet.

## What is ready

| Need | Owner today |
| --- | --- |
| Pieces of every fixed set, with names, cells and colours | `live_nd_production_piece_catalog()` in `tet4d_core_bridge.gd` |
| Turning, normalizing and legality | `geometry_rotate_blocks`, `geometry_normalize_blocks`, `native_piece_pose_diagnostic` |
| Drawing one piece with its W groups | `PieceThumbnailModel` and `PieceThumbnail` |
| Trying one piece with the game's keys and camera | `practice_explorer.gd`: `piece_names`, `replace_piece` |
| Connected, distinct 4D sets | `balanced_4d`, `five_cell_4d`, `standard_4d_6`, `standard_4d_7` in `pieces/config` and Game Setup |
| A file that carries a set | `tet4d.piece-set.v1`, saved by the lab's Sets tab |

The lab already uses the game's frame, turn directions and keys, so a pose seen
in one looks the same in the other. GDScript must not turn pieces, test legality
or classify shapes itself; those stay in native queries.

## Slices, in order

### 1. Pieces screen

Open it from the piece-set row in Game Setup. It lists the pieces of the selected
set with `PieceThumbnail`, the piece name, and whether the piece can lie flat.
**Try this piece** opens Explorer with that piece on the selected board.

- New native query: how many axes a piece spans, on the catalogue entry.
- No change to the live cockpit or the Main Menu, whose layouts are locked.
- Done when every set in Game Setup shows all its pieces in 2D, 3D and 4D, and
  the piece chosen there is the piece Explorer holds.

### 2. Play a set from the lab

Game Setup offers **Open a set file…** for `tet4d.piece-set.v1`.

- Native validates the file: a dimension that matches the mode, connected and
  distinct pieces, unique names, colours the game has, and a spawn that fits the
  board. It rejects the whole file with one reason.
- `live_configure_checked` accepts the validated pieces in place of a set id.
- The session reports the set as `custom`. Game history has no such value, so a
  custom game stays out of history until its schema has one.
- Done when the same file and seed deal the same pieces twice, and a bad file
  leaves the current setup unchanged.

### 3. Lessons

The 43 lessons belong to the learning lane. They use the textbook frame, so each
one needs its signs and wording changed before it appears beside a live board.

## Not planned for the game

Editing bags, the shape catalogue, set scores and the bot trial stay in the
standalone lab. They are design tools and would crowd a player's menu.

## Before a release

`balanced_4d` is the default 4D set (owner, 2026-12-26). Apply
`20261226040000_history_piece_sets.sql` and
`20261226190000_history_large_piece_sets.sql` from `supabase/migrations` before
releasing a build that deals it or offers the six-cell and seven-cell sets. The hosted database rejects a game whose set it does not
know, so without it every default 4D game would fail to sync.
