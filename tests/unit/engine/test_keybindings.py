from __future__ import annotations

import copy
import json
import shutil
import unittest
from dataclasses import dataclass, field
from pathlib import Path
from typing import ClassVar
from unittest.mock import patch
from uuid import uuid4

try:
    import pygame
except (
    ModuleNotFoundError
):  # pragma: no cover - exercised in environments without pygame-ce
    pygame = None

if pygame is None:  # pragma: no cover - exercised in environments without pygame-ce
    raise unittest.SkipTest("pygame-ce is required for keybinding runtime tests")

from tet4d.engine.runtime import (
    keybinding_store,
    menu_config,
    menu_settings_state,
    project_config,
)
from tet4d.engine.runtime.keybinding_runtime_state import KEYBINDING_STATE
from tet4d.engine.runtime.project_config import state_dir_path
from tet4d.engine.ui_logic import keybindings_catalog
from tet4d.ui.pygame import keybindings


@dataclass
class _Settings2D:
    width: int = 10
    height: int = 20
    speed_level: int = 1


@dataclass
class _MenuState2D:
    settings: _Settings2D = field(default_factory=_Settings2D)
    active_profile: str = keybindings.PROFILE_SMALL


def _new_workspace_temp_dir(prefix: str) -> Path:
    root = state_dir_path() / "pytest_temp"
    root.mkdir(parents=True, exist_ok=True)
    candidate = root / f"{prefix}_{uuid4().hex}"
    candidate.mkdir(parents=True, exist_ok=False)
    return candidate


class _TempKeybindingRoot:
    def __init__(self) -> None:
        self.root = _new_workspace_temp_dir("keybindings")
        self.keybindings_dir = self.root / "keybindings"
        self.state_dir = self.root / "state"
        self.files = {
            2: self.keybindings_dir / "2d.json",
            3: self.keybindings_dir / "3d.json",
            4: self.keybindings_dir / "4d.json",
        }
        self.patches = [
            patch.object(keybinding_store, "KEYBINDINGS_DIR", self.keybindings_dir),
            patch.object(
                keybinding_store,
                "KEYBINDINGS_PROFILES_DIR",
                self.keybindings_dir / "profiles",
            ),
            patch.object(keybinding_store, "KEYBINDING_FILES", self.files),
            patch.object(menu_settings_state, "STATE_DIR", self.state_dir),
            patch.object(
                menu_settings_state, "STATE_FILE", self.state_dir / "menu_settings.json"
            ),
        ]

    def start(self) -> None:
        for p in self.patches:
            p.start()
        KEYBINDING_STATE.set_active_profile(keybindings.PROFILE_SMALL)
        keybindings.ACTIVE_KEY_PROFILE = keybindings.PROFILE_SMALL
        keybindings._KEYBINDINGS_INITIALIZED = False
        keybindings.initialize_keybinding_files()

    def stop(self) -> None:
        for p in reversed(self.patches):
            p.stop()
        shutil.rmtree(self.root, ignore_errors=True)


class _SplitRootKeybindingLayout:
    def __init__(self) -> None:
        self.root = _new_workspace_temp_dir("keybindings_split")
        self.bundle_root = self.root / "_internal"
        self.keybindings_dir = self.bundle_root / "keybindings"
        self.profiles_dir = (
            self.root / "AppData" / "Roaming" / "tet4d" / "keybindings" / "profiles"
        )
        self.state_dir = self.root / "AppData" / "Roaming" / "tet4d" / "state"
        self.files = {
            2: self.keybindings_dir / "2d.json",
            3: self.keybindings_dir / "3d.json",
            4: self.keybindings_dir / "4d.json",
        }
        self.patches = [
            patch.object(keybinding_store, "KEYBINDINGS_DIR", self.keybindings_dir),
            patch.object(
                keybinding_store, "KEYBINDINGS_PROFILES_DIR", self.profiles_dir
            ),
            patch.object(keybinding_store, "KEYBINDING_FILES", self.files),
            patch.object(menu_settings_state, "STATE_DIR", self.state_dir),
            patch.object(
                menu_settings_state, "STATE_FILE", self.state_dir / "menu_settings.json"
            ),
        ]

    def start(self) -> None:
        for p in self.patches:
            p.start()
        KEYBINDING_STATE.set_active_profile(keybindings.PROFILE_SMALL)
        keybindings.ACTIVE_KEY_PROFILE = keybindings.PROFILE_SMALL
        keybindings._KEYBINDINGS_INITIALIZED = False
        keybindings.initialize_keybinding_files()

    def stop(self) -> None:
        for p in reversed(self.patches):
            p.stop()
        shutil.rmtree(self.root, ignore_errors=True)


class TestKeybindingProfiles(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        pygame.init()

    @classmethod
    def tearDownClass(cls) -> None:
        pygame.quit()

    def setUp(self) -> None:
        self.tmp_root = _TempKeybindingRoot()
        self.tmp_root.start()
        self.addCleanup(self.tmp_root.stop)

    def test_initialize_writes_builtin_profile_files(self) -> None:
        for profile in keybindings.BUILTIN_PROFILES:
            for dimension in (2, 3, 4):
                path = keybindings.profile_keybinding_file_path(dimension, profile)
                self.assertTrue(path.exists(), f"missing file: {path}")
                payload = json.loads(path.read_text(encoding="utf-8"))
                self.assertEqual(
                    payload.get("schema_version"),
                    keybinding_store.KEYBINDING_PAYLOAD_SCHEMA_VERSION,
                )
                self.assertEqual(payload.get("defaults_version"), 1)
                self.assertEqual(payload.get("dimension"), dimension)
                self.assertEqual(payload.get("profile"), profile)

    def test_builtin_profile_files_round_trip_for_all_profiles(self) -> None:
        for profile in keybindings.BUILTIN_PROFILES:
            ok, msg = keybindings.set_active_key_profile(profile)
            self.assertTrue(ok, msg)
            ok, msg = keybindings.load_active_profile_bindings()
            self.assertTrue(ok, msg)

    def test_initialize_refreshes_stale_builtin_profile_files(self) -> None:
        stale_path = keybindings.profile_keybinding_file_path(
            2, keybindings.PROFILE_SMALL
        )
        stale_payload = json.loads(stale_path.read_text(encoding="utf-8"))
        stale_payload["bindings"]["game"]["move_x_neg"] = ["left"]
        stale_payload.pop("defaults_version", None)
        stale_path.write_text(json.dumps(stale_payload, indent=2), encoding="utf-8")

        keybindings._KEYBINDINGS_INITIALIZED = False
        keybindings.initialize_keybinding_files()

        refreshed = json.loads(stale_path.read_text(encoding="utf-8"))
        self.assertEqual(refreshed.get("defaults_version"), 1)
        self.assertEqual(refreshed["bindings"]["game"]["move_x_neg"], ["a", "left"])

    def test_initialize_removes_obsolete_small_profile_directory(self) -> None:
        obsolete_dir = (
            self.tmp_root.keybindings_dir / "profiles" / keybindings.PROFILE_SMALL
        )
        obsolete_dir.mkdir(parents=True, exist_ok=True)
        obsolete_file = obsolete_dir / "4d.json"
        obsolete_file.write_text(
            json.dumps(
                {
                    "dimension": 4,
                    "profile": keybindings.PROFILE_SMALL,
                    "bindings": {"game": {"move_w_neg": ["n"]}},
                }
            ),
            encoding="utf-8",
        )

        keybindings._KEYBINDINGS_INITIALIZED = False
        keybindings.initialize_keybinding_files()

        self.assertFalse(obsolete_dir.exists())
        canonical_small = keybindings.profile_keybinding_file_path(
            4, keybindings.PROFILE_SMALL
        )
        payload = json.loads(canonical_small.read_text(encoding="utf-8"))
        self.assertEqual(payload["bindings"]["game"]["move_w_neg"], ["q"])
        self.assertEqual(payload["bindings"]["game"]["rotate_zw_neg"], ["n"])

    def test_exact_camera_rotation_defaults(self) -> None:
        self.assertEqual(keybindings.CAMERA_KEYS_3D.get("yaw_fine_neg"), (pygame.K_1,))
        self.assertEqual(keybindings.CAMERA_KEYS_3D.get("yaw_fine_pos"), (pygame.K_2,))
        self.assertEqual(keybindings.CAMERA_KEYS_3D.get("yaw_neg"), (pygame.K_3,))
        self.assertEqual(keybindings.CAMERA_KEYS_3D.get("yaw_pos"), (pygame.K_4,))
        self.assertEqual(keybindings.CAMERA_KEYS_3D.get("pitch_neg"), (pygame.K_5,))
        self.assertEqual(keybindings.CAMERA_KEYS_3D.get("pitch_pos"), (pygame.K_6,))
        self.assertEqual(keybindings.CAMERA_KEYS_3D.get("zoom_out"), (pygame.K_7,))
        self.assertEqual(keybindings.CAMERA_KEYS_3D.get("zoom_in"), (pygame.K_8,))
        self.assertEqual(
            keybindings.CAMERA_KEYS_3D.get("cycle_projection"), (pygame.K_9,)
        )
        self.assertEqual(keybindings.CAMERA_KEYS_3D.get("reset"), (pygame.K_0,))
        self.assertEqual(
            keybindings.CAMERA_KEYS_3D.get("overlay_alpha_dec"),
            (pygame.K_LEFTBRACKET,),
        )
        self.assertEqual(
            keybindings.CAMERA_KEYS_3D.get("overlay_alpha_inc"),
            (pygame.K_RIGHTBRACKET,),
        )
        self.assertEqual(keybindings.CAMERA_KEYS_4D.get("view_zx_neg"), (pygame.K_1,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D.get("view_zx_pos"), (pygame.K_2,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D.get("view_xw_neg"), (pygame.K_3,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D.get("view_xw_pos"), (pygame.K_4,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D.get("view_zw_neg"), (pygame.K_5,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D.get("view_zw_pos"), (pygame.K_6,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D.get("yaw_neg"), (pygame.K_o,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D.get("yaw_pos"), (pygame.K_l,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D.get("pitch_neg"), (pygame.K_k,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D.get("pitch_pos"), (pygame.K_i,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D.get("zoom_out"), (pygame.K_7,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D.get("zoom_in"), (pygame.K_8,))
        self.assertEqual(
            keybindings.CAMERA_KEYS_4D.get("cycle_projection"), (pygame.K_9,)
        )
        self.assertEqual(keybindings.CAMERA_KEYS_4D.get("reset"), (pygame.K_0,))
        self.assertEqual(
            keybindings.CAMERA_KEYS_4D.get("yaw_fine_neg"), (pygame.K_MINUS,)
        )
        self.assertEqual(
            keybindings.CAMERA_KEYS_4D.get("yaw_fine_pos"), (pygame.K_EQUALS,)
        )
        self.assertEqual(
            keybindings.CAMERA_KEYS_4D.get("overlay_alpha_dec"),
            (pygame.K_LEFTBRACKET,),
        )
        self.assertEqual(
            keybindings.CAMERA_KEYS_4D.get("overlay_alpha_inc"),
            (pygame.K_RIGHTBRACKET,),
        )

    def test_create_and_activate_custom_profile(self) -> None:
        ok, msg, profile = keybindings.create_auto_profile()
        self.assertTrue(ok, msg)
        self.assertIsNotNone(profile)
        profile_name = str(profile)

        ok, msg = keybindings.set_active_key_profile(profile_name)
        self.assertTrue(ok, msg)
        ok, msg = keybindings.load_active_profile_bindings()
        self.assertTrue(ok, msg)

        self.assertEqual(keybindings.active_key_profile(), profile_name)
        active_path = keybindings.keybinding_file_path(4)
        self.assertEqual(
            active_path, keybindings.profile_keybinding_file_path(4, profile_name)
        )
        self.assertTrue(active_path.exists())

    def test_rename_custom_profile(self) -> None:
        ok, msg, profile = keybindings.create_auto_profile()
        self.assertTrue(ok, msg)
        self.assertIsNotNone(profile)
        created_profile = str(profile)

        ok, msg = keybindings.set_active_key_profile(created_profile)
        self.assertTrue(ok, msg)
        ok, msg = keybindings.load_active_profile_bindings()
        self.assertTrue(ok, msg)

        renamed = "custom_renamed"
        ok, msg = keybindings.rename_key_profile(created_profile, renamed)
        self.assertTrue(ok, msg)
        self.assertEqual(keybindings.active_key_profile(), renamed)
        self.assertIn(renamed, keybindings.list_key_profiles())
        self.assertNotIn(created_profile, keybindings.list_key_profiles())
        self.assertTrue(keybindings.profile_keybinding_file_path(2, renamed).exists())

    def test_save_rejects_path_outside_keybindings_dir(self) -> None:
        outside = self.tmp_root.root.parent / "outside-bindings.json"
        ok, _msg = keybindings.save_keybindings_file(2, file_path=str(outside))
        self.assertFalse(ok)

    def test_initialize_allows_split_frozen_profile_root(self) -> None:
        split_root = _SplitRootKeybindingLayout()
        split_root.start()
        self.addCleanup(split_root.stop)

        full_path = keybindings.profile_keybinding_file_path(
            4, keybindings.PROFILE_FULL
        )
        self.assertTrue(full_path.exists())
        self.assertEqual(
            full_path.parent,
            split_root.profiles_dir / keybindings.PROFILE_FULL,
        )

        obsolete_dir = split_root.profiles_dir / keybindings.PROFILE_SMALL
        obsolete_dir.mkdir(parents=True, exist_ok=True)
        (obsolete_dir / "2d.json").write_text("{}", encoding="utf-8")

        keybindings._KEYBINDINGS_INITIALIZED = False
        keybindings.initialize_keybinding_files()

        self.assertFalse(obsolete_dir.exists())
        self.assertTrue((split_root.keybindings_dir / "2d.json").exists())

    def test_invalid_profile_name_is_rejected(self) -> None:
        ok, msg = keybindings.set_active_key_profile("not a valid profile name!")
        self.assertFalse(ok)
        self.assertIn("invalid profile name", msg)

    def test_defaults_payload_rejects_unknown_action_id(self) -> None:
        payload = keybinding_store.load_keybinding_defaults_payload()
        candidate = json.loads(json.dumps(payload))
        candidate["profiles"]["small"]["game"]["d2"]["unknown_action"] = [97]

        with self.assertRaisesRegex(ValueError, "unknown action id"):
            keybinding_store.validate_keybinding_defaults_payload(candidate)

    def test_defaults_payload_accepts_key_name_strings(self) -> None:
        payload = keybinding_store.load_keybinding_defaults_payload()
        candidate = json.loads(json.dumps(payload))
        candidate["profiles"]["small"]["game"]["d2"]["hard_drop"] = ["space"]
        candidate["profiles"]["small"]["system"]["help"] = ["g"]
        candidate["disabled_keys_2d"] = ["left", "right"]

        validated = keybinding_store.validate_keybinding_defaults_payload(candidate)

        self.assertEqual(
            validated["profiles"]["small"]["game"]["d2"]["hard_drop"],
            [pygame.K_SPACE],
        )
        self.assertEqual(
            validated["profiles"]["small"]["system"]["help"],
            [pygame.K_g],
        )
        self.assertEqual(
            validated["disabled_keys_2d"],
            [pygame.K_LEFT, pygame.K_RIGHT],
        )

    def test_defaults_payload_rejects_unknown_key_name_string(self) -> None:
        payload = keybinding_store.load_keybinding_defaults_payload()
        candidate = json.loads(json.dumps(payload))
        candidate["profiles"]["small"]["game"]["d2"]["hard_drop"] = ["spaceship"]

        with self.assertRaisesRegex(ValueError, "unknown key token"):
            keybinding_store.validate_keybinding_defaults_payload(candidate)

    def test_defaults_payload_rejects_wrong_dimension_action(self) -> None:
        payload = keybinding_store.load_keybinding_defaults_payload()
        candidate = json.loads(json.dumps(payload))
        candidate["profiles"]["small"]["game"]["d2"]["move_w_neg"] = [113]

        with self.assertRaisesRegex(ValueError, "not valid for dimension 2"):
            keybinding_store.validate_keybinding_defaults_payload(candidate)

    def test_defaults_payload_requires_builtin_completeness(self) -> None:
        payload = keybinding_store.load_keybinding_defaults_payload()
        candidate = json.loads(json.dumps(payload))
        del candidate["profiles"]["small"]["game"]["d2"]["move_x_neg"]

        with self.assertRaisesRegex(ValueError, "missing required actions"):
            keybinding_store.validate_keybinding_defaults_payload(candidate)

    def test_load_rejects_saved_profile_with_unknown_action(self) -> None:
        path = keybindings.profile_keybinding_file_path(2, keybindings.PROFILE_SMALL)
        payload = json.loads(path.read_text(encoding="utf-8"))
        payload["bindings"]["game"]["unknown_action"] = ["a"]
        path.write_text(json.dumps(payload), encoding="utf-8")

        ok, msg = keybindings.load_keybindings_file(
            2, profile=keybindings.PROFILE_SMALL
        )
        self.assertFalse(ok)
        self.assertIn("unknown action id", msg)

    def test_load_rejects_saved_profile_with_wrong_dimension_action(self) -> None:
        path = keybindings.profile_keybinding_file_path(2, keybindings.PROFILE_SMALL)
        payload = json.loads(path.read_text(encoding="utf-8"))
        payload["bindings"]["game"]["move_w_neg"] = ["q"]
        path.write_text(json.dumps(payload), encoding="utf-8")

        ok, msg = keybindings.load_keybindings_file(
            2, profile=keybindings.PROFILE_SMALL
        )
        self.assertFalse(ok)
        self.assertIn("not valid for dimension 2", msg)

    def test_load_active_custom_profile_does_not_overwrite_invalid_file(self) -> None:
        ok, msg, profile = keybindings.create_auto_profile()
        self.assertTrue(ok, msg)
        assert profile is not None
        profile_name = str(profile)

        custom_path = keybindings.profile_keybinding_file_path(4, profile_name)
        original_payload = json.loads(custom_path.read_text(encoding="utf-8"))
        broken_payload = json.loads(json.dumps(original_payload))
        broken_payload["bindings"]["game"]["move_w_neg"] = ["spaceship"]
        custom_path.write_text(json.dumps(broken_payload), encoding="utf-8")

        ok, msg = keybindings.set_active_key_profile(profile_name)
        self.assertTrue(ok, msg)
        ok, msg = keybindings.load_active_profile_bindings()
        self.assertFalse(ok)
        self.assertIn("unknown key token", msg)

        preserved = json.loads(custom_path.read_text(encoding="utf-8"))
        self.assertEqual(
            preserved["bindings"]["game"]["move_w_neg"],
            ["spaceship"],
        )

    def test_load_sanitizes_stale_non_escape_quit_binding(self) -> None:
        path = keybindings.profile_keybinding_file_path(4, keybindings.PROFILE_SMALL)
        payload = json.loads(path.read_text(encoding="utf-8"))
        payload["bindings"]["system"]["quit"] = ["q", "escape"]
        path.write_text(json.dumps(payload), encoding="utf-8")

        ok, msg = keybindings.load_keybindings_file(
            4, profile=keybindings.PROFILE_SMALL
        )
        self.assertTrue(ok, msg)
        self.assertEqual(keybindings.SYSTEM_KEYS["quit"], (pygame.K_ESCAPE,))

    def test_saved_profile_payload_accepts_partial_custom_override(self) -> None:
        payload = {
            "dimension": 3,
            "profile": "custom_partial",
            "bindings": {
                "game": {
                    "move_x_neg": ["a"],
                }
            },
        }

        validated = keybinding_store.validate_keybinding_file_payload(payload)
        self.assertEqual(validated["profile"], "custom_partial")

    def test_saved_profile_payload_accepts_key_name_strings(self) -> None:
        payload = {
            "dimension": 3,
            "profile": "custom_partial",
            "bindings": {
                "game": {
                    "hard_drop": ["space"],
                }
            },
        }

        validated = keybinding_store.validate_keybinding_file_payload(payload)

        self.assertEqual(
            validated["bindings"]["game"]["hard_drop"],
            [pygame.K_SPACE],
        )

    def test_saved_profile_payload_rejects_duplicate_keycodes(self) -> None:
        payload = {
            "dimension": 2,
            "profile": "custom_conflict",
            "bindings": {
                "system": {"menu": ["p"]},
                "game": {"rotate_xy_pos": ["p"]},
            },
        }

        with self.assertRaisesRegex(ValueError, "conflicts"):
            keybinding_store.validate_keybinding_file_payload(payload)

    def test_keybinding_reference_order_rejects_unknown_group(self) -> None:
        payload = copy.deepcopy(keybindings_catalog._read_catalog_payload())
        payload["reference_groups"]["runtime_order"] = ["system", "rotations"]

        with self.assertRaisesRegex(RuntimeError, "unknown groups"):
            keybindings_catalog._validate_catalog(payload)

    def test_saved_profile_payload_rejects_newer_schema_version(self) -> None:
        path = keybindings.profile_keybinding_file_path(2, keybindings.PROFILE_SMALL)
        payload = json.loads(path.read_text(encoding="utf-8"))
        payload["schema_version"] = (
            keybinding_store.KEYBINDING_PAYLOAD_SCHEMA_VERSION + 1
        )
        path.write_text(json.dumps(payload), encoding="utf-8")

        ok, msg = keybindings.load_keybindings_file(
            2, profile=keybindings.PROFILE_SMALL
        )
        self.assertFalse(ok)
        self.assertIn("newer than this runtime supports", msg)

    def test_rebind_conflict_modes_work(self) -> None:
        original_move_left = keybindings.KEYS_2D["move_x_neg"][0]
        target_key = keybindings.KEYS_2D["move_x_pos"][0]

        ok, msg = keybindings.rebind_action_key(
            2,
            "game",
            "move_x_neg",
            target_key,
            conflict_mode=keybindings.REBIND_CONFLICT_CANCEL,
        )
        self.assertFalse(ok, msg)
        self.assertEqual(keybindings.KEYS_2D["move_x_neg"][0], original_move_left)

        ok, msg = keybindings.rebind_action_key(
            2,
            "game",
            "move_x_neg",
            target_key,
            conflict_mode=keybindings.REBIND_CONFLICT_SWAP,
        )
        self.assertTrue(ok, msg)
        self.assertEqual(keybindings.KEYS_2D["move_x_neg"][0], target_key)
        self.assertEqual(keybindings.KEYS_2D["move_x_pos"][0], original_move_left)

    def test_reset_active_profile_bindings_restores_defaults(self) -> None:
        custom_key = pygame.K_v
        ok, msg = keybindings.rebind_action_key(2, "game", "move_x_neg", custom_key)
        self.assertTrue(ok, msg)
        self.assertEqual(keybindings.KEYS_2D["move_x_neg"][0], custom_key)

        ok, msg = keybindings.reset_active_profile_bindings(2)
        self.assertTrue(ok, msg)
        self.assertNotEqual(keybindings.KEYS_2D["move_x_neg"][0], custom_key)

    def test_camera_rebind_cannot_override_4d_gameplay_key(self) -> None:
        rotation_key = keybindings.KEYS_4D["rotate_zw_neg"][0]
        ok, msg = keybindings.rebind_action_key(4, "camera", "reset", rotation_key)
        self.assertFalse(ok)
        self.assertIn("cannot override", msg.lower())
        self.assertIn(rotation_key, keybindings.KEYS_4D["rotate_zw_neg"])

    def test_small_profile_rotation_ladder_defaults(self) -> None:
        self.assertEqual(keybindings.KEYS_2D["rotate_xy_neg"], (pygame.K_r,))
        self.assertEqual(keybindings.KEYS_2D["rotate_xy_pos"], (pygame.K_t,))
        self.assertEqual(keybindings.KEYS_4D["rotate_xy_neg"], (pygame.K_r,))
        self.assertEqual(keybindings.KEYS_4D["rotate_xy_pos"], (pygame.K_t,))
        self.assertEqual(keybindings.KEYS_4D["rotate_xz_neg"], (pygame.K_f,))
        self.assertEqual(keybindings.KEYS_4D["rotate_xz_pos"], (pygame.K_g,))
        self.assertEqual(keybindings.KEYS_4D["rotate_yz_neg"], (pygame.K_v,))
        self.assertEqual(keybindings.KEYS_4D["rotate_yz_pos"], (pygame.K_b,))
        self.assertEqual(keybindings.KEYS_4D["rotate_xw_neg"], (pygame.K_y,))
        self.assertEqual(keybindings.KEYS_4D["rotate_xw_pos"], (pygame.K_u,))
        self.assertEqual(keybindings.KEYS_4D["rotate_yw_neg"], (pygame.K_h,))
        self.assertEqual(keybindings.KEYS_4D["rotate_yw_pos"], (pygame.K_j,))
        self.assertEqual(keybindings.KEYS_4D["rotate_zw_neg"], (pygame.K_n,))
        self.assertEqual(keybindings.KEYS_4D["rotate_zw_pos"], (pygame.K_m,))

    def test_small_profile_4d_w_movement_defaults(self) -> None:
        self.assertEqual(keybindings.KEYS_4D["move_w_neg"], (pygame.K_q,))
        self.assertEqual(keybindings.KEYS_4D["move_w_pos"], (pygame.K_e,))

    def test_small_profile_2d_explorer_defaults_include_arrow_aliases(self) -> None:
        self.assertEqual(
            keybindings.EXPLORER_KEYS_2D["move_up"],
            (pygame.K_UP, pygame.K_PAGEUP),
        )
        self.assertEqual(
            keybindings.EXPLORER_KEYS_2D["move_down"],
            (pygame.K_DOWN, pygame.K_PAGEDOWN),
        )

    def test_macbook_profile_uses_no_function_keys_for_4d_view(self) -> None:
        ok, msg = keybindings.set_active_key_profile(keybindings.PROFILE_MACBOOK)
        self.assertTrue(ok, msg)
        ok, msg = keybindings.load_active_profile_bindings()
        self.assertTrue(ok, msg)
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_zx_neg"], (pygame.K_1,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_zx_pos"], (pygame.K_2,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_xw_neg"], (pygame.K_3,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_xw_pos"], (pygame.K_4,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_zw_neg"], (pygame.K_5,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_zw_pos"], (pygame.K_6,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["yaw_neg"], (pygame.K_o,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["yaw_pos"], (pygame.K_l,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["yaw_fine_neg"], (pygame.K_MINUS,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["yaw_fine_pos"], (pygame.K_EQUALS,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["cycle_projection"], (pygame.K_9,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["reset"], (pygame.K_0,))
        self.assertEqual(
            keybindings.CAMERA_KEYS_4D["overlay_alpha_dec"], (pygame.K_LEFTBRACKET,)
        )
        self.assertEqual(
            keybindings.CAMERA_KEYS_4D["overlay_alpha_inc"], (pygame.K_RIGHTBRACKET,)
        )
        self.assertEqual(keybindings.KEYS_4D["move_w_neg"], (pygame.K_q,))
        self.assertEqual(keybindings.KEYS_4D["move_w_pos"], (pygame.K_e,))
        self.assertEqual(keybindings.SYSTEM_KEYS["help"], (pygame.K_TAB,))

    def test_tiny_profile_uses_compact_standard_gameplay_defaults(self) -> None:
        ok, msg = keybindings.set_active_key_profile(keybindings.PROFILE_TINY)
        self.assertTrue(ok, msg)
        ok, msg = keybindings.load_active_profile_bindings()
        self.assertTrue(ok, msg)

        self.assertEqual(keybindings.KEYS_2D["move_x_neg"], (pygame.K_a,))
        self.assertEqual(keybindings.KEYS_2D["move_x_pos"], (pygame.K_d,))
        self.assertEqual(keybindings.EXPLORER_KEYS_2D["move_up"], (pygame.K_i,))
        self.assertEqual(keybindings.EXPLORER_KEYS_2D["move_down"], (pygame.K_k,))
        self.assertEqual(keybindings.KEYS_2D["soft_drop"], (pygame.K_s,))
        self.assertEqual(keybindings.KEYS_2D["rotate_xy_neg"], (pygame.K_r,))
        self.assertEqual(keybindings.KEYS_2D["rotate_xy_pos"], (pygame.K_t,))

        self.assertEqual(keybindings.KEYS_3D["move_z_neg"], (pygame.K_w,))
        self.assertEqual(keybindings.KEYS_3D["move_z_pos"], (pygame.K_s,))
        self.assertEqual(keybindings.EXPLORER_KEYS_3D["move_up"], (pygame.K_i,))
        self.assertEqual(keybindings.EXPLORER_KEYS_3D["move_down"], (pygame.K_k,))

        self.assertEqual(keybindings.KEYS_4D["move_z_neg"], (pygame.K_w,))
        self.assertEqual(keybindings.KEYS_4D["move_z_pos"], (pygame.K_s,))
        self.assertEqual(keybindings.EXPLORER_KEYS_4D["move_up"], (pygame.K_i,))
        self.assertEqual(keybindings.EXPLORER_KEYS_4D["move_down"], (pygame.K_k,))
        self.assertEqual(keybindings.KEYS_4D["move_w_neg"], (pygame.K_q,))
        self.assertEqual(keybindings.KEYS_4D["move_w_pos"], (pygame.K_e,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["yaw_fine_neg"], (pygame.K_MINUS,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["yaw_fine_pos"], (pygame.K_EQUALS,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["cycle_projection"], (pygame.K_9,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["reset"], (pygame.K_0,))
        self.assertEqual(keybindings.SYSTEM_KEYS["help"], (pygame.K_TAB,))

    def test_full_profile_preserves_keypad_aliases_with_shared_camera_layout(
        self,
    ) -> None:
        ok, msg = keybindings.set_active_key_profile(keybindings.PROFILE_FULL)
        self.assertTrue(ok, msg)
        ok, msg = keybindings.load_active_profile_bindings()
        self.assertTrue(ok, msg)
        self.assertEqual(
            keybindings.KEYS_4D["move_w_neg"], (pygame.K_q, pygame.K_KP_DIVIDE)
        )
        self.assertEqual(
            keybindings.KEYS_4D["move_w_pos"], (pygame.K_e, pygame.K_KP_MULTIPLY)
        )
        self.assertEqual(
            keybindings.EXPLORER_KEYS_2D["move_up"],
            (pygame.K_UP, pygame.K_PAGEUP, pygame.K_KP1),
        )
        self.assertEqual(
            keybindings.EXPLORER_KEYS_2D["move_down"],
            (pygame.K_DOWN, pygame.K_PAGEDOWN, pygame.K_KP3),
        )
        self.assertEqual(
            keybindings.EXPLORER_KEYS_4D["move_up"], (pygame.K_PAGEUP, pygame.K_KP1)
        )
        self.assertEqual(
            keybindings.EXPLORER_KEYS_4D["move_down"], (pygame.K_PAGEDOWN, pygame.K_KP3)
        )
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_zx_neg"], (pygame.K_1,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_zx_pos"], (pygame.K_2,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_xw_neg"], (pygame.K_3,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_xw_pos"], (pygame.K_4,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_zw_neg"], (pygame.K_5,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_zw_pos"], (pygame.K_6,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["yaw_neg"], (pygame.K_o,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["yaw_pos"], (pygame.K_l,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["yaw_fine_neg"], (pygame.K_KP7,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["yaw_fine_pos"], (pygame.K_KP9,))
        self.assertEqual(
            keybindings.CAMERA_KEYS_4D["cycle_projection"], (pygame.K_9, pygame.K_KP1)
        )
        self.assertEqual(
            keybindings.CAMERA_KEYS_4D["reset"], (pygame.K_0, pygame.K_KP3)
        )
        self.assertEqual(
            keybindings.CAMERA_KEYS_4D["overlay_alpha_dec"], (pygame.K_LEFTBRACKET,)
        )
        self.assertEqual(
            keybindings.CAMERA_KEYS_4D["overlay_alpha_inc"], (pygame.K_RIGHTBRACKET,)
        )

    def test_system_defaults_are_deconflicted_from_rotation_ladder(self) -> None:
        self.assertEqual(keybindings.SYSTEM_KEYS["restart"], (pygame.K_x,))
        self.assertEqual(keybindings.SYSTEM_KEYS["toggle_grid"], (pygame.K_c,))
        gameplay_keys_4d = {
            key for keys in keybindings.KEYS_4D.values() for key in keys
        }
        self.assertNotIn(keybindings.SYSTEM_KEYS["restart"][0], gameplay_keys_4d)
        self.assertNotIn(keybindings.SYSTEM_KEYS["toggle_grid"][0], gameplay_keys_4d)

    def test_system_menu_default_includes_f10(self) -> None:
        menu_keys = keybindings.SYSTEM_KEYS["menu"]
        self.assertIn(pygame.K_p, menu_keys)
        self.assertIn(pygame.K_F10, menu_keys)

    def test_4d_exact_rotation_and_orientation_are_separate(self) -> None:
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_zx_neg"], (pygame.K_1,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_zx_pos"], (pygame.K_2,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_xw_neg"], (pygame.K_3,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_xw_pos"], (pygame.K_4,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_zw_neg"], (pygame.K_5,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["view_zw_pos"], (pygame.K_6,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["yaw_neg"], (pygame.K_o,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["yaw_pos"], (pygame.K_l,))
        # I raises the pitch angle and K lowers it. Godot's 4D look keys move both
        # angles the other way; see TestCrossShellOrientationParity.
        self.assertEqual(keybindings.CAMERA_KEYS_4D["pitch_neg"], (pygame.K_k,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["pitch_pos"], (pygame.K_i,))
        self.assertEqual(keybindings.CAMERA_KEYS_3D["zoom_out"], (pygame.K_7,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["zoom_out"], (pygame.K_7,))
        self.assertEqual(keybindings.CAMERA_KEYS_3D["zoom_in"], (pygame.K_8,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["zoom_in"], (pygame.K_8,))
        self.assertEqual(keybindings.CAMERA_KEYS_3D["cycle_projection"], (pygame.K_9,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["cycle_projection"][0], pygame.K_9)
        self.assertEqual(keybindings.CAMERA_KEYS_3D["reset"], (pygame.K_0,))
        self.assertEqual(keybindings.CAMERA_KEYS_4D["reset"][0], pygame.K_0)


class TestMenuSettingsPersistence(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        pygame.init()

    @classmethod
    def tearDownClass(cls) -> None:
        pygame.quit()

    def setUp(self) -> None:
        self.tmp_root = _TempKeybindingRoot()
        self.tmp_root.start()
        self.addCleanup(self.tmp_root.stop)

    def test_save_and_load_menu_settings_round_trip(self) -> None:
        ok, msg = keybindings.set_active_key_profile(keybindings.PROFILE_FULL)
        self.assertTrue(ok, msg)
        ok, msg = keybindings.load_active_profile_bindings()
        self.assertTrue(ok, msg)

        state = _MenuState2D()
        state.active_profile = keybindings.PROFILE_FULL
        state.settings.width = 13
        state.settings.height = 24
        state.settings.speed_level = 4

        ok, msg = menu_settings_state.save_menu_settings(state, 2)
        self.assertTrue(ok, msg)

        ok, msg = keybindings.set_active_key_profile(keybindings.PROFILE_SMALL)
        self.assertTrue(ok, msg)
        ok, msg = keybindings.load_active_profile_bindings()
        self.assertTrue(ok, msg)

        restored = _MenuState2D()
        ok, msg = menu_settings_state.load_menu_settings(restored, 2)
        self.assertTrue(ok, msg)

        self.assertEqual(restored.settings.width, 13)
        self.assertEqual(restored.settings.height, 24)
        self.assertEqual(restored.settings.speed_level, 4)
        self.assertEqual(restored.active_profile, keybindings.PROFILE_FULL)
        self.assertEqual(keybindings.active_key_profile(), keybindings.PROFILE_SMALL)

    def test_reset_menu_settings_restores_defaults(self) -> None:
        state = _MenuState2D()
        state.settings.width = 16
        state.settings.height = 29
        state.settings.speed_level = 9

        ok, msg = keybindings.set_active_key_profile(keybindings.PROFILE_FULL)
        self.assertTrue(ok, msg)
        ok, msg = keybindings.load_active_profile_bindings()
        self.assertTrue(ok, msg)

        ok, msg = menu_settings_state.reset_menu_settings_to_defaults(state, 2)
        self.assertTrue(ok, msg)

        self.assertEqual(state.settings.width, 10)
        self.assertEqual(state.settings.height, 20)
        self.assertEqual(state.settings.speed_level, 1)
        self.assertEqual(state.active_profile, keybindings.PROFILE_SMALL)
        self.assertEqual(keybindings.active_key_profile(), keybindings.PROFILE_FULL)

    def test_load_payload_backfills_missing_mode_fields(self) -> None:
        menu_settings_state.STATE_DIR.mkdir(parents=True, exist_ok=True)
        payload = {
            "version": 1,
            "active_profile": keybindings.PROFILE_FULL,
            "last_mode": "4d",
            "settings": {
                "2d": {
                    "width": 12,
                    "height": 21,
                }
            },
        }
        menu_settings_state.STATE_FILE.write_text(json.dumps(payload), encoding="utf-8")

        loaded = menu_settings_state.load_app_settings_payload()
        settings_2d = loaded["settings"]["2d"]
        self.assertEqual(settings_2d["width"], 12)
        self.assertEqual(settings_2d["height"], 21)
        self.assertEqual(settings_2d["bot_mode_index"], 0)
        self.assertEqual(settings_2d["bot_profile_index"], 1)
        self.assertEqual(loaded["settings"]["3d"]["bot_budget_ms"], 20)
        self.assertEqual(loaded["settings"]["4d"]["bot_budget_ms"], 32)
        self.assertEqual(loaded["active_profile"], keybindings.PROFILE_FULL)

    def test_save_app_settings_payload_preserves_default_nested_fields(self) -> None:
        ok, msg = menu_settings_state.save_app_settings_payload(
            {
                "active_profile": keybindings.PROFILE_FULL,
                "settings": {"2d": {"width": 11}},
            }
        )
        self.assertTrue(ok, msg)

        loaded = menu_settings_state.load_app_settings_payload()
        self.assertEqual(loaded["active_profile"], keybindings.PROFILE_FULL)
        self.assertEqual(loaded["settings"]["2d"]["width"], 11)
        self.assertEqual(loaded["settings"]["2d"]["bot_algorithm_index"], 0)
        self.assertEqual(loaded["settings"]["2d"]["bot_profile_index"], 1)

    def test_missing_state_file_loads_external_defaults(self) -> None:
        defaults = menu_config.default_settings_payload()
        loaded = menu_settings_state.load_app_settings_payload()

        self.assertEqual(loaded["version"], defaults["version"])
        self.assertEqual(loaded["active_profile"], defaults["active_profile"])
        self.assertEqual(
            loaded["settings"]["2d"]["width"], defaults["settings"]["2d"]["width"]
        )
        self.assertEqual(
            loaded["settings"]["3d"]["depth"], defaults["settings"]["3d"]["depth"]
        )
        self.assertEqual(
            loaded["settings"]["4d"]["fourth"], defaults["settings"]["4d"]["fourth"]
        )
        self.assertEqual(
            loaded["display"]["overlay_transparency"],
            defaults["display"]["overlay_transparency"],
        )

    def test_display_overlay_transparency_is_clamped_and_persisted(self) -> None:
        ok, msg = menu_settings_state.save_display_settings(overlay_transparency=2.5)
        self.assertTrue(ok, msg)
        payload = menu_settings_state.get_display_settings()
        self.assertEqual(payload["overlay_transparency"], 0.9)

        ok, msg = menu_settings_state.save_display_settings(overlay_transparency=0.01)
        self.assertTrue(ok, msg)
        payload = menu_settings_state.get_display_settings()
        self.assertEqual(payload["overlay_transparency"], 0.01)

    def test_global_game_seed_persists_across_all_modes(self) -> None:
        ok, msg = menu_settings_state.save_global_game_seed(424242)
        self.assertTrue(ok, msg)
        self.assertEqual(menu_settings_state.get_global_game_seed(), 424242)

        payload = menu_settings_state.load_app_settings_payload()
        for mode_key in ("2d", "3d", "4d"):
            self.assertEqual(payload["settings"][mode_key]["game_seed"], 424242)

    def test_global_game_seed_is_clamped_on_save(self) -> None:
        ok, msg = menu_settings_state.save_global_game_seed(2_000_000_000)
        self.assertTrue(ok, msg)
        self.assertEqual(menu_settings_state.get_global_game_seed(), 999_999_999)

    def test_mode_speedup_settings_are_loaded_with_defaults(self) -> None:
        settings = menu_settings_state.mode_shared_gameplay_settings("2d")
        self.assertIn("auto_speedup_enabled", settings)
        self.assertIn("lines_per_level", settings)
        self.assertIn("random_mode_index", settings)
        self.assertIn("topology_advanced", settings)
        self.assertIn("kick_level_index", settings)
        self.assertIn("endgame_preset_id", settings)
        self.assertIn("endgame_boundary_response", settings)
        self.assertIn("endgame_particle_collisions", settings)
        self.assertIn("rotation_animation_duration_ms_2d", settings)
        self.assertIn("rotation_animation_duration_ms_nd", settings)
        self.assertIn("translation_animation_duration_ms", settings)
        self.assertIn("rotation_animation_mode", settings)
        self.assertIn(settings["auto_speedup_enabled"], (0, 1))
        self.assertIn(settings["random_mode_index"], (0, 1))
        self.assertIn(settings["topology_advanced"], (0, 1))
        self.assertGreaterEqual(settings["kick_level_index"], 0)
        self.assertIn(
            settings["endgame_preset_id"],
            ("default_orbit", "wrap_all", "invert_all", "sphere"),
        )
        self.assertIn(
            settings["endgame_boundary_response"],
            ("escape", "bounce"),
        )
        self.assertIn(
            settings["endgame_particle_collisions"],
            ("off", "on"),
        )
        self.assertGreaterEqual(settings["lines_per_level"], 1)
        self.assertIn(
            settings["rotation_animation_mode"],
            ("cellwise_sliding", "rigid_piece_rotation"),
        )
        self.assertGreaterEqual(settings["rotation_animation_duration_ms_2d"], 0)
        self.assertGreaterEqual(settings["rotation_animation_duration_ms_nd"], 0)
        self.assertGreaterEqual(settings["translation_animation_duration_ms"], 0)

    def test_save_shared_gameplay_settings_updates_all_modes(self) -> None:
        ok, msg = menu_settings_state.save_shared_gameplay_settings(
            random_mode_index=1,
            topology_advanced=1,
            kick_level_index=2,
            endgame_preset_id="sphere",
            endgame_boundary_response="bounce",
            endgame_particle_collisions="on",
            auto_speedup_enabled=0,
            lines_per_level=17,
            rotation_animation_mode="cellwise_sliding",
            rotation_animation_duration_ms_2d=340,
            rotation_animation_duration_ms_nd=360,
            translation_animation_duration_ms=140,
        )
        self.assertTrue(ok, msg)
        payload = menu_settings_state.load_app_settings_payload()
        for mode_key in ("2d", "3d", "4d"):
            mode_settings = payload["settings"][mode_key]
            self.assertEqual(mode_settings["random_mode_index"], 1)
            self.assertEqual(mode_settings["topology_advanced"], 1)
            self.assertEqual(mode_settings["kick_level_index"], 2)
            self.assertEqual(mode_settings["endgame_preset_id"], "sphere")
            self.assertEqual(mode_settings["endgame_boundary_response"], "bounce")
            self.assertEqual(mode_settings["endgame_particle_collisions"], "on")
            self.assertEqual(mode_settings["auto_speedup_enabled"], 0)
            self.assertEqual(mode_settings["lines_per_level"], 17)
            self.assertEqual(
                mode_settings["rotation_animation_mode"], "cellwise_sliding"
            )
            self.assertEqual(mode_settings["rotation_animation_duration_ms_2d"], 340)
            self.assertEqual(mode_settings["rotation_animation_duration_ms_nd"], 360)
            self.assertEqual(mode_settings["translation_animation_duration_ms"], 140)
        self.assertEqual(menu_settings_state.mode_animation_settings("2d"), (340, 140))
        self.assertEqual(menu_settings_state.mode_animation_settings("3d"), (360, 140))
        self.assertEqual(menu_settings_state.mode_animation_settings("4d"), (360, 140))
        self.assertEqual(
            menu_settings_state.mode_rotation_animation_mode("3d"),
            "cellwise_sliding",
        )

    def test_load_menu_settings_sanitizes_invalid_profile_and_mode(self) -> None:
        payload = menu_settings_state._default_settings_payload()
        payload["active_profile"] = "../bad profile"
        payload["last_mode"] = "invalid"
        menu_settings_state.STATE_DIR.mkdir(parents=True, exist_ok=True)
        menu_settings_state.STATE_FILE.write_text(json.dumps(payload), encoding="utf-8")

        state = _MenuState2D()
        ok, msg = menu_settings_state.load_menu_settings(state, 2)
        self.assertTrue(ok, msg)
        self.assertEqual(state.active_profile, keybindings.PROFILE_SMALL)
        self.assertEqual(keybindings.active_key_profile(), keybindings.PROFILE_SMALL)

    def test_settings_schema_mode_key_mapping(self) -> None:
        from tet4d.engine.runtime.settings_schema import mode_key_for_dimension

        self.assertEqual(mode_key_for_dimension(2), "2d")
        self.assertEqual(mode_key_for_dimension(3), "3d")
        self.assertEqual(mode_key_for_dimension(4), "4d")
        with self.assertRaises(ValueError):
            mode_key_for_dimension(5)

    def test_settings_schema_clamp_helpers(self) -> None:
        from tet4d.engine.runtime.settings_schema import (
            clamp_animation_duration_ms,
            clamp_game_seed,
            clamp_lines_per_level,
            clamp_overlay_transparency,
            clamp_toggle_index,
            sanitize_text,
        )

        self.assertEqual(clamp_overlay_transparency(-1.0, default=0.25), 0.0)
        self.assertEqual(clamp_overlay_transparency(1.0, default=0.25), 0.9)
        self.assertEqual(clamp_game_seed(-1, default=1337), 0)
        self.assertEqual(clamp_game_seed(2_000_000_000, default=1337), 999_999_999)
        self.assertEqual(clamp_toggle_index(True, default=0), 1)
        self.assertEqual(clamp_toggle_index(-1, default=1), 0)
        self.assertEqual(clamp_lines_per_level(-9, default=10), 1)
        self.assertEqual(clamp_lines_per_level(999, default=10), 999)
        self.assertEqual(clamp_animation_duration_ms(-1, default=120), 0)
        self.assertEqual(clamp_animation_duration_ms(999, default=120), 600)
        self.assertEqual(
            sanitize_text("ok\x00bad\nsafe", max_length=32),
            "okbadsafe",
        )


# A shipped profile must never bind one physical key to two actions inside the
# same dispatch context: `dispatch_bound_action` resolves the first match, so a
# collision silently disables one action instead of failing loudly.
#
# Every entry here is an explicit, documented exception and must record why the
# duplicate is intentional. An empty mapping means "no exceptions are allowed".
# Key: (source label, context path, key token) -> reason.
DOCUMENTED_KEY_COLLISION_EXCEPTIONS: dict[tuple[str, str, str], str] = {}


def _leaf_binding_contexts(node: object, path: str = "") -> list[tuple[str, dict]]:
    """Yield (context path, {action: [keys]}) for every leaf binding table."""
    if not isinstance(node, dict):
        return []
    values = list(node.values())
    if values and all(isinstance(value, list) for value in values):
        return [(path, node)]
    contexts: list[tuple[str, dict]] = []
    for name, child in node.items():
        contexts.extend(_leaf_binding_contexts(child, f"{path}/{name}"))
    return contexts


class TestShippedProfileKeyCollisions(unittest.TestCase):
    """Intra-context key-collision invariant for every shipped profile."""

    def _shipped_sources(self) -> list[tuple[str, object]]:
        root = project_config.project_root_path()
        sources: list[tuple[str, object]] = []
        for dimension in (2, 3, 4):
            path = root / "keybindings" / f"{dimension}d.json"
            sources.append((str(path.relative_to(root)), json.loads(path.read_text())))
        defaults_path = project_config.keybindings_defaults_path()
        sources.append(
            (
                str(defaults_path.relative_to(root)),
                json.loads(defaults_path.read_text()),
            )
        )
        return sources

    def test_shipped_profiles_have_no_intra_context_key_collisions(self) -> None:
        collisions: list[str] = []
        checked_contexts = 0
        for label, payload in self._shipped_sources():
            for context, bindings in _leaf_binding_contexts(payload):
                checked_contexts += 1
                bound: dict[object, list[str]] = {}
                for action, keys in bindings.items():
                    for key in keys:
                        bound.setdefault(key, []).append(action)
                for key, actions in sorted(
                    bound.items(), key=lambda item: str(item[0])
                ):
                    if len(actions) < 2:
                        continue
                    if (
                        label,
                        context,
                        str(key),
                    ) in DOCUMENTED_KEY_COLLISION_EXCEPTIONS:
                        continue
                    collisions.append(
                        f"{label}{context}: key {key!r} bound to {sorted(actions)}"
                    )
        self.assertGreater(checked_contexts, 0, "no shipped binding contexts found")
        self.assertEqual(collisions, [], "shipped profiles contain key collisions")

    def test_exact_basis_and_continuous_orientation_do_not_share_number_row(
        self,
    ) -> None:
        """Keys 3-6 belong to the exact basis turns, never to yaw/pitch."""
        exact_basis_actions = {
            "view_zx_neg",
            "view_zx_pos",
            "view_xw_neg",
            "view_xw_pos",
            "view_zw_neg",
            "view_zw_pos",
        }
        continuous_actions = {"yaw_neg", "yaw_pos", "pitch_neg", "pitch_pos"}
        overlaps: list[str] = []
        for label, payload in self._shipped_sources():
            for context, bindings in _leaf_binding_contexts(payload):
                exact_keys: set[object] = set()
                continuous_keys: set[object] = set()
                for action, keys in bindings.items():
                    if action in exact_basis_actions:
                        exact_keys.update(keys)
                    elif action in continuous_actions:
                        continuous_keys.update(keys)
                shared = exact_keys & continuous_keys
                if shared:
                    overlaps.append(
                        f"{label}{context}: shared {sorted(map(str, shared))}"
                    )
        self.assertEqual(overlaps, [], "exact basis turns share keys with yaw/pitch")

    def test_shipped_keybinding_files_are_canonically_formatted(self) -> None:
        """Shipped stores must match what `atomic_write_json` would produce."""
        root = project_config.project_root_path()
        for dimension in (2, 3, 4):
            path = root / "keybindings" / f"{dimension}d.json"
            raw = path.read_text()
            canonical = (
                json.dumps(
                    json.loads(raw), ensure_ascii=False, indent=2, sort_keys=True
                )
                + "\n"
            )
            self.assertEqual(
                raw,
                canonical,
                f"{path.relative_to(root)} is not canonically formatted",
            )


class TestCrossShellOrientationParity(unittest.TestCase):
    """Both shells share one 4D rotation convention; their look keys differ.

    Both shells render 4D content through the same world frame (the Godot
    mapper reproduces `projection3d.raw_to_world` exactly) and compose
    orientation identically: an active `+yaw` rotation about +Y followed by an
    active `+pitch` rotation about +X.

      pygame: `projection3d.transform_point(world, yaw_deg, pitch_deg)`
      Godot:  `SliceLocalOrientation.passive_render_basis()`
              = Basis(RIGHT, local_pitch) * Basis(UP, local_yaw)

    The look keys differ on purpose: Godot's 4D boards turn on screen as its 3D
    boards do, which moves both slice angles the other way (owner decision,
    2026-12-24; `test_tilt_direction.gd` measures it). These are the Godot Live-4D bindings this parity is asserted
    against, from the `VIEW_ACTIONS` rows in `scripts/input/live_input_contract.gd`
    and `_nudge_view_look` in `scripts/app/trace_replay_app.gd`:

      O -> raises local_yaw     L -> lowers local_yaw
      I -> lowers local_pitch   K -> raises local_pitch
    """

    GODOT_LIVE_4D_ORIENTATION_KEYS: ClassVar[dict[str, int]] = {
        "yaw_neg": pygame.K_l,
        "yaw_pos": pygame.K_o,
        "pitch_neg": pygame.K_i,
        "pitch_pos": pygame.K_k,
    }

    def test_pygame_4d_look_keys_are_the_reverse_of_godots(self) -> None:
        godot = self.GODOT_LIVE_4D_ORIENTATION_KEYS
        for axis in ("yaw", "pitch"):
            for pygame_way, godot_way in (("neg", "pos"), ("pos", "neg")):
                with self.subTest(axis=axis, way=pygame_way):
                    self.assertEqual(
                        keybindings.CAMERA_KEYS_4D[f"{axis}_{pygame_way}"],
                        (godot[f"{axis}_{godot_way}"],),
                    )

    def test_both_shells_share_the_same_rotation_convention(self) -> None:
        """Guards the premise the key parity rests on.

        `projection3d.transform_point` must apply the same active rotations
        that Godot's `Basis(UP, yaw)` / `Basis(RIGHT, pitch)` apply, so that
        equal-signed angles produce equal content motion in both shells.
        """
        import math

        from tet4d.ui.pygame.projection3d import transform_point

        def godot_basis_up(point, angle):
            x, y, z = point
            cos_a, sin_a = math.cos(angle), math.sin(angle)
            return (cos_a * x + sin_a * z, y, -sin_a * x + cos_a * z)

        def godot_basis_right(point, angle):
            x, y, z = point
            cos_a, sin_a = math.cos(angle), math.sin(angle)
            return (x, cos_a * y - sin_a * z, sin_a * y + cos_a * z)

        point = (1.0, 2.0, 3.0)
        for degrees in (-90.0, -30.0, 30.0, 90.0):
            radians = math.radians(degrees)
            with self.subTest(degrees=degrees, axis="yaw"):
                for actual, expected in zip(
                    transform_point(point, degrees, 0.0),
                    godot_basis_up(point, radians),
                ):
                    self.assertAlmostEqual(actual, expected, places=9)
            with self.subTest(degrees=degrees, axis="pitch"):
                for actual, expected in zip(
                    transform_point(point, 0.0, degrees),
                    godot_basis_right(point, radians),
                ):
                    self.assertAlmostEqual(actual, expected, places=9)
