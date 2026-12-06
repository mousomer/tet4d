from __future__ import annotations

from typing import Any

from tet4d.engine.gameplay.rotation_anim import (
    ROTATION_ANIMATION_MODE_CELLWISE_SLIDING,
    ROTATION_ANIMATION_MODE_RIGID_PIECE_ROTATION,
)
from tet4d.engine.runtime.endgame_presets import (
    ENDGAME_BOUNDARY_RESPONSE_ESCAPE,
    ENDGAME_PARTICLE_COLLISIONS_OFF,
    ENDGAME_PRESET_DEFAULT_ORBIT,
    normalize_endgame_boundary_response,
    normalize_endgame_particle_collisions,
    normalize_endgame_preset_id,
    resolve_endgame_interaction_axes,
)

from .. import settings_schema as _settings_schema
from ..runtime_config import kick_level_names
from ..settings_sanitize import (
    analytics_settings_from_payload,
    audio_settings_from_payload,
    display_settings_from_payload,
)
from ..settings_schema import (
    MODE_KEYS,
    clamp_animation_duration_ms,
    clamp_endgame_speed_percent,
    clamp_game_seed,
    clamp_lines_per_level,
    clamp_toggle_index,
)
from .store import mode_settings_view

_MODE_KEYS = set(MODE_KEYS)
_KICK_LEVEL_NAMES = kick_level_names()
_ROTATION_ANIMATION_MODE_VALUES = (
    ROTATION_ANIMATION_MODE_CELLWISE_SLIDING,
    ROTATION_ANIMATION_MODE_RIGID_PIECE_ROTATION,
)
_SHARED_GAMEPLAY_SPECS: tuple[tuple[str, Any, Any], ...] = (
    ("random_mode_index", clamp_toggle_index, 0),
    ("topology_advanced", clamp_toggle_index, 0),
    ("kick_level_index", None, 0),
    ("endgame_preset_id", None, ENDGAME_PRESET_DEFAULT_ORBIT),
    ("endgame_boundary_response", None, ENDGAME_BOUNDARY_RESPONSE_ESCAPE),
    ("endgame_particle_collisions", None, ENDGAME_PARTICLE_COLLISIONS_OFF),
    ("endgame_relic_speed_percent", clamp_endgame_speed_percent, 100),
    ("endgame_shatter_speed_percent", clamp_endgame_speed_percent, 100),
    ("auto_speedup_enabled", clamp_toggle_index, None),
    ("lines_per_level", clamp_lines_per_level, None),
    (
        "rotation_animation_mode",
        None,
        ROTATION_ANIMATION_MODE_RIGID_PIECE_ROTATION,
    ),
    ("rotation_animation_duration_ms_2d", clamp_animation_duration_ms, 300),
    ("rotation_animation_duration_ms_nd", clamp_animation_duration_ms, 300),
    ("translation_animation_duration_ms", clamp_animation_duration_ms, 120),
)


OVERLAY_TRANSPARENCY_MIN = _settings_schema.OVERLAY_TRANSPARENCY_MIN
OVERLAY_TRANSPARENCY_MAX = _settings_schema.OVERLAY_TRANSPARENCY_MAX
OVERLAY_TRANSPARENCY_STEP = _settings_schema.OVERLAY_TRANSPARENCY_STEP
GAME_SEED_MIN = _settings_schema.GAME_SEED_MIN
GAME_SEED_MAX = _settings_schema.GAME_SEED_MAX
GAME_SEED_STEP = _settings_schema.GAME_SEED_STEP
ANIMATION_DURATION_MS_MIN = _settings_schema.ANIMATION_DURATION_MS_MIN
ANIMATION_DURATION_MS_MAX = _settings_schema.ANIMATION_DURATION_MS_MAX
ANIMATION_DURATION_MS_STEP = _settings_schema.ANIMATION_DURATION_MS_STEP


def clamp_kick_level_index(value: Any, *, default: int = 0) -> int:
    max_index = max(0, len(_KICK_LEVEL_NAMES) - 1)
    if isinstance(value, bool) or not isinstance(value, int):
        numeric = int(default)
    else:
        numeric = int(value)
    return max(0, min(max_index, numeric))


def normalize_mode_key(mode_key: str) -> str:
    normalized = str(mode_key).strip().lower()
    if normalized not in _MODE_KEYS:
        raise ValueError("mode_key must be one of: 2d, 3d, 4d")
    return normalized


def normalize_rotation_animation_mode(
    value: Any,
    *,
    default: str = ROTATION_ANIMATION_MODE_RIGID_PIECE_ROTATION,
) -> str:
    normalized = str(value).strip().lower()
    if normalized not in _ROTATION_ANIMATION_MODE_VALUES:
        return str(default)
    return normalized


def coerce_shared_gameplay_settings(
    raw: dict[str, Any],
    *,
    defaults: dict[str, Any] | None = None,
    mode_key: str = MODE_KEYS[0],
) -> dict[str, Any]:
    if defaults is None:
        from ..menu_config import progression_defaults_for_mode

        enabled, clears = progression_defaults_for_mode(normalize_mode_key(mode_key))
        progression_defaults = {
            "auto_speedup_enabled": enabled,
            "lines_per_level": clears,
        }
    else:
        progression_defaults = defaults
    normalized: dict[str, Any] = {}
    legacy_boundary_response, legacy_particle_collisions = (
        resolve_endgame_interaction_axes(
            boundary_response=raw.get("endgame_boundary_response"),
            particle_collisions=raw.get("endgame_particle_collisions"),
            legacy_mode=raw.get("endgame_interaction_mode"),
            default_boundary_response=str(
                defaults.get(
                    "endgame_boundary_response",
                    ENDGAME_BOUNDARY_RESPONSE_ESCAPE,
                )
            )
            if defaults is not None
            else ENDGAME_BOUNDARY_RESPONSE_ESCAPE,
            default_particle_collisions=str(
                defaults.get(
                    "endgame_particle_collisions",
                    ENDGAME_PARTICLE_COLLISIONS_OFF,
                )
            )
            if defaults is not None
            else ENDGAME_PARTICLE_COLLISIONS_OFF,
        )
    )
    for setting_name, clamp_fn, fallback in _SHARED_GAMEPLAY_SPECS:
        default_value = defaults[setting_name] if defaults is not None else fallback
        if default_value is None and setting_name in {
            "auto_speedup_enabled",
            "lines_per_level",
        }:
            default_value = progression_defaults[setting_name]
        if setting_name == "kick_level_index":
            normalized[setting_name] = int(
                clamp_kick_level_index(raw.get(setting_name), default=default_value)
            )
            continue
        if setting_name == "endgame_preset_id":
            normalized[setting_name] = normalize_endgame_preset_id(
                raw.get(setting_name),
                default=str(default_value),
            )
            continue
        if setting_name == "endgame_boundary_response":
            normalized[setting_name] = normalize_endgame_boundary_response(
                legacy_boundary_response,
                default=str(default_value),
            )
            continue
        if setting_name == "endgame_particle_collisions":
            normalized[setting_name] = normalize_endgame_particle_collisions(
                legacy_particle_collisions,
                default=str(default_value),
            )
            continue
        if setting_name == "rotation_animation_mode":
            normalized[setting_name] = normalize_rotation_animation_mode(
                raw.get(setting_name),
                default=str(default_value),
            )
            continue
        normalized[setting_name] = int(
            clamp_fn(
                raw.get(setting_name),
                default=default_value,
            )
        )
    return normalized


def display_settings_for_payload(
    payload: dict[str, Any],
    *,
    default_payload: dict[str, Any],
    defaults: Any,
) -> dict[str, Any]:
    return display_settings_from_payload(
        payload,
        default_payload=default_payload,
        defaults=defaults,
    )


def audio_settings_for_payload(
    payload: dict[str, Any],
    *,
    default_payload: dict[str, Any],
) -> dict[str, Any]:
    return audio_settings_from_payload(
        payload,
        default_payload=default_payload,
    )


def analytics_settings_for_payload(
    payload: dict[str, Any],
    *,
    default_payload: dict[str, Any],
) -> dict[str, Any]:
    return analytics_settings_from_payload(
        payload,
        default_payload=default_payload,
    )


def global_game_seed_from_payload(payload: dict[str, Any], *, default: int) -> int:
    raw_seed = mode_settings_view(payload.get("settings"), "2d").get("game_seed")
    return clamp_game_seed(raw_seed, default=default)


def mode_shared_gameplay_settings_from_payload(
    payload: dict[str, Any],
    *,
    mode_key: str,
    defaults: dict[str, Any],
) -> dict[str, Any]:
    mode_settings = mode_settings_view(payload.get("settings"), mode_key)
    return coerce_shared_gameplay_settings(
        mode_settings, defaults=defaults, mode_key=mode_key
    )
