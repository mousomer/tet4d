# Play tilt trial: playtest sheet (unified controls K6b)

Question: does unlimited pitch in Play 3D and 4D help, or does it cost pieces?
The trial is off unless launched with its argument. Leave it off for release
unless these runs support it.

## Launch

From `godot/Tet4D.Godot`:

- Trial: `godot --path . res://scenes/game_bootstrap.tscn -- --play-tilt-trial`
- Baseline: the same command without `-- --play-tilt-trial`

F1 Help shows a "Tilt trial" group only in the trial.

## Runs

Four runs of 5 minutes, same setup and speed. Swap the order in 4D so practice
does not favour one side.

| Run | Board | Mode |
|---|---|---|
| 1 | Play 3D | Baseline |
| 2 | Play 3D | Trial |
| 3 | Play 4D | Trial |
| 4 | Play 4D | Baseline |

In trial runs, about once a minute while a piece falls, turn the board upside
down (`Alt+I` twice), place that piece, then get back upright your own way.
Use Plan (`Alt+0`) and Bottom (`Alt+9`) at least once each.

## Record for each run

| | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Wrong-key presses | | | | |
| Accidental drops | | | | |
| Times the piece or landing spot was hidden | | | | |
| Lines cleared | | | | |
| Arrows or status looked wrong (say when) | | | | |

Recovery time needs no stopwatch. The trial writes one line per upside-down
spell to `play_tilt_trial.jsonl` in the Game's user data folder: how long it
lasted, not counting pauses; what tipped the board over; the keys pressed or held
and how far the mouse turned it; and how it ended.

## Decision

- Would you use the tilt in a real game? 3D: yes / no. 4D: yes / no.
- Did you lose a piece because the board was upside down?
- Ship on, ship as a setting, or leave off?
