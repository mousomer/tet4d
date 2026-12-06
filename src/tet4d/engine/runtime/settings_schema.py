from __future__ import annotations

import json
import logging
import re
import sys
import warnings
from collections.abc import Callable
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from ..core.rng import RNG_MODE_OPTIONS
from ..gameplay.topology import TOPOLOGY_MODE_OPTIONS
from .endgame_presets import (
    ENDGAME_BOUNDARY_RESPONSES,
    ENDGAME_PARTICLE_COLLISION_MODES,
    ENDGAME_PRESET_IDS,
    normalize_endgame_boundary_response,
    normalize_endgame_particle_collisions,
    normalize_endgame_preset_id,
)

MODE_KEYS = ("2d", "3d", "4d")
MODE_KEY_SET = set(MODE_KEYS)
GRID_MODE_NAMES = (
    "off",
    "bottom_boundary",
    "edge",
    "full",
    "helper",
    "all_boundaries",
)
BOT_MODE_NAMES = ("off", "assist", "auto", "learn", "step")
BOT_PROFILE_NAMES = ("fast", "balanced", "deep", "ultra")
BOT_ALGORITHM_NAMES = ("auto", "heuristic", "greedy_layer")
KICK_LEVEL_IDS = ("off", "light", "standard", "forgiving")
ROTATION_ANIMATION_MODE_NAMES = (
    "cellwise_sliding",
    "rigid_piece_rotation",
)
RNG_MODE_NAMES = tuple(str(mode_id) for mode_id in RNG_MODE_OPTIONS)
TOPOLOGY_MODE_IDS = tuple(str(mode_id) for mode_id in TOPOLOGY_MODE_OPTIONS)

OVERLAY_TRANSPARENCY_MIN = 0.0
OVERLAY_TRANSPARENCY_MAX = 0.90
OVERLAY_TRANSPARENCY_STEP = 0.05
ENDGAME_SPEED_PERCENT_MIN = 25
ENDGAME_SPEED_PERCENT_MAX = 200
ENDGAME_SPEED_PERCENT_STEP = 5

GAME_SEED_MIN = 0
GAME_SEED_MAX = 999_999_999
GAME_SEED_STEP = 1
ANIMATION_DURATION_MS_MIN = 0
ANIMATION_DURATION_MS_MAX = 600
ANIMATION_DURATION_MS_STEP = 20

MIN_WINDOW_WIDTH = 640
MIN_WINDOW_HEIGHT = 480
FALLBACK_DEFAULT_WINDOWED_SIZE = (1200, 760)
FALLBACK_DEFAULT_OVERLAY_TRANSPARENCY = 0.25
FALLBACK_DEFAULT_GAME_SEED = 1337

PROFILE_NAME_RE = re.compile(r"^[A-Za-z0-9][A-Za-z0-9_-]{0,63}$")


logger = logging.getLogger(__name__)


@dataclass(frozen=True)
class RuntimeSettingDefaults:
    windowed_size: tuple[int, int]
    overlay_transparency: float
    game_seed: int


def as_non_empty_string(value: object, *, path: str) -> str:
    if not isinstance(value, str) or not value.strip():
        raise RuntimeError(f"{path} must be a non-empty string")
    return value.strip()


def require_object(value: object, *, path: str) -> dict[str, Any]:
    if not isinstance(value, dict):
        raise RuntimeError(f"{path} must be an object")  # noqa: TRY004 - preserve the established validation contract.
    return value


def require_list(value: object, *, path: str) -> list[Any]:
    if not isinstance(value, list):
        raise RuntimeError(f"{path} must be a list")  # noqa: TRY004 - preserve the established validation contract.
    return value


def require_bool(value: object, *, path: str) -> bool:
    if not isinstance(value, bool):
        raise RuntimeError(f"{path} must be a boolean")  # noqa: TRY004 - preserve the established validation contract.
    return value


def require_int(
    value: object,
    *,
    path: str,
    min_value: int | None = None,
    max_value: int | None = None,
) -> int:
    if isinstance(value, bool) or not isinstance(value, int):
        raise RuntimeError(f"{path} must be an integer")  # noqa: TRY004 - preserve the established validation contract.
    if min_value is not None and value < min_value:
        raise RuntimeError(f"{path} must be >= {min_value}")
    if max_value is not None and value > max_value:
        raise RuntimeError(f"{path} must be <= {max_value}")
    return value


def require_number(
    value: object,
    *,
    path: str,
    min_value: float | None = None,
    max_value: float | None = None,
) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        raise RuntimeError(f"{path} must be a number")  # noqa: TRY004 - preserve the established validation contract.
    num = float(value)
    if min_value is not None and num < min_value:
        raise RuntimeError(f"{path} must be >= {min_value}")
    if max_value is not None and num > max_value:
        raise RuntimeError(f"{path} must be <= {max_value}")
    return num


def validate_setting_storage_metadata(  # noqa: C901 - established schema validator
    parsed: dict[str, Any],
    *,
    semantic_type: str,
    item_type: str,
    path: str,
) -> None:
    storage_type = str(parsed.get("storage_type", "")).strip().lower() or ""
    legacy_storage_type = (
        str(parsed.get("legacy_storage_type", "")).strip().lower() or ""
    )

    if storage_type:
        if storage_type in {"int_index", "string_id"} and semantic_type != "enum":
            raise RuntimeError(
                f"{path}.storage_type={storage_type!r} requires semantic_type='enum'"
            )
        if storage_type == "bool" and semantic_type != "bool":
            raise RuntimeError(
                f"{path}.storage_type='bool' requires semantic_type='bool'"
            )
        if storage_type in {"int", "float"} and semantic_type not in {"int", "float"}:
            raise RuntimeError(
                f"{path}.storage_type={storage_type!r} requires semantic_type='int' or 'float'"
            )
        if item_type == "toggle" and storage_type != "bool":
            raise RuntimeError(
                f"{path}.storage_type must be 'bool' for toggle rows (got {storage_type!r})"
            )
        if item_type == "selector" and storage_type not in {"int_index", "string_id"}:
            raise RuntimeError(
                f"{path}.storage_type must be 'int_index' or 'string_id' for selector rows (got {storage_type!r})"
            )
        if item_type in {"slider", "stepper"} and storage_type not in {"int", "float"}:
            raise RuntimeError(
                f"{path}.storage_type must be 'int' or 'float' for {item_type} rows (got {storage_type!r})"
            )

    if legacy_storage_type:
        if legacy_storage_type == "int_bool" and semantic_type != "bool":
            raise RuntimeError(
                f"{path}.legacy_storage_type='int_bool' requires semantic_type='bool'"
            )
        if legacy_storage_type == "int_index" and semantic_type != "enum":
            raise RuntimeError(
                f"{path}.legacy_storage_type='int_index' requires semantic_type='enum'"
            )
        if item_type == "toggle" and legacy_storage_type != "int_bool":
            raise RuntimeError(
                f"{path}.legacy_storage_type must be 'int_bool' for toggle rows (got {legacy_storage_type!r})"
            )
        if item_type == "selector" and legacy_storage_type != "int_index":
            raise RuntimeError(
                f"{path}.legacy_storage_type must be 'int_index' for selector rows (got {legacy_storage_type!r})"
            )


def string_tuple(
    raw_values: object,
    *,
    path: str,
    normalize_lower: bool = False,
) -> tuple[str, ...]:
    values = require_list(raw_values, path=path)
    out: list[str] = []
    for idx, raw in enumerate(values):
        value = as_non_empty_string(raw, path=f"{path}[{idx}]")
        out.append(value.lower() if normalize_lower else value)
    if not out:
        raise RuntimeError(f"{path} must not be empty")
    return tuple(out)


def mode_key_for_dimension(dimension: int) -> str:
    if dimension not in (2, 3, 4):
        raise ValueError("dimension must be one of: 2, 3, 4")
    return f"{dimension}d"


def clamp_overlay_transparency(
    value: object,
    *,
    default: float = FALLBACK_DEFAULT_OVERLAY_TRANSPARENCY,
) -> float:
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        numeric = float(default)
    else:
        numeric = float(value)
    return max(OVERLAY_TRANSPARENCY_MIN, min(OVERLAY_TRANSPARENCY_MAX, numeric))


def clamp_game_seed(
    value: object,
    *,
    default: int = FALLBACK_DEFAULT_GAME_SEED,
) -> int:
    if isinstance(value, bool) or not isinstance(value, int):
        numeric = int(default)
    else:
        numeric = int(value)
    return max(GAME_SEED_MIN, min(GAME_SEED_MAX, numeric))


def clamp_toggle_index(
    value: object,
    *,
    default: int = 0,
) -> int:
    if isinstance(value, bool):
        return 1 if value else 0
    if not isinstance(value, int):
        return 1 if int(default) > 0 else 0
    return 1 if int(value) > 0 else 0


def clamp_lines_per_level(
    value: object,
    *,
    default: int | None = None,
    mode_key: str = MODE_KEYS[0],
) -> int:
    # Lazy import avoids the schema/menu-loader cycle; the loader caches validated data.
    from .menu_config import progression_defaults_for_mode, progression_limits

    if default is None:
        default = progression_defaults_for_mode(mode_key)[1]
    numeric = (
        int(default) if isinstance(value, bool) or not isinstance(value, int) else value
    )
    minimum, maximum = progression_limits()
    return max(minimum, min(maximum, numeric))


def clamp_animation_duration_ms(
    value: object,
    *,
    default: int,
) -> int:
    if isinstance(value, bool) or not isinstance(value, int):
        numeric = int(default)
    else:
        numeric = int(value)
    return max(ANIMATION_DURATION_MS_MIN, min(ANIMATION_DURATION_MS_MAX, numeric))


def clamp_endgame_speed_percent(
    value: object,
    *,
    default: int = 100,
) -> int:
    if isinstance(value, bool) or not isinstance(value, int):
        numeric = int(default)
    else:
        numeric = int(value)
    return max(ENDGAME_SPEED_PERCENT_MIN, min(ENDGAME_SPEED_PERCENT_MAX, numeric))


def normalize_windowed_size(
    raw: object,
    *,
    fallback: tuple[int, int] = FALLBACK_DEFAULT_WINDOWED_SIZE,
    min_width: int = MIN_WINDOW_WIDTH,
    min_height: int = MIN_WINDOW_HEIGHT,
) -> tuple[int, int]:
    width: int
    height: int
    if (
        isinstance(raw, (list, tuple))
        and len(raw) == 2
        and all(isinstance(v, int) and not isinstance(v, bool) for v in raw)
    ):
        width, height = int(raw[0]), int(raw[1])
    else:
        width, height = fallback
    return (max(min_width, width), max(min_height, height))


def _extract_windowed_size(display: dict[str, Any]) -> tuple[int, int]:
    raw = display.get("windowed_size")
    return normalize_windowed_size(raw)


def derive_runtime_setting_defaults(
    defaults_payload: dict[str, Any],
) -> RuntimeSettingDefaults:
    display = defaults_payload.get("display")
    if not isinstance(display, dict):
        display = {}
    settings = defaults_payload.get("settings")
    seed_value: object = None
    if isinstance(settings, dict):
        mode_2d = settings.get("2d")
        if isinstance(mode_2d, dict):
            seed_value = mode_2d.get("game_seed")

    return RuntimeSettingDefaults(
        windowed_size=_extract_windowed_size(display),
        overlay_transparency=clamp_overlay_transparency(
            display.get("overlay_transparency"),
            default=FALLBACK_DEFAULT_OVERLAY_TRANSPARENCY,
        ),
        game_seed=clamp_game_seed(seed_value, default=FALLBACK_DEFAULT_GAME_SEED),
    )


def sync_runtime_bot_budget(
    settings: dict[str, dict[str, Any]],
    *,
    runtime_budget_for_mode_fn: Callable[[str], int],
) -> None:
    for mode_key in MODE_KEYS:
        mode_settings = settings.get(mode_key)
        if isinstance(mode_settings, dict):
            mode_settings["bot_budget_ms"] = int(runtime_budget_for_mode_fn(mode_key))


_MODE_BOOL_DEFAULTS = {"topology_advanced", "exploration_mode", "auto_speedup_enabled"}
_MODE_ENUM_ID_DEFAULTS: dict[str, tuple[str, ...]] = {
    "random_mode_id": RNG_MODE_NAMES,
    "topology_mode_id": TOPOLOGY_MODE_IDS,
    "kick_level_id": KICK_LEVEL_IDS,
    "bot_mode_id": BOT_MODE_NAMES,
    "bot_algorithm_id": BOT_ALGORITHM_NAMES,
    "bot_profile_id": BOT_PROFILE_NAMES,
    "rotation_animation_mode": ROTATION_ANIMATION_MODE_NAMES,
}


def _require_enum_id(
    value: object,
    *,
    setting_path: str,
    allowed: tuple[str, ...],
) -> str:
    normalized = as_non_empty_string(value, path=setting_path).lower()
    if normalized not in allowed:
        raise RuntimeError(
            f"{setting_path} must be one of: " + ", ".join(sorted(allowed))
        )
    return normalized


def _validated_mode_default_setting(
    *,
    mode_key: str,
    attr_name: str,
    value: object,
) -> str | int | bool:
    setting_path = f"defaults.settings.{mode_key}.{attr_name}"
    if attr_name in _MODE_BOOL_DEFAULTS:
        return require_bool(value, path=setting_path)
    allowed = _MODE_ENUM_ID_DEFAULTS.get(attr_name)
    if allowed is not None:
        return _require_enum_id(value, setting_path=setting_path, allowed=allowed)
    if attr_name == "endgame_preset_id":
        normalized_preset = normalize_endgame_preset_id(value)
        if normalized_preset not in ENDGAME_PRESET_IDS:
            raise RuntimeError(
                f"{setting_path} must be one of: " + ", ".join(ENDGAME_PRESET_IDS)
            )
        return normalized_preset
    if attr_name == "endgame_boundary_response":
        normalized_mode = normalize_endgame_boundary_response(value)
        if normalized_mode not in ENDGAME_BOUNDARY_RESPONSES:
            raise RuntimeError(
                f"{setting_path} must be one of: "
                + ", ".join(ENDGAME_BOUNDARY_RESPONSES)
            )
        return normalized_mode
    if attr_name == "endgame_particle_collisions":
        normalized_mode = normalize_endgame_particle_collisions(value)
        if normalized_mode not in ENDGAME_PARTICLE_COLLISION_MODES:
            raise RuntimeError(
                f"{setting_path} must be one of: "
                + ", ".join(ENDGAME_PARTICLE_COLLISION_MODES)
            )
        return normalized_mode
    return require_int(value, path=setting_path)


def validate_progression_defaults(payload: dict[str, Any]) -> dict[str, dict[str, int]]:
    limits = require_object(
        payload.get("progression_limits"), path="defaults.progression_limits"
    )
    count_limits = require_object(
        limits.get("lines_per_level"),
        path="defaults.progression_limits.lines_per_level",
    )
    minimum = require_int(
        count_limits.get("min"),
        path="defaults.progression_limits.lines_per_level.min",
        min_value=1,
    )
    # All accepted persisted integers must survive the JSON decoder's binary64 wire format.
    maximum = require_int(
        count_limits.get("max"),
        path="defaults.progression_limits.lines_per_level.max",
        min_value=minimum,
        max_value=2**sys.float_info.mant_dig,
    )
    settings = require_object(payload.get("settings"), path="defaults.settings")
    for mode in MODE_KEYS:
        entry = require_object(settings.get(mode), path=f"defaults.settings.{mode}")
        require_bool(
            entry.get("auto_speedup_enabled"),
            path=f"defaults.settings.{mode}.auto_speedup_enabled",
        )
        require_int(
            entry.get("lines_per_level"),
            path=f"defaults.settings.{mode}.lines_per_level",
            min_value=minimum,
            max_value=maximum,
        )
    return {"lines_per_level": {"min": minimum, "max": maximum}}


def validate_defaults_payload(
    payload: dict[str, Any],
    *,
    runtime_budget_for_mode_fn: Callable[[str], int],
) -> dict[str, Any]:
    required = {
        "version",
        "active_profile",
        "last_mode",
        "display",
        "audio",
        "analytics",
        "explosion_defaults",
        "settings",
    }
    missing = sorted(required - set(payload))
    if missing:
        raise RuntimeError("defaults config missing keys: " + ", ".join(missing))

    progression_limits = validate_progression_defaults(payload)
    version = require_int(payload["version"], path="defaults.version", min_value=1)
    active_profile = as_non_empty_string(
        payload["active_profile"], path="defaults.active_profile"
    )
    last_mode = as_non_empty_string(
        payload["last_mode"], path="defaults.last_mode"
    ).lower()
    if last_mode not in MODE_KEY_SET:
        raise RuntimeError("defaults.last_mode must be one of: 2d, 3d, 4d")

    display = require_object(payload["display"], path="defaults.display")
    fullscreen = require_bool(
        display.get("fullscreen"), path="defaults.display.fullscreen"
    )
    windowed_size = require_list(
        display.get("windowed_size"), path="defaults.display.windowed_size"
    )
    if len(windowed_size) != 2:
        raise RuntimeError("defaults.display.windowed_size must have length 2")
    width = require_int(
        windowed_size[0], path="defaults.display.windowed_size[0]", min_value=1
    )
    height = require_int(
        windowed_size[1], path="defaults.display.windowed_size[1]", min_value=1
    )
    overlay_transparency = require_number(
        display.get("overlay_transparency"),
        path="defaults.display.overlay_transparency",
    )
    if not (
        OVERLAY_TRANSPARENCY_MIN <= overlay_transparency <= OVERLAY_TRANSPARENCY_MAX
    ):
        raise RuntimeError(
            "defaults.display.overlay_transparency must be within [0.0, 0.90]"
        )

    audio = require_object(payload["audio"], path="defaults.audio")
    master_volume = require_number(
        audio.get("master_volume"), path="defaults.audio.master_volume"
    )
    sfx_volume = require_number(
        audio.get("sfx_volume"), path="defaults.audio.sfx_volume"
    )
    mute = require_bool(audio.get("mute"), path="defaults.audio.mute")

    analytics = require_object(payload["analytics"], path="defaults.analytics")
    score_logging_enabled = require_bool(
        analytics.get("score_logging_enabled"),
        path="defaults.analytics.score_logging_enabled",
    )

    explosion_defaults_raw = require_object(
        payload["explosion_defaults"],
        path="defaults.explosion_defaults",
    )
    explosion_defaults: dict[str, dict[str, Any]] = {}
    for mode_key in MODE_KEYS:
        mode_defaults = require_object(
            explosion_defaults_raw.get(mode_key),
            path=f"defaults.explosion_defaults.{mode_key}",
        )
        explosion_defaults[mode_key] = dict(mode_defaults)

    settings_raw = require_object(payload["settings"], path="defaults.settings")
    settings: dict[str, dict[str, Any]] = {}
    for mode_key in MODE_KEYS:
        mode_settings = require_object(
            settings_raw.get(mode_key), path=f"defaults.settings.{mode_key}"
        )
        cleaned: dict[str, Any] = {}
        for attr, value in mode_settings.items():
            attr_name = str(attr)
            cleaned[attr_name] = _validated_mode_default_setting(
                mode_key=mode_key,
                attr_name=attr_name,
                value=value,
            )
        settings[mode_key] = cleaned

    sync_runtime_bot_budget(
        settings,
        runtime_budget_for_mode_fn=runtime_budget_for_mode_fn,
    )
    return {
        "version": version,
        "progression_limits": progression_limits,
        "active_profile": active_profile,
        "last_mode": last_mode,
        "display": {
            "fullscreen": fullscreen,
            "windowed_size": [width, height],
            "overlay_transparency": overlay_transparency,
        },
        "audio": {
            "master_volume": master_volume,
            "sfx_volume": sfx_volume,
            "mute": mute,
        },
        "analytics": {
            "score_logging_enabled": score_logging_enabled,
        },
        "explosion_defaults": explosion_defaults,
        "settings": settings,
    }


def read_json_value_or_raise(path: Path) -> object:
    return json.loads(path.read_text(encoding="utf-8"))


def read_file_bytes(path: Path) -> bytes:
    return path.read_bytes()


def read_json_object_or_raise(path: Path) -> dict[str, Any]:
    try:
        raw = path.read_text(encoding="utf-8")
    except OSError as exc:  # pragma: no cover - runtime failure path
        raise RuntimeError(f"Failed reading config file {path}: {exc}") from exc
    try:
        payload = json.loads(raw)
    except json.JSONDecodeError as exc:
        raise RuntimeError(f"Invalid JSON in config file {path}: {exc}") from exc
    if not isinstance(payload, dict):
        raise RuntimeError(f"Config file {path} must contain a JSON object")  # noqa: TRY004 - preserve the established validation contract.
    return payload


def _warn_config_issue(message: str) -> None:
    warnings.warn(message, RuntimeWarning)
    logger.warning(message)


def read_json_object_or_empty(path: Path) -> dict[str, Any]:
    try:
        raw = path.read_text(encoding="utf-8")
    except OSError as exc:
        _warn_config_issue(f"Failed reading config file {path}: {exc}")
        return {}
    try:
        payload = json.loads(raw)
    except json.JSONDecodeError as exc:
        _warn_config_issue(f"Invalid JSON in config file {path}: {exc}")
        return {}
    if not isinstance(payload, dict):
        _warn_config_issue(f"Config file {path} must contain a JSON object")
        return {}
    return payload


def write_json_object(path: Path, payload: dict[str, Any]) -> None:
    atomic_write_json(path, payload)


def atomic_write_json(
    path: Path,
    payload: object,
    *,
    trailing_newline: bool = True,
) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    encoded = json.dumps(
        payload,
        ensure_ascii=False,
        indent=2,
        sort_keys=True,
    )
    if trailing_newline:
        encoded += "\n"
    temp_path = path.with_suffix(path.suffix + ".tmp")
    temp_path.write_text(encoded, encoding="utf-8")
    temp_path.replace(path)


def copy_text_file(src_path: Path, dst_path: Path) -> None:
    dst_path.parent.mkdir(parents=True, exist_ok=True)
    dst_path.write_text(src_path.read_text(encoding="utf-8"), encoding="utf-8")


def require_state_relative_path(value: object, *, path: str) -> str:
    if not isinstance(value, str) or not value.strip():
        raise RuntimeError(f"{path} must be a non-empty string")
    normalized = value.strip().replace("\\", "/")
    candidate = Path(normalized)
    if candidate.is_absolute():
        raise RuntimeError(f"{path} must be a relative path under state/")
    parts = [part for part in candidate.parts if part not in ("", ".")]
    if not parts:
        raise RuntimeError(f"{path} must be a relative path under state/")
    if any(part == ".." for part in parts):
        raise RuntimeError(f"{path} must not contain '..'")
    if any(":" in part for part in parts):
        raise RuntimeError(f"{path} must not contain ':' path segments")
    clean = "/".join(parts)
    if not clean.startswith("state/"):
        raise RuntimeError(f"{path} must be under state/")
    return clean


def sanitize_text(value: object, *, max_length: int = 256) -> str:
    if not isinstance(value, str):
        return ""
    limit = max(1, int(max_length))
    cleaned_chars: list[str] = []
    for char in value:
        if len(cleaned_chars) >= limit:
            break
        if not char.isprintable():
            continue
        cleaned_chars.append(char)
    return "".join(cleaned_chars)
