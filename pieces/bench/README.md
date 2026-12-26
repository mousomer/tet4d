# 4D piece-set comparison

A bot plays each set under the game's rules, and `results.json` records how much
of what it was dealt it managed to clear. Use it to compare sets. It does not
predict a person's score.

## How a run works

- `playout.cpp` copies the turning, dropping and clearing rules of
  `native/tet4d_core/src/core/plain_nd.cpp`. The bot turns and moves a piece above
  the stack, then drops it. It never slides a piece under an overhang or uses hold.
- Each set gets its own bot, tuned for that board and player before it is scored.
- **Careful** players consider every pose they can reach within their turn limit.
  **Casual** players overlook three quarters of them.
- Every game uses seeds that tuning never saw.
- `sets.json` gives each board its own tuning budget. The two small boards need more:
  with less, casual scores on Compact came out up to 18 points lower.
- With `--trace`, the program prints its placements so another engine can replay
  them.

On 2026-12-26 the Python engine replayed 708 placements from six sets on the
compact and standard boards. Every pose, turn count, landing and clear matched.

## Reading the results

Share of the dealt cells cleared, mean of 200 games. The number after ≤ is the most turns the
player uses on a piece.

| Set | Standard, careful ≤ 2 | Standard, casual ≤ 3 | Standard, casual ≤ 2 | Compact, careful ≤ 2 | Compact, casual ≤ 3 | Compact, casual ≤ 2 | Smallest, careful ≤ 2 |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `standard_4d_5` | 25% | 2% | 0% | 0% | 0% | 0% | 1% |
| `embedded_3d` | 96% | 96% | 96% | 99% | 89% | 69% | 98% |
| `balanced_4d` | 96% | 94% | 92% | 99% | 72% | 11% | 88% |
| `five_cell_4d` | 96% | 95% | 48% | 97% | 47% | 4% | 22% |
| `standard_4d_6` | 2% | 0% | 0% | 0% | 0% | 0% | 0% |
| `standard_4d_7` | 0% | 0% | 0% | 0% | 0% | 0% | 0% |
| `balanced_with_slab` | 96% | 96% | 91% | 99% | 79% | 11% | 86% |
| `mix_of_eleven` | 95% | 94% | 85% | 99% | 14% | 4% | 65% |
| `mended_five` | 86% | 43% | 2% | 12% | 3% | 0% | 5% |
| `four_axis_only` | 44% | 16% | 0% | 2% | 1% | 0% | 3% |

- `balanced_4d` is the game's default since 2026-12-26. It plays almost as well as
  `embedded_3d` on the standard board, and three of its seven pieces span all four
  axes. No `embedded_3d` piece does.
- `five_cell_4d` is the harder option: it falls behind when a player uses few turns.
- `standard_4d_6` and `standard_4d_7` are in the game because the owner asked for them
  (2026-12-26). All their pieces need all four axes. On the standard board a bot that
  considers every pose clears 76% with six cells and under 1% with seven.
- `mended_five` rejoins the broken pieces of the old default, `standard_4d_5`, and replaces the
  repeat. That is not enough on Compact or Smallest.
- `balanced_with_slab` is slightly ahead of `balanced_4d` for one Compact player
  and level or slightly behind elsewhere. `balanced_4d` was preferred because all
  four of its flat pieces are already in the 3D set.

The Wide W board is not measured: one layer takes 320 cells, too many for a run
of useful length.
