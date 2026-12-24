from __future__ import annotations

import random
import unittest
from itertools import product
from unittest import mock

from tet4d.ai.playbot import (
    PlayBotController,
    plan_best_2d_move,
    plan_best_nd_move,
    run_dry_run_2d,
    run_dry_run_nd,
)
from tet4d.ai.playbot.controller import _rotation_sequence_nd
from tet4d.ai.playbot.lookahead_common import choose_best_with_followup
from tet4d.ai.playbot.planner_nd_core import (
    greedy_key_4d,
    hole_count,
    simulate_lock_board,
)
from tet4d.ai.playbot.planner_nd_search import enumerate_orientations
from tet4d.ai.playbot.types import (
    BotMode,
    BotPlannerAlgorithm,
    BotPlannerProfile,
)
from tet4d.engine.core.model import BoardND
from tet4d.engine.gameplay.game2d import GameConfig, GameState
from tet4d.engine.gameplay.game_nd import GameConfigND, GameStateND
from tet4d.engine.gameplay.pieces2d import (
    PIECE_SET_2D_DEBUG,
    ActivePiece2D,
    PieceShape2D,
)
from tet4d.engine.gameplay.pieces_nd import (
    PIECE_SET_3D_DEBUG,
    PIECE_SET_4D_DEBUG,
    ActivePieceND,
    PieceShapeND,
)
from tet4d.engine.topology_explorer.presets import twisted_y_profile_3d
from tet4d.engine.ui_logic.view_modes import GridMode, cycle_grid_mode


class TestPlaybot(unittest.TestCase):
    def test_lookahead_combines_base_candidate_followup_score(self) -> None:
        candidates = ("doomed", "safe")
        followups = {"doomed": -1000.0, "safe": -1.0}

        selected, combined = choose_best_with_followup(
            candidates=candidates,
            base_candidate="doomed",
            score_of=lambda candidate: 10.0 if candidate == "doomed" else 9.0,
            cleared_of=lambda _candidate: 0,
            followup_score_of=lambda candidate: followups[candidate],
            deadline_s=float("inf"),
            followup_weight=0.30,
        )

        self.assertEqual(selected, "safe")
        self.assertAlmostEqual(combined, 8.7)

    def test_nd_planner_orientations_are_controller_reachable(self) -> None:
        cfg = GameConfigND(
            dims=(6, 14, 4),
            gravity_axis=1,
            piece_set_id=PIECE_SET_3D_DEBUG,
        )
        state = GameStateND(config=cfg, board=BoardND(cfg.dims), rng=random.Random(0))
        assert state.current_piece is not None
        start = tuple(sorted(state.current_piece.rel_blocks))

        for target in enumerate_orientations(start, cfg.ndim, cfg.gravity_axis):
            sequence = _rotation_sequence_nd(
                start,
                target,
                ndim=cfg.ndim,
                gravity_axis=cfg.gravity_axis,
            )
            if target != start:
                self.assertTrue(sequence)

    def test_cached_orientation_graph_preserves_order_and_pose_key(self) -> None:
        for ndim, gravity in ((3, 1), (3, 2), (4, 1)):
            start = ((0,) * ndim, (1,) + (0,) * (ndim - 1))
            shifted = tuple(tuple(value + 1 for value in block) for block in start)
            cold = enumerate_orientations.__wrapped__(start, ndim, gravity)
            self.assertEqual(enumerate_orientations(start, ndim, gravity), cold)
            self.assertEqual(enumerate_orientations(start, ndim, gravity), cold)
            self.assertEqual(
                enumerate_orientations(shifted, ndim, gravity),
                enumerate_orientations.__wrapped__(shifted, ndim, gravity),
            )
            self.assertEqual(enumerate_orientations(shifted, ndim, gravity)[0], shifted)

    def test_sparse_hole_count_matches_exhaustive_column_scan(self) -> None:
        rng = random.Random(217)
        for dims in ((3, 5, 2), (3, 4, 2, 3)):
            coords = list(product(*(range(size) for size in dims)))
            for gravity in range(len(dims)):
                for probability in (0.0, 0.1, 0.5, 1.0):
                    for _ in range(5):
                        cells = {
                            coord: 1 for coord in coords if rng.random() < probability
                        }
                        # Independent oracle: each empty cell below any occupied
                        # cell sharing its lateral coordinates is exactly one hole.
                        expected = sum(
                            coord not in cells
                            and any(
                                coord[:gravity] + (level,) + coord[gravity + 1 :]
                                in cells
                                for level in range(coord[gravity])
                            )
                            for coord in coords
                        )
                        self.assertEqual(
                            hole_count(cells, dims=dims, gravity_axis=gravity), expected
                        )

    def test_grid_mode_cycle(self) -> None:
        self.assertEqual(cycle_grid_mode(GridMode.OFF), GridMode.BOTTOM_BOUNDARY)
        self.assertEqual(
            cycle_grid_mode(GridMode.BOTTOM_BOUNDARY),
            GridMode.EDGE,
        )
        self.assertEqual(cycle_grid_mode(GridMode.EDGE), GridMode.FULL)
        self.assertEqual(cycle_grid_mode(GridMode.FULL), GridMode.HELPER)
        self.assertEqual(cycle_grid_mode(GridMode.HELPER), GridMode.ALL_BOUNDARIES)
        self.assertEqual(cycle_grid_mode(GridMode.ALL_BOUNDARIES), GridMode.OFF)
        self.assertEqual(cycle_grid_mode(GridMode.SHADOW), GridMode.BOTTOM_BOUNDARY)

    def test_controller_can_place_one_piece_2d(self) -> None:
        cfg = GameConfig(width=10, height=20, piece_set=PIECE_SET_2D_DEBUG)
        state = GameState(
            config=cfg, board=BoardND((cfg.width, cfg.height)), rng=random.Random(0)
        )
        bot = PlayBotController(mode=BotMode.AUTO, action_interval_ms=0)

        before_piece = state.current_piece
        before_lines = state.lines_cleared
        self.assertTrue(bot.play_one_piece_2d(state))
        self.assertIsNotNone(state.current_piece)
        self.assertTrue(
            state.current_piece is not before_piece
            or state.lines_cleared > before_lines
        )

    def test_controller_can_place_one_piece_nd(self) -> None:
        cfg = GameConfigND(
            dims=(6, 14, 4), gravity_axis=1, piece_set_id=PIECE_SET_3D_DEBUG
        )
        state = GameStateND(config=cfg, board=BoardND(cfg.dims), rng=random.Random(0))
        bot = PlayBotController(mode=BotMode.AUTO, action_interval_ms=0)

        before_piece = state.current_piece
        before_lines = state.lines_cleared
        self.assertTrue(bot.play_one_piece_nd(state))
        self.assertIsNotNone(state.current_piece)
        self.assertTrue(
            state.current_piece is not before_piece
            or state.lines_cleared > before_lines
        )

    def test_nd_controller_soft_drop_obeys_twisted_y_drop_policy(self) -> None:
        cfg = GameConfigND(
            dims=(4, 4, 4),
            gravity_axis=1,
            explorer_topology_profile=twisted_y_profile_3d(),
            piece_set_id=PIECE_SET_3D_DEBUG,
        )
        state = GameStateND(config=cfg, board=BoardND(cfg.dims), rng=random.Random(0))
        state.board.cells.clear()
        dot = PieceShapeND("twist_dot3", ((0, 0, 0),), color_id=5)
        state.current_piece = ActivePieceND.from_shape(dot, pos=(0, 3, 0))

        bot = PlayBotController(mode=BotMode.AUTO, action_interval_ms=0)

        self.assertTrue(bot._soft_drop_or_lock_nd(state, allow_hard_drop=False))
        self.assertEqual(state.board.cells, {(0, 3, 0): dot.color_id})
        self.assertIsNotNone(state.current_piece)
        self.assertTrue(any(coord[1] < 0 for coord in state.current_piece.cells()))

    def test_auto_tick_is_incremental_soft_drop_2d(self) -> None:
        cfg = GameConfig(width=10, height=20, piece_set=PIECE_SET_2D_DEBUG)
        state = GameState(
            config=cfg, board=BoardND((cfg.width, cfg.height)), rng=random.Random(0)
        )
        bot = PlayBotController(mode=BotMode.AUTO, action_interval_ms=1)

        before_cells = len(state.board.cells)
        before_piece = state.current_piece
        before_pos = before_piece.pos if before_piece is not None else None
        before_rot = before_piece.rotation if before_piece is not None else None
        bot.tick_2d(state, dt_ms=16)

        self.assertEqual(len(state.board.cells), before_cells)
        if (
            before_piece is not None
            and state.current_piece is not None
            and before_pos is not None
            and before_rot is not None
        ):
            changed = (
                state.current_piece.pos != before_pos
                or state.current_piece.rotation != before_rot
            )
            self.assertTrue(changed)

    def test_dry_run_reports_clears_for_debug_sets(self) -> None:
        cfg_2d = GameConfig(width=6, height=14, piece_set=PIECE_SET_2D_DEBUG)
        report_2d = run_dry_run_2d(cfg_2d, max_pieces=30, seed=0)
        self.assertTrue(report_2d.passed)
        self.assertGreater(report_2d.clears_observed, 0)

        cfg_3d = GameConfigND(
            dims=(6, 14, 4), gravity_axis=1, piece_set_id=PIECE_SET_3D_DEBUG
        )
        report_3d = run_dry_run_nd(cfg_3d, max_pieces=24, seed=0)
        self.assertTrue(report_3d.passed)
        self.assertGreater(report_3d.clears_observed, 0)

        cfg_4d = GameConfigND(
            dims=(6, 14, 4, 3), gravity_axis=1, piece_set_id=PIECE_SET_4D_DEBUG
        )
        report_4d = run_dry_run_nd(cfg_4d, max_pieces=16, seed=0)
        self.assertTrue(report_4d.passed)
        self.assertGreater(report_4d.clears_observed, 0)

    def test_bot_speed_interval_mapping(self) -> None:
        gravity_ms = 120
        slow = PlayBotController.action_interval_from_speed(gravity_ms, 1)
        fast = PlayBotController.action_interval_from_speed(gravity_ms, 10)
        self.assertGreater(slow, fast)
        self.assertGreaterEqual(fast, 20)

    def test_cycle_mode_includes_learning_mode(self) -> None:
        bot = PlayBotController(mode=BotMode.AUTO)
        self.assertEqual(bot.cycle_mode(), BotMode.LEARN)

    def test_2d_planner_budget_fallback_still_returns_plan(self) -> None:
        cfg = GameConfig(width=10, height=20, piece_set=PIECE_SET_2D_DEBUG)
        state = GameState(
            config=cfg, board=BoardND((cfg.width, cfg.height)), rng=random.Random(0)
        )

        tight = plan_best_2d_move(
            state, profile=BotPlannerProfile.BALANCED, budget_ms=2
        )
        relaxed = plan_best_2d_move(
            state, profile=BotPlannerProfile.BALANCED, budget_ms=80
        )

        self.assertIsNotNone(tight)
        self.assertIsNotNone(relaxed)
        self.assertLessEqual(tight.stats.candidate_count, relaxed.stats.candidate_count)

    def test_3d_planner_profile_runs_with_budget(self) -> None:
        cfg = GameConfigND(
            dims=(6, 14, 4), gravity_axis=1, piece_set_id=PIECE_SET_3D_DEBUG
        )
        state = GameStateND(config=cfg, board=BoardND(cfg.dims), rng=random.Random(0))

        fast = plan_best_nd_move(
            state,
            profile=BotPlannerProfile.FAST,
            budget_ms=6,
            algorithm=BotPlannerAlgorithm.HEURISTIC,
        )
        deep = plan_best_nd_move(state, profile=BotPlannerProfile.DEEP, budget_ms=80)
        ultra = plan_best_nd_move(state, profile=BotPlannerProfile.ULTRA, budget_ms=120)

        self.assertIsNotNone(fast)
        self.assertIsNotNone(deep)
        self.assertIsNotNone(ultra)

    def test_nd_algorithm_override_runs(self) -> None:
        cfg = GameConfigND(
            dims=(6, 14, 4), gravity_axis=1, piece_set_id=PIECE_SET_3D_DEBUG
        )
        state = GameStateND(config=cfg, board=BoardND(cfg.dims), rng=random.Random(0))

        heuristic = plan_best_nd_move(
            state,
            profile=BotPlannerProfile.BALANCED,
            budget_ms=40,
            algorithm=BotPlannerAlgorithm.HEURISTIC,
        )
        greedy = plan_best_nd_move(
            state,
            profile=BotPlannerProfile.BALANCED,
            budget_ms=40,
            algorithm=BotPlannerAlgorithm.GREEDY_LAYER,
        )
        self.assertIsNotNone(heuristic)
        self.assertIsNotNone(greedy)

    def test_rotations_wait_until_piece_is_visible_2d(self) -> None:
        cfg = GameConfig(width=10, height=20, piece_set=PIECE_SET_2D_DEBUG)
        state = GameState(
            config=cfg, board=BoardND((cfg.width, cfg.height)), rng=random.Random(0)
        )
        state.board.cells.clear()
        state.current_piece = ActivePiece2D(
            PieceShape2D("domino", [(0, 0), (1, 0)], color_id=8),
            pos=(4, -1),
            rotation=0,
        )

        bot = PlayBotController(mode=BotMode.AUTO, action_interval_ms=0)
        # Freeze target so this test isolates visibility gating.
        bot._update_assist_2d = lambda _state: None  # type: ignore[method-assign]
        bot._target_rot_2d = 1
        bot._target_x_2d = 4

        rot_before = state.current_piece.rotation
        pos_before = state.current_piece.pos
        bot._step_piece_2d(state)
        self.assertEqual(state.current_piece.rotation, rot_before)
        self.assertNotEqual(state.current_piece.pos, pos_before)

        bot._step_piece_2d(state)
        self.assertNotEqual(state.current_piece.rotation, rot_before)

    def test_4d_greedy_key_prioritizes_clear_completion_then_holes(self) -> None:
        dims = (2, 4, 2, 1)
        gravity_axis = 1

        # Completion beats hole minimization when cleared layers are equal.
        more_complete_more_holes = {
            (0, 1, 0, 0),
            (1, 1, 0, 0),
        }
        less_complete_fewer_holes = {
            (0, 2, 0, 0),
            (1, 3, 0, 0),
        }
        key_more_complete = greedy_key_4d(
            {coord: 1 for coord in more_complete_more_holes},
            dims=dims,
            gravity_axis=gravity_axis,
            cleared=0,
            game_over=False,
        )
        key_less_complete = greedy_key_4d(
            {coord: 1 for coord in less_complete_fewer_holes},
            dims=dims,
            gravity_axis=gravity_axis,
            cleared=0,
            game_over=False,
        )
        self.assertGreater(key_more_complete, key_less_complete)

        # Any layer clear beats non-clear outcomes.
        clear_with_holes = {
            (0, 1, 0, 0),
            (0, 3, 0, 0),
        }
        clean_no_clear = {
            (0, 2, 0, 0),
            (0, 3, 0, 0),
        }
        key_clear = greedy_key_4d(
            {coord: 1 for coord in clear_with_holes},
            dims=dims,
            gravity_axis=gravity_axis,
            cleared=1,
            game_over=False,
        )
        key_no_clear = greedy_key_4d(
            {coord: 1 for coord in clean_no_clear},
            dims=dims,
            gravity_axis=gravity_axis,
            cleared=0,
            game_over=False,
        )
        self.assertGreater(key_clear, key_no_clear)

    def test_4d_planner_prefers_placement_that_clears_a_plane(self) -> None:
        cfg = GameConfigND(
            dims=(3, 5, 2, 2), gravity_axis=1, piece_set_id=PIECE_SET_4D_DEBUG
        )
        state = GameStateND(config=cfg, board=BoardND(cfg.dims), rng=random.Random(0))
        state.board.cells.clear()

        y = cfg.dims[cfg.gravity_axis] - 1
        # Fill the bottom 3D layer except two adjacent x-cells at (z=0, w=0).
        for x in range(cfg.dims[0]):
            for z in range(cfg.dims[2]):
                for w in range(cfg.dims[3]):
                    if (x, z, w) in {(1, 0, 0), (2, 0, 0)}:
                        continue
                    state.board.cells[(x, y, z, w)] = 9

        shape = PieceShapeND(
            name="domino_x_4d",
            blocks=((0, 0, 0, 0), (1, 0, 0, 0)),
            color_id=3,
        )
        state.current_piece = ActivePieceND.from_shape(shape, (1, -2, 0, 0))

        for budget_ms in (None, 1):
            plan = plan_best_nd_move(state, budget_ms=budget_ms)
            if plan is None:
                self.fail("expected a valid 4D bot plan")
            _cells_after, cleared, game_over = simulate_lock_board(
                state,
                plan.final_piece,
            )
            self.assertFalse(game_over)
            self.assertEqual(cleared, 1)

    def test_bot_hard_drops_after_configured_soft_drops_2d(self) -> None:
        cfg = GameConfig(width=10, height=20, piece_set=PIECE_SET_2D_DEBUG)
        state = GameState(
            config=cfg, board=BoardND((cfg.width, cfg.height)), rng=random.Random(0)
        )
        state.board.cells.clear()
        state.current_piece = ActivePiece2D(
            PieceShape2D("domino", [(0, 0), (1, 0)], color_id=8),
            pos=(4, 0),
            rotation=0,
        )

        bot = PlayBotController(
            mode=BotMode.AUTO, action_interval_ms=0, hard_drop_after_soft_drops=2
        )
        # Freeze target so only descent behavior is tested.
        bot._update_assist_2d = lambda _state: None  # type: ignore[method-assign]
        bot._target_rot_2d = state.current_piece.rotation
        bot._target_x_2d = state.current_piece.pos[0]

        before_cells = len(state.board.cells)
        bot._step_piece_2d(state)
        self.assertEqual(len(state.board.cells), before_cells)
        bot._step_piece_2d(state)
        self.assertEqual(len(state.board.cells), before_cells)
        bot._step_piece_2d(state)
        self.assertGreater(len(state.board.cells), before_cells)

    def test_bot_hard_drops_after_configured_soft_drops_nd(self) -> None:
        cfg = GameConfigND(
            dims=(4, 8, 2, 1), gravity_axis=1, piece_set_id=PIECE_SET_4D_DEBUG
        )
        state = GameStateND(config=cfg, board=BoardND(cfg.dims), rng=random.Random(0))
        state.board.cells.clear()
        shape = PieceShapeND(
            name="domino_x_4d",
            blocks=((0, 0, 0, 0), (1, 0, 0, 0)),
            color_id=3,
        )
        state.current_piece = ActivePieceND.from_shape(shape, (1, 0, 0, 0))

        bot = PlayBotController(
            mode=BotMode.AUTO, action_interval_ms=0, hard_drop_after_soft_drops=2
        )
        # Freeze target so only descent behavior is tested.
        bot._update_assist_nd = lambda _state: None  # type: ignore[method-assign]
        bot._target_blocks_nd = tuple(
            sorted(tuple(block) for block in state.current_piece.rel_blocks)
        )
        bot._target_lateral_nd = (
            state.current_piece.pos[0],
            state.current_piece.pos[2],
            state.current_piece.pos[3],
        )
        bot._rotation_plan_nd = []

        before_cells = len(state.board.cells)
        bot._step_piece_nd(state)
        self.assertEqual(len(state.board.cells), before_cells)
        bot._step_piece_nd(state)
        self.assertEqual(len(state.board.cells), before_cells)
        bot._step_piece_nd(state)
        self.assertGreater(len(state.board.cells), before_cells)

    def test_learning_mode_deepens_profile_on_low_clear_rate(self) -> None:
        bot = PlayBotController(
            mode=BotMode.LEARN,
            planner_profile=BotPlannerProfile.BALANCED,
            planning_budget_ms=16,
        )
        with (
            mock.patch(
                "tet4d.ai.playbot.controller.playbot_learning_mode_enabled",
                return_value=True,
            ),
            mock.patch(
                "tet4d.ai.playbot.controller.playbot_learning_review_pieces",
                return_value=2,
            ),
            mock.patch(
                "tet4d.ai.playbot.controller.playbot_learning_clear_rate_thresholds",
                return_value=(0.2, 0.8),
            ),
        ):
            bot._learn_on_piece_transition(lines_cleared=0, ndim=2, dims=(10, 20))
            bot._learn_on_piece_transition(lines_cleared=0, ndim=2, dims=(10, 20))
            bot._learn_on_piece_transition(lines_cleared=0, ndim=2, dims=(10, 20))
        self.assertEqual(bot.planner_profile, BotPlannerProfile.DEEP)

    def test_learning_mode_relaxes_profile_on_high_clear_rate(self) -> None:
        bot = PlayBotController(
            mode=BotMode.LEARN,
            planner_profile=BotPlannerProfile.DEEP,
            planning_budget_ms=24,
        )
        with (
            mock.patch(
                "tet4d.ai.playbot.controller.playbot_learning_mode_enabled",
                return_value=True,
            ),
            mock.patch(
                "tet4d.ai.playbot.controller.playbot_learning_review_pieces",
                return_value=2,
            ),
            mock.patch(
                "tet4d.ai.playbot.controller.playbot_learning_clear_rate_thresholds",
                return_value=(0.2, 0.8),
            ),
        ):
            bot._learn_on_piece_transition(lines_cleared=0, ndim=2, dims=(10, 20))
            bot._learn_on_piece_transition(lines_cleared=1, ndim=2, dims=(10, 20))
            bot._learn_on_piece_transition(lines_cleared=2, ndim=2, dims=(10, 20))
        self.assertEqual(bot.planner_profile, BotPlannerProfile.BALANCED)


if __name__ == "__main__":
    unittest.main()
