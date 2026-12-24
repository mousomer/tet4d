# AV5 cleanup reward conformance

Python `src/tet4d/engine/gameplay/scoring_bonus.py` remains the inherited scoring authority. This bounded native port awards its existing cleanup bonus after a successful clear leaves no occupied cells. An initially empty board, a lock without a clear, or a clear leaving survivors earns no cleanup bonus. The authoritative default is 1500 in `config/gameplay/tuning.json`; this is not a new progression setting.

`tools/codegen/generate_cleanup_scoring_defaults.py` generates the tracked native defaults header. After editing tuning, regenerate that header and rebuild native code. Both the native build and full verifier check source/header freshness. Presentation timings and easing live in `config/ui/gameplay_feedback.json`; cleanup sound lives in `config/audio/sfx.json`.

The plain-session base points follow the Python `score_for_clear` schedule.
The 2D port also adds the generated multi-layer bonus from gameplay tuning.
The existing ND port uses the base schedule alone. Keep this distinction
separate from the board-clear award. The seed used by the legacy convenience
constructors stays fixed for reproducibility.

The native receipt reports `board_cleared` and the actual `cleanup_bonus` awarded. Godot consumes those fields and does not infer scoring from rendered occupancy. Score applies immediately; animated audio waits until the completion timeline settles. Muting, cancellation and repeated receipts cannot replay the reward.

The existing 2D ordinary clear table is preserved. ND gains the missing cleanup clause. Unrelated multi-layer, assist and layer-size-weighting parity gaps remain outside this change. Native signed-integer score saturation remains a representation safety guard, not a configurable gameplay level cap. Tests exercise saturation directly at native integer limits.

Evidence: `scripts/test_godot_tet4d_core.sh`; `tests/unit/migration/test_cleanup_scoring.py` compares 36 dimension/configuration/occupancy cases with the existing Python owner, plus generation and receipt checks. `test_survivor_falling_cleanup.gd` exercises exact rendered paths, app wiring, immediate scoring and delayed once-only audio. Full repository and Godot gates are required before delivery.
