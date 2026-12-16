from __future__ import annotations

from typing import Any

from tet4d.engine.core.rules.initial_speed import clamp_initial_speed

from ..core.rng import RNG_MODE_OPTIONS
from ..gameplay.topology import TOPOLOGY_MODE_OPTIONS
from .runtime_config import kick_level_names
from .settings_schema import (
    BOT_ALGORITHM_NAMES,
    BOT_MODE_NAMES,
    BOT_PROFILE_NAMES,
    MODE_KEY_SET,
    PROFILE_NAME_RE,
    RuntimeSettingDefaults,
    clamp_animation_duration_ms,
    clamp_endgame_speed_percent,
    clamp_game_seed,
    clamp_lines_per_level,
    clamp_overlay_transparency,
    normalize_windowed_size,
)


def _normalized_id(value: object) -> str:
    if isinstance(value, str):
        return value.strip().lower()
    return ""


def _safe_index_from_id(value: object, options: tuple[str, ...]) -> int | None:
    normalized = _normalized_id(value)
    if not normalized:
        return None
    try:
        return options.index(normalized)
    except ValueError:
        return None


def _normalize_semantic_id_pair(
    merged_mode: dict[str, Any],
    *,
    index_key: str,
    id_key: str,
    options: tuple[str, ...],
    default_index: int,
    default_id: str,
    prefer_id: bool,
) -> None:
    """
    Canonical persisted field is the semantic id_key.
    Legacy index_key remains as a compatibility shadow and runtime-facing index.
    """

    id_value = merged_mode.get(id_key)
    index_value = merged_mode.get(index_key)

    if prefer_id:
        resolved_index = _safe_index_from_id(id_value, options)
        if resolved_index is not None:
            merged_mode[index_key] = resolved_index
            merged_mode[id_key] = options[resolved_index]
            return

    raw_index = (
        int(index_value)
        if isinstance(index_value, int) and not isinstance(index_value, bool)
        else int(default_index)
    )
    if options:
        safe_index = max(0, min(len(options) - 1, raw_index))
        merged_mode[index_key] = safe_index
        merged_mode[id_key] = options[safe_index]
        return

    merged_mode[index_key] = raw_index
    merged_mode[id_key] = default_id


def _normalize_mode_attr_value(
    attr_name: str,
    *,
    value: object,
    default_value: object,
    defaults: RuntimeSettingDefaults,
) -> object:
    if isinstance(default_value, bool):
        return _normalize_bool_setting(value, default=bool(default_value))
    if isinstance(default_value, int) and not isinstance(default_value, bool):
        return _normalize_int_setting(
            attr_name,
            value=value,
            default_value=int(default_value),
            defaults=defaults,
        )
    if not isinstance(value, type(default_value)):
        return default_value
    return value


def _normalize_bool_setting(value: object, *, default: bool) -> bool:
    if isinstance(value, bool):
        return value
    if isinstance(value, int) and not isinstance(value, bool):
        return bool(value)
    return default


def _normalize_int_setting(
    attr_name: str,
    *,
    value: object,
    default_value: int,
    defaults: RuntimeSettingDefaults,
) -> int:
    if isinstance(value, bool) or not isinstance(value, int):
        return default_value
    if attr_name == "game_seed":
        return clamp_game_seed(value, default=defaults.game_seed)
    if attr_name == "speed_level":
        return clamp_initial_speed(value)
    if attr_name == "bot_speed_level":
        return max(1, min(10, int(value)))
    if attr_name == "lines_per_level":
        return clamp_lines_per_level(value, default=default_value)
    if attr_name in (
        "rotation_animation_duration_ms_2d",
        "rotation_animation_duration_ms_nd",
        "translation_animation_duration_ms",
    ):
        return clamp_animation_duration_ms(value, default=default_value)
    if attr_name in (
        "endgame_relic_speed_percent",
        "endgame_shatter_speed_percent",
    ):
        return clamp_endgame_speed_percent(value, default=default_value)
    return value


def _should_prefer_semantic_id(
    merged_mode: dict[str, Any],
    *,
    index_key: str,
    id_key: str,
    default_id: str,
    default_index: int,
) -> bool:
    raw_id = merged_mode.get(id_key)
    if isinstance(raw_id, str) and raw_id.strip():
        return raw_id.strip().lower() != default_id
    raw_index = merged_mode.get(index_key)
    if isinstance(raw_index, int) and not isinstance(raw_index, bool):
        return int(raw_index) == default_index
    return False


def _normalize_semantic_pairs_for_mode(
    merged_mode: dict[str, Any],
    mode_defaults: dict[str, Any],
    *,
    pairs: tuple[tuple[str, str, tuple[str, ...]], ...],
) -> None:
    for index_key, id_key, options in pairs:
        if index_key not in merged_mode and id_key not in merged_mode:
            continue
        default_index = int(mode_defaults.get(index_key, 0))
        default_id = str(mode_defaults.get(id_key, options[0] if options else ""))
        _normalize_semantic_id_pair(
            merged_mode,
            index_key=index_key,
            id_key=id_key,
            options=options,
            default_index=default_index,
            default_id=default_id,
            prefer_id=_should_prefer_semantic_id(
                merged_mode,
                index_key=index_key,
                id_key=id_key,
                default_id=str(default_id).strip().lower(),
                default_index=default_index,
            ),
        )


def ensure_default_settings_payload(
    payload: dict[str, Any],
    *,
    defaults: RuntimeSettingDefaults,
) -> dict[str, Any]:
    payload.setdefault("display", {})
    display = payload["display"]
    if isinstance(display, dict):
        windowed_size = display.get("windowed_size")
        if (
            not isinstance(windowed_size, list)
            or len(windowed_size) != 2
            or any(isinstance(v, bool) or not isinstance(v, int) for v in windowed_size)
        ):
            display["windowed_size"] = [
                defaults.windowed_size[0],
                defaults.windowed_size[1],
            ]
        display["overlay_transparency"] = clamp_overlay_transparency(
            display.get("overlay_transparency"),
            default=defaults.overlay_transparency,
        )
    payload.setdefault("analytics", {"score_logging_enabled": False})
    analytics = payload.get("analytics")
    if not isinstance(analytics, dict):
        payload["analytics"] = {"score_logging_enabled": False}
    elif not isinstance(analytics.get("score_logging_enabled"), bool):
        analytics["score_logging_enabled"] = False
    payload.setdefault("explosion_defaults", {})
    return payload


def _merge_named_sections(
    payload: dict[str, Any],
    loaded: dict[str, Any],
    *,
    section_names: tuple[str, ...],
) -> None:
    for section in section_names:
        target = payload.get(section)
        incoming = loaded.get(section)
        if isinstance(target, dict) and isinstance(incoming, dict):
            target.update(incoming)


def _merge_explosion_defaults(
    payload: dict[str, Any],
    loaded: dict[str, Any],
) -> None:
    incoming_explosion_defaults = loaded.get("explosion_defaults")
    target_explosion_defaults = payload.get("explosion_defaults")
    if not isinstance(target_explosion_defaults, dict) or not isinstance(
        incoming_explosion_defaults, dict
    ):
        return
    for mode_key, mode_payload in incoming_explosion_defaults.items():
        if mode_key in target_explosion_defaults and isinstance(mode_payload, dict):
            target_explosion_defaults[mode_key].update(mode_payload)


def merge_loaded_payload(payload: dict[str, Any], loaded: dict[str, Any]) -> None:
    for key in ("version", "active_profile", "last_mode"):
        if key in loaded:
            payload[key] = loaded[key]

    _merge_named_sections(
        payload,
        loaded,
        section_names=("display", "audio", "analytics"),
    )
    _merge_explosion_defaults(payload, loaded)
    loaded_settings = loaded.get("settings")
    if not isinstance(loaded_settings, dict):
        return
    merged = payload.get("settings")
    if not isinstance(merged, dict):
        return
    for mode_key, mode_settings in loaded_settings.items():
        if mode_key in merged and isinstance(mode_settings, dict):
            merged[mode_key].update(mode_settings)


def _sanitize_version_profile_mode(
    payload: dict[str, Any],
    default_payload: dict[str, Any],
) -> None:
    version = payload.get("version")
    if isinstance(version, int) and version > 0:
        payload["version"] = version
    else:
        payload["version"] = default_payload["version"]

    raw_profile = payload.get("active_profile")
    if not isinstance(raw_profile, str) or not raw_profile.strip():
        payload["active_profile"] = default_payload["active_profile"]
    else:
        normalized_profile = raw_profile.strip().lower()
        if PROFILE_NAME_RE.match(normalized_profile):
            payload["active_profile"] = normalized_profile
        else:
            payload["active_profile"] = default_payload["active_profile"]

    raw_mode = payload.get("last_mode")
    payload["last_mode"] = (
        raw_mode if raw_mode in MODE_KEY_SET else default_payload["last_mode"]
    )


def _sanitize_display_section(
    payload: dict[str, Any],
    default_payload: dict[str, Any],
    *,
    defaults: RuntimeSettingDefaults,
) -> None:
    display = payload.setdefault("display", {})
    if not isinstance(display, dict):
        payload["display"] = {}
        display = payload["display"]

    default_display = default_payload.get("display", {})
    default_fullscreen = False
    default_windowed_size = [defaults.windowed_size[0], defaults.windowed_size[1]]
    default_overlay_transparency = defaults.overlay_transparency
    if isinstance(default_display, dict):
        default_fullscreen = bool(default_display.get("fullscreen", False))
        raw_default_size = default_display.get("windowed_size")
        if (
            isinstance(raw_default_size, list)
            and len(raw_default_size) == 2
            and all(
                isinstance(v, int) and not isinstance(v, bool) for v in raw_default_size
            )
        ):
            default_windowed_size = raw_default_size
        default_overlay_transparency = clamp_overlay_transparency(
            default_display.get("overlay_transparency"),
            default=defaults.overlay_transparency,
        )

    fullscreen = bool(display.get("fullscreen", default_fullscreen))
    raw_size = display.get("windowed_size", default_windowed_size)
    if (
        not isinstance(raw_size, list)
        or len(raw_size) != 2
        or any(isinstance(v, bool) or not isinstance(v, int) for v in raw_size)
    ):
        raw_size = default_windowed_size
    width, height = normalize_windowed_size(raw_size)
    display["fullscreen"] = fullscreen
    display["windowed_size"] = [width, height]
    display["overlay_transparency"] = clamp_overlay_transparency(
        display.get("overlay_transparency", default_overlay_transparency),
        default=default_overlay_transparency,
    )


def _sanitize_audio_section(
    payload: dict[str, Any],
    default_payload: dict[str, Any],
) -> None:
    audio = payload.setdefault("audio", {})
    if not isinstance(audio, dict):
        payload["audio"] = {}
        audio = payload["audio"]

    default_audio = default_payload.get("audio", {})
    default_master = 0.8
    default_sfx = 0.7
    default_mute = False
    if isinstance(default_audio, dict):
        raw_master = default_audio.get("master_volume")
        raw_sfx = default_audio.get("sfx_volume")
        if isinstance(raw_master, (int, float)) and not isinstance(raw_master, bool):
            default_master = float(raw_master)
        if isinstance(raw_sfx, (int, float)) and not isinstance(raw_sfx, bool):
            default_sfx = float(raw_sfx)
        default_mute = bool(default_audio.get("mute", False))

    master = audio.get("master_volume", default_master)
    sfx = audio.get("sfx_volume", default_sfx)
    mute = bool(audio.get("mute", default_mute))
    if not isinstance(master, (int, float)):
        master = default_master
    if not isinstance(sfx, (int, float)):
        sfx = default_sfx
    audio["master_volume"] = max(0.0, min(1.0, float(master)))
    audio["sfx_volume"] = max(0.0, min(1.0, float(sfx)))
    audio["mute"] = mute


def _sanitize_analytics_section(
    payload: dict[str, Any],
    default_payload: dict[str, Any],
) -> None:
    analytics = payload.setdefault("analytics", {})
    if not isinstance(analytics, dict):
        payload["analytics"] = {}
        analytics = payload["analytics"]
    default_analytics = default_payload.get("analytics", {})
    default_logging = (
        bool(default_analytics.get("score_logging_enabled", False))
        if isinstance(default_analytics, dict)
        else False
    )
    analytics["score_logging_enabled"] = bool(
        analytics.get("score_logging_enabled", default_logging)
    )


def _sanitize_mode_settings(
    payload: dict[str, Any],
    default_payload: dict[str, Any],
    *,
    defaults: RuntimeSettingDefaults,
) -> None:
    settings = payload.get("settings")
    if not isinstance(settings, dict):
        settings = {}
    sanitized_settings: dict[str, dict[str, Any]] = {}
    default_settings = default_payload["settings"]
    random_mode_options = tuple(str(mode_id) for mode_id in RNG_MODE_OPTIONS)
    topology_mode_options = tuple(str(mode_id) for mode_id in TOPOLOGY_MODE_OPTIONS)
    kick_level_options = tuple(str(level_id) for level_id in kick_level_names())
    bot_mode_options = tuple(str(mode_id) for mode_id in BOT_MODE_NAMES)
    bot_algorithm_options = tuple(str(mode_id) for mode_id in BOT_ALGORITHM_NAMES)
    bot_profile_options = tuple(str(mode_id) for mode_id in BOT_PROFILE_NAMES)
    for mode_key, mode_defaults in default_settings.items():
        mode_payload = settings.get(mode_key, {})
        if not isinstance(mode_payload, dict):
            mode_payload = {}
        merged_mode: dict[str, Any] = {}
        for attr_name, default_value in mode_defaults.items():
            value = mode_payload.get(attr_name, default_value)
            merged_mode[attr_name] = _normalize_mode_attr_value(
                attr_name,
                value=value,
                default_value=default_value,
                defaults=defaults,
            )

        _normalize_semantic_pairs_for_mode(
            merged_mode,
            mode_defaults,
            pairs=(
                ("random_mode_index", "random_mode_id", random_mode_options),
                ("topology_mode", "topology_mode_id", topology_mode_options),
                ("kick_level_index", "kick_level_id", kick_level_options),
                ("bot_mode_index", "bot_mode_id", bot_mode_options),
                ("bot_algorithm_index", "bot_algorithm_id", bot_algorithm_options),
                ("bot_profile_index", "bot_profile_id", bot_profile_options),
            ),
        )
        sanitized_settings[mode_key] = merged_mode
    payload["settings"] = sanitized_settings


def _sanitize_explosion_default_list(
    value: object,
    default_value: list[Any],
) -> list[Any]:
    if not isinstance(value, list) or len(value) != len(default_value):
        return list(default_value)
    normalized_list: list[Any] = []
    for index, item_default in enumerate(default_value):
        item_value = value[index]
        if isinstance(item_default, int):
            if isinstance(item_value, bool) or not isinstance(item_value, int):
                item_value = item_default
        elif isinstance(item_default, float):
            if isinstance(item_value, bool) or not isinstance(item_value, (int, float)):
                item_value = item_default
            else:
                item_value = float(item_value)
        elif not isinstance(item_value, type(item_default)):
            item_value = item_default
        normalized_list.append(item_value)
    return normalized_list


def _sanitize_explosion_default_scalar(
    value: object,
    default_value: Any,
) -> Any:
    if isinstance(default_value, bool):
        return bool(value)
    if isinstance(default_value, int):
        if isinstance(value, bool) or not isinstance(value, int):
            return default_value
        return value
    if isinstance(default_value, float):
        if isinstance(value, bool) or not isinstance(value, (int, float)):
            return default_value
        return float(value)
    if not isinstance(value, type(default_value)):
        return default_value
    return value


def _sanitize_explosion_defaults_mode(
    incoming_mode: dict[str, Any],
    mode_defaults: dict[str, Any],
) -> dict[str, Any]:
    sanitized_mode: dict[str, Any] = {}
    for attr_name, default_value in mode_defaults.items():
        value = incoming_mode.get(attr_name, default_value)
        if isinstance(default_value, list):
            sanitized_mode[attr_name] = _sanitize_explosion_default_list(
                value, default_value
            )
        else:
            sanitized_mode[attr_name] = _sanitize_explosion_default_scalar(
                value, default_value
            )
    return sanitized_mode


def _sanitize_explosion_defaults_section(
    payload: dict[str, Any],
    default_payload: dict[str, Any],
) -> None:
    explosion_defaults = payload.get("explosion_defaults")
    if not isinstance(explosion_defaults, dict):
        explosion_defaults = {}
    default_section = default_payload.get("explosion_defaults")
    if not isinstance(default_section, dict):
        payload["explosion_defaults"] = {}
        return
    sanitized_section: dict[str, dict[str, Any]] = {}
    for mode_key, mode_defaults in default_section.items():
        incoming_mode = explosion_defaults.get(mode_key)
        if not isinstance(incoming_mode, dict):
            incoming_mode = {}
        sanitized_section[mode_key] = _sanitize_explosion_defaults_mode(
            incoming_mode,
            mode_defaults,
        )
    payload["explosion_defaults"] = sanitized_section


def sanitize_payload(
    payload: dict[str, Any],
    *,
    default_payload: dict[str, Any],
    defaults: RuntimeSettingDefaults,
) -> None:
    _sanitize_version_profile_mode(payload, default_payload)
    _sanitize_display_section(payload, default_payload, defaults=defaults)
    _sanitize_audio_section(payload, default_payload)
    _sanitize_analytics_section(payload, default_payload)
    _sanitize_explosion_defaults_section(payload, default_payload)
    _sanitize_mode_settings(payload, default_payload, defaults=defaults)


def display_settings_from_payload(
    payload: dict[str, Any],
    *,
    default_payload: dict[str, Any],
    defaults: RuntimeSettingDefaults,
) -> dict[str, Any]:
    display = payload.get("display", {})
    if not isinstance(display, dict):
        display = {}
    baseline = default_payload.get("display", {})
    if not isinstance(baseline, dict):
        baseline = {}

    default_fullscreen = bool(baseline.get("fullscreen", False))
    default_windowed_size = baseline.get(
        "windowed_size",
        [defaults.windowed_size[0], defaults.windowed_size[1]],
    )
    if (
        not isinstance(default_windowed_size, list)
        or len(default_windowed_size) != 2
        or any(
            isinstance(v, bool) or not isinstance(v, int) for v in default_windowed_size
        )
    ):
        default_windowed_size = [defaults.windowed_size[0], defaults.windowed_size[1]]

    return {
        "fullscreen": bool(display.get("fullscreen", default_fullscreen)),
        "windowed_size": list(display.get("windowed_size", default_windowed_size)),
        "overlay_transparency": clamp_overlay_transparency(
            display.get("overlay_transparency"),
            default=clamp_overlay_transparency(
                baseline.get("overlay_transparency"),
                default=defaults.overlay_transparency,
            ),
        ),
    }


def audio_settings_from_payload(
    payload: dict[str, Any],
    *,
    default_payload: dict[str, Any],
) -> dict[str, Any]:
    audio = payload.get("audio", {})
    if not isinstance(audio, dict):
        audio = {}
    defaults = default_payload.get("audio", {})
    if not isinstance(defaults, dict):
        defaults = {}
    default_master = float(defaults.get("master_volume", 0.8))
    default_sfx = float(defaults.get("sfx_volume", 0.7))
    default_mute = bool(defaults.get("mute", False))
    return {
        "master_volume": float(audio.get("master_volume", default_master)),
        "sfx_volume": float(audio.get("sfx_volume", default_sfx)),
        "mute": bool(audio.get("mute", default_mute)),
    }


def analytics_settings_from_payload(
    payload: dict[str, Any],
    *,
    default_payload: dict[str, Any],
) -> dict[str, Any]:
    analytics = payload.get("analytics", {})
    if not isinstance(analytics, dict):
        analytics = {}
    defaults = default_payload.get("analytics", {})
    if not isinstance(defaults, dict):
        defaults = {}
    default_logging = bool(defaults.get("score_logging_enabled", False))
    return {
        "score_logging_enabled": bool(
            analytics.get("score_logging_enabled", default_logging)
        )
    }
