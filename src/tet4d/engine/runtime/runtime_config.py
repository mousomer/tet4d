from __future__ import annotations

from copy import deepcopy
from functools import cache, lru_cache
from pathlib import Path
from typing import Any, NamedTuple

from .project_config import (
    playbot_history_file_default_path,
    playbot_history_file_default_relative,
    project_root_path,
    resolve_state_relative_path,
)
from .runtime_config_validation_gameplay import (
    validate_audio_sfx_payload,
    validate_gameplay_tuning_payload,
)
from .runtime_config_validation_playbot import validate_playbot_policy_payload
from .settings_schema import read_json_object_or_raise

CONFIG_DIR = project_root_path() / "config"
GAMEPLAY_TUNING_FILE = CONFIG_DIR / "gameplay" / "tuning.json"
PLAYBOT_POLICY_FILE = CONFIG_DIR / "playbot" / "policy.json"
AUDIO_SFX_FILE = CONFIG_DIR / "audio" / "sfx.json"
DEFAULT_PLAYBOT_HISTORY_FILE = playbot_history_file_default_relative()


def _read_json_payload(path: Path) -> dict[str, Any]:
    return read_json_object_or_raise(path)


def _dimension_bucket_key(ndim: int) -> str:
    if ndim <= 2:
        return "2d"
    if ndim == 3:
        return "3d"
    return "4d_plus"


def _normalized_name(value: str) -> str:
    return value.strip().lower()


def _bucket_lookup(mapping: dict[str, Any], ndim: int) -> Any:
    return mapping[_dimension_bucket_key(ndim)]


@lru_cache(maxsize=1)
def _gameplay_tuning() -> dict[str, Any]:
    payload = _read_json_payload(GAMEPLAY_TUNING_FILE)
    return validate_gameplay_tuning_payload(payload)


@lru_cache(maxsize=1)
def _playbot_policy() -> dict[str, Any]:
    payload = _read_json_payload(PLAYBOT_POLICY_FILE)
    return validate_playbot_policy_payload(payload)


@lru_cache(maxsize=1)
def _audio_sfx() -> dict[str, Any]:
    payload = _read_json_payload(AUDIO_SFX_FILE)
    return validate_audio_sfx_payload(payload)


def gameplay_tuning_payload() -> dict[str, Any]:
    return deepcopy(_gameplay_tuning())


def speed_curve_for_dimension(dimension: int) -> tuple[int, int]:
    config = _gameplay_tuning()["speed_curve"]
    key = _dimension_bucket_key(dimension)
    return config[key]["base_ms"], config[key]["min_ms"]


def challenge_prefill_ratio(dimension: int) -> float:
    challenge = _gameplay_tuning()["challenge_prefill"]
    if dimension <= 2:
        return challenge["2d_fill_ratio"]
    return challenge["nd_fill_ratio"]


def assist_bot_factor(mode_name: str) -> float:
    factors = _gameplay_tuning()["assist_scoring"]["bot_factors"]
    normalized = _normalized_name(mode_name)
    return float(factors.get(normalized, factors["off"]))


def assist_grid_factor(mode_name: str) -> float:
    factors = _gameplay_tuning()["assist_scoring"]["grid_factors"]
    normalized = _normalized_name(mode_name)
    return float(factors.get(normalized, factors["off"]))


def kick_level_names() -> tuple[str, ...]:
    return tuple(_gameplay_tuning()["rotation_kicks"]["level_order"])


def kick_default_level() -> str:
    return str(_gameplay_tuning()["rotation_kicks"]["default_level"])


def normalize_kick_level_name(level_name: object) -> str:
    if isinstance(level_name, str):
        normalized = _normalized_name(level_name)
    else:
        normalized = ""
    if normalized in kick_level_names():
        return normalized
    return kick_default_level()


def kick_level_index_from_id(level_name: object) -> int:
    names = kick_level_names()
    normalized = normalize_kick_level_name(level_name)
    try:
        return names.index(normalized)
    except ValueError:
        return 0


def assist_kick_factor(level_name: str) -> float:
    factors = _gameplay_tuning()["assist_scoring"]["kick_factors"]
    normalized = normalize_kick_level_name(level_name)
    return float(factors.get(normalized, factors[kick_default_level()]))


@cache
def rotation_kick_candidate_offsets(level_name: object) -> tuple[tuple[int, int], ...]:
    kicks = _gameplay_tuning()["rotation_kicks"]
    normalized = normalize_kick_level_name(level_name)
    count = int(kicks["level_candidates"][normalized])
    offsets = kicks["candidate_offsets"]
    return tuple(offsets[:count])


def assist_speed_formula() -> tuple[float, float, int, int]:
    speed = _gameplay_tuning()["assist_scoring"]["speed"]
    return (
        float(speed["base"]),
        float(speed["per_level"]),
        int(speed["min_level"]),
        int(speed["max_level"]),
    )


def assist_combined_bounds() -> tuple[float, float]:
    combined = _gameplay_tuning()["assist_scoring"]["combined"]
    return float(combined["min"]), float(combined["max"])


def grid_mode_cycle_names() -> tuple[str, ...]:
    return tuple(_gameplay_tuning()["grid_modes"]["cycle"])


def grid_mode_fallback_name() -> str:
    return str(_gameplay_tuning()["grid_modes"]["fallback"])


def clear_scoring_multi_layer_bonus(cleared_count: int) -> int:
    if int(cleared_count) < 2:
        return 0
    tiers = _gameplay_tuning()["clear_scoring"]["multi_layer_bonus"]
    if int(cleared_count) == 2:
        return int(tiers["2"])
    if int(cleared_count) == 3:
        return int(tiers["3"])
    if int(cleared_count) == 4:
        return int(tiers["4"])
    return int(tiers["5_plus"])


def clear_scoring_board_clear_bonus() -> int:
    return int(_gameplay_tuning()["clear_scoring"]["board_clear_bonus"])


def clear_scoring_layer_size_weighting() -> tuple[bool, int]:
    layer_size_weighting = _gameplay_tuning()["clear_scoring"]["layer_size_weighting"]
    return (
        bool(int(layer_size_weighting["enabled"])),
        int(layer_size_weighting["reference_plane_cells"]),
    )


def playbot_budget_table_for_ndim(ndim: int) -> tuple[int, int, int, int]:
    bucket = _bucket_lookup(_playbot_policy()["budget_ms"], ndim)
    return bucket["fast"], bucket["balanced"], bucket["deep"], bucket["ultra"]


def playbot_board_size_scaling_policy_for_ndim(
    ndim: int,
) -> tuple[int, float, float, float]:
    scaling = _playbot_policy()["board_size_scaling"]
    return (
        int(_bucket_lookup(scaling["reference_cells"], ndim)),
        float(scaling["min_scale"]),
        float(scaling["max_scale"]),
        float(scaling["exponent"]),
    )


def playbot_clamp_policy() -> tuple[int, int, int, int]:
    clamp = _playbot_policy()["clamp"]
    return (
        clamp["floor_divisor"],
        clamp["floor_min"],
        clamp["ceil_multiplier"],
        clamp["ceil_min"],
    )


def playbot_lookahead_depth(ndim: int, profile_name: str) -> int:
    depth = _playbot_policy()["lookahead"]["depth"]
    normalized = _normalized_name(profile_name)
    if normalized == "fast":
        return depth["fast"]
    if ndim >= 4:
        return depth["all_4d_plus"]
    if normalized == "ultra":
        return depth["ultra_2d_3d"]
    if normalized == "deep":
        return depth["deep_2d_3d"]
    return depth["balanced_2d_3d"]


def playbot_lookahead_top_k(ndim: int, profile_name: str, depth_value: int) -> int:
    top_k = _playbot_policy()["lookahead"]["top_k"]
    if depth_value <= 1:
        return top_k["depth_lte_one"]
    normalized = _normalized_name(profile_name)
    if ndim <= 2:
        if normalized == "ultra":
            return top_k["ultra_2d"]
        if normalized == "deep":
            return top_k["deep_2d"]
        return top_k["balanced_2d"]
    if normalized == "ultra":
        return top_k["ultra_3d_plus"]
    if normalized == "deep":
        return top_k["deep_3d_plus"]
    return top_k["balanced_3d_plus"]


def playbot_adaptive_fallback_enabled() -> bool:
    return bool(_playbot_policy()["adaptive_fallback"]["enabled"])


def playbot_adaptive_lookahead_min_budget_ms(ndim: int) -> int:
    lookup = _playbot_policy()["adaptive_fallback"]["lookahead_min_budget_ms"]
    return int(_bucket_lookup(lookup, ndim))


def playbot_adaptive_candidate_cap_for_ndim(ndim: int) -> tuple[float, int, int]:
    cap_obj = _bucket_lookup(
        _playbot_policy()["adaptive_fallback"]["candidate_cap"], ndim
    )
    return float(cap_obj["per_ms"]), int(cap_obj["min"]), int(cap_obj["max"])


def playbot_deadline_safety_ms() -> float:
    return float(_playbot_policy()["adaptive_fallback"]["deadline_safety_ms"])


def playbot_auto_algorithm_policy_for_ndim(
    ndim: int,
) -> tuple[float, float, float, float]:
    auto_obj = _playbot_policy()["auto_algorithm"]
    key = _dimension_bucket_key(ndim)
    return (
        float(auto_obj["greedy_bias"][key]),
        float(auto_obj["density_weight"]),
        float(auto_obj["lines_cleared_weight"]),
        float(auto_obj["threshold"]),
    )


def playbot_benchmark_p95_thresholds() -> dict[str, float]:
    thresholds = _playbot_policy()["benchmark"]["p95_threshold_ms"]
    return {
        "2d": float(thresholds["2d"]),
        "3d": float(thresholds["3d"]),
        "4d": float(thresholds["4d"]),
    }


def playbot_benchmark_history_file() -> Path:
    raw = _playbot_policy()["benchmark"]["history_file"]
    default_path = playbot_history_file_default_path()
    text = str(raw).strip()
    if not text:
        return default_path
    return resolve_state_relative_path(
        text,
        default_relative=DEFAULT_PLAYBOT_HISTORY_FILE,
    )


class EvaluationWeights(NamedTuple):
    clear: int
    height: float
    holes: float
    roughness: float
    peak: float
    terminal_penalty: float


def playbot_evaluation_weights(kind: str) -> EvaluationWeights:
    policy = _playbot_policy()["evaluation"]
    return EvaluationWeights(
        **policy[kind], terminal_penalty=policy["terminal_penalty"]
    )


class ActionInterval(NamedTuple):
    factor_base: float
    factor_step: float
    factor_floor: float
    minimum_ms: int


def playbot_action_interval() -> ActionInterval:
    return ActionInterval(**_playbot_policy()["action_interval"])


def playbot_default_hard_drop_after_soft_drops() -> int:
    return int(_playbot_policy()["controller"]["hard_drop_after_soft_drops"])


def playbot_learning_mode_policy() -> tuple[bool, int, float, float]:
    learning = _playbot_policy()["learning_mode"]
    return (
        bool(learning["enabled"]),
        int(learning["review_pieces"]),
        float(learning["deepen_below_clear_rate"]),
        float(learning["relax_above_clear_rate"]),
    )


def playbot_dry_run_fallback_budget(budget_ms: int) -> int:
    policy = _playbot_policy()["dry_run"]
    return max(policy["fallback_minimum_ms"], budget_ms * policy["fallback_multiplier"])


def playbot_dry_run_defaults() -> tuple[int, int]:
    dry_run = _playbot_policy()["dry_run"]
    return int(dry_run["default_pieces"]), int(dry_run["default_seed"])


def audio_event_specs() -> dict[str, tuple[float, int, float]]:
    events = _audio_sfx()["events"]
    specs: dict[str, tuple[float, int, float]] = {}
    for event_name, spec in events.items():
        specs[event_name] = (
            float(spec["frequency_hz"]),
            int(spec["duration_ms"]),
            float(spec["amplitude"]),
        )
    return specs


def speed_curve_exponent_for_dimension(dimension: int) -> float:
    return float(
        _bucket_lookup(_gameplay_tuning()["speed_curve"], dimension)["exponent"]
    )
