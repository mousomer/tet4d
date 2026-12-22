from __future__ import annotations

import tet4d_cases as cases

from tet4d.ui.pygame.locked_cell_explosion.model import ExplosionSeedCell
from tet4d.ui.pygame.locked_cell_explosion.simulation import (
    build_endgame_state,
    step_endgame_state,
)


def _state_sequence(
    seed: int,
) -> tuple[tuple[tuple[float, ...], tuple[float, ...]], ...]:
    state = build_endgame_state(
        locked_cells=tuple(ExplosionSeedCell(*cell) for cell in cases.SEED_CELLS),
        board_shape=cases.BOARD_SHAPE,
        dimension=len(cases.BOARD_SHAPE),
        preset=cases.ENDGAME_PRESET,
        seed=seed,
        settings=cases.ENDGAME_SETTINGS.copy(),
    )
    frames = []
    for _ in range(cases.FRAME_COUNT):
        step_endgame_state(state, dt_ms=cases.FRAME_MS)
        frames.append(
            tuple(
                (particle.position_nd, particle.velocity_nd)
                for particle in state.particles
            )
        )
    return tuple(frames)


def test_same_seed_settings_and_cells_produce_same_state_sequence() -> None:
    assert _state_sequence(cases.ENDGAME_SEED) == _state_sequence(cases.ENDGAME_SEED)


def test_different_seed_changes_state_sequence() -> None:
    assert _state_sequence(cases.ENDGAME_SEED) != _state_sequence(cases.OTHER_SEED)


def test_cell_selection_preserves_original_seed_order():
    from tet4d.ui.pygame.locked_cell_explosion.model import cell_selection_score

    for coord, color, layer, seed, expected in cases.CELL_SELECTION:
        assert cell_selection_score(coord, color, layer, seed) == expected
