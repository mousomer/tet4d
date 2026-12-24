"""Independent regression cases. Do not derive expected results from shipped settings."""

SPEED_CURVES = {2: (1000, 80), 3: (1350, 110), 4: (1700, 140)}
CLEAR_BONUSES = {0: 0, 1: 0, 2: 80, 3: 240, 4: 600, 8: 900}
BOARD_CLEAR_BONUS = 1500
LAYER_WEIGHTING = (True, 10)
PLAYBOT_BUDGETS = {2: (5, 10, 18, 24), 3: (10, 20, 34, 48), 4: (16, 32, 50, 72)}
HARD_DROP_AFTER = 4
LEARNING_POLICY = (True, 8, 0.1, 0.45)
DRY_RUN_DEFAULTS = (160, 1337)
FALLBACK_BUDGETS = {1: 128, 80: 160}
BOARD_FEATURES = {
    "cleared": 2,
    "aggregate_height": 3,
    "holes": 2,
    "roughness": 5,
    "max_height": 4,
}
BOARD_SCORES = {"2d": 19894, "nd": 23890.1}
TERMINAL_PENALTY = 1e9
GRAVITY_MS = (1, 80, 999, 1700)
# Rows include speeds below and above the supported range, starting at -1.
FIRST_SPEED = -1
ACTION_INTERVALS_MS = (
    (20, 92, 1148, 1954),
    (20, 92, 1148, 1954),
    (20, 92, 1148, 1954),
    (20, 84, 1048, 1785),
    (20, 76, 949, 1615),
    (20, 68, 849, 1445),
    (20, 60, 749, 1275),
    (20, 51, 649, 1104),
    (20, 43, 549, 934),
    (20, 36, 449, 764),
    (20, 28, 349, 595),
    (20, 20, 249, 425),
    (20, 20, 249, 425),
    (20, 20, 249, 425),
)
TREND_EVENT = {"placement_quality_score": 0.5, "board_health_score": 0.5}
TREND_CASES = ((-0.016, "down"), (-0.015, "flat"), (0.015, "flat"), (0.016, "up"))
FACE_ALPHA = ((0.0, (0, 70)), (0.5, (128, 158)), (1.0, (255, 255)))
CELL_SELECTION = (
    ((0, 0), 1, None, 0, 1907307517),
    ((1, -2, 3), 4, 0, 1337, 2828262755),
    ((0, 1, 1, 1), 2, 3, 42, 1939495171),
)
SEED_CELLS = (((0, 1, 1, 1), 2, "A"), ((1, 1, 1, 2), 3, "B"), ((2, 2, 1, 3), 4, "C"))
BOARD_SHAPE = (4, 4, 4, 4)
ENDGAME_PRESET = "wrap_all"
ENDGAME_SETTINGS = {
    "boundary_response": "bounce",
    "collision_mode": "no_collision",
    "endgame_live_cell_fraction": 1.0,
    "sound_enabled": False,
}
ENDGAME_SEED = 2222
OTHER_SEED = 2223
FRAME_COUNT = 5
FRAME_MS = 120.0

UI_COPY_SECTIONS = (
    "explosion_rows",
    "leaderboard_columns",
    "launcher",
    "settings_hub",
    "keybindings_menu",
    "bot_options",
    "setup_menu",
)
MODES = ("2d", "3d", "4d")
GRID_MODES = ("off", "bottom_boundary", "edge", "full", "helper", "all_boundaries")
EXPLOSION_CYCLES = {
    "snapshot_source_id": (
        "single_piece",
        "single_cell",
        "piece_change",
        "inherited_current_state",
    ),
    "view_mode": ("board_native", "projection_reference"),
    "grid_mode": GRID_MODES,
    "shadow_mode": ("off", "bottom_boundary", "all_boundaries"),
    "w_movement_animation_style": ("fade", "box_size"),
    "unknown": (),
}
PROBE_VIEW = (240, 240)
PROBE_CELL_SIZE = 10
PROBE_AXES = (0, 1)
PROBE_LENGTH = 15
PROBE_CENTERS = (
    (55, 5),
    (65, 5),
    (75, 5),
    (85, 5),
    (95, 5),
    (105, 5),
    (115, 5),
    (125, 5),
    (135, 5),
    (145, 5),
)
