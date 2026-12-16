from __future__ import annotations

import json
import shutil
from pathlib import Path

from tools.governance.check_godot_settings_externalization import (
    POLICY_PACK_PATH,
    validate_repository,
)

REPO_ROOT = Path(__file__).resolve().parents[3]


def _contract_root(tmp_path: Path) -> Path:
    policy = json.loads((REPO_ROOT / POLICY_PACK_PATH).read_text(encoding="utf-8"))
    contract = policy["governance"]["godot_settings_externalization_contract"]
    copied_paths = (
        POLICY_PACK_PATH,
        Path(contract["registry_path"]),
        Path(contract["registry_loader_path"]),
        Path(contract["store_path"]),
    )
    registry = json.loads(
        (REPO_ROOT / contract["registry_path"]).read_text(encoding="utf-8")
    )
    copied_paths += tuple(
        Path(declaration["consumer"])
        for declaration in registry.get("legacy_setting_migrations", {}).values()
    )
    for key in ("visual_tuning", "camera_tuning"):
        tuning = contract[key]
        copied_paths += (Path(tuning["config_path"]), Path(tuning["loader_path"]))
        copied_paths += tuple(Path(path) for path in tuning["consumer_paths"])
    for relative_path in copied_paths:
        destination = tmp_path / relative_path
        destination.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(REPO_ROOT / relative_path, destination)
    return tmp_path


def _registry(root: Path) -> tuple[Path, dict]:
    policy = json.loads((root / POLICY_PACK_PATH).read_text(encoding="utf-8"))
    registry_path = (
        root
        / policy["governance"]["godot_settings_externalization_contract"][
            "registry_path"
        ]
    )
    return registry_path, json.loads(registry_path.read_text(encoding="utf-8"))


def _write_registry(path: Path, registry: dict) -> None:
    path.write_text(json.dumps(registry, indent=2) + "\n", encoding="utf-8")


def test_repository_satisfies_settings_externalization_contract() -> None:
    assert validate_repository(REPO_ROOT) == []


def test_gate_rejects_missing_external_default(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    path, registry = _registry(root)
    del registry["settings"][0]["default"]
    _write_registry(path, registry)

    assert any(
        "missing required fields" in issue for issue in validate_repository(root)
    )


def test_gate_rejects_persistence_policy_drift(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    path, registry = _registry(root)
    registry["settings"][0]["persist"] = False
    _write_registry(path, registry)

    assert any("persist is false" in issue for issue in validate_repository(root))


def test_gate_rejects_registry_store_schema_and_path_drift(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    path, registry = _registry(root)
    registry["schema_version"] += 1
    _write_registry(path, registry)
    store_path = root / "godot/Tet4D.Godot/scripts/ui/settings/settings_store.gd"
    store_path.write_text(
        store_path.read_text(encoding="utf-8").replace(
            "user://shell_settings.json", "res://shell_settings.json"
        ),
        encoding="utf-8",
    )

    issues = validate_repository(root)
    assert any("schema drift" in issue for issue in issues)
    assert any("user-data path drift" in issue for issue in issues)


def test_gate_rejects_unknown_runtime_setting(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    consumer = root / "godot/Tet4D.Godot/scripts/ui/settings/contract_test_consumer.gd"
    consumer.write_text(
        'func apply(store):\n\treturn store.value("display.code_only")\n',
        encoding="utf-8",
    )

    assert any(
        "unknown setting id display.code_only" in issue
        for issue in validate_repository(root)
    )


def test_gate_allows_declared_non_setting_role_token(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    consumer = root / "godot/Tet4D.Godot/scripts/ui/settings/contract_test_consumer.gd"
    consumer.write_text(
        'const PRESENTATION_ROLE := "board.enclosure"\n',
        encoding="utf-8",
    )

    assert validate_repository(root) == []


def test_gate_rejects_duplicate_runtime_default(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    consumer = root / "godot/Tet4D.Godot/scripts/ui/settings/contract_test_consumer.gd"
    consumer.write_text(
        'const FALLBACKS := {"display.window_mode": "windowed"}\n',
        encoding="utf-8",
    )

    assert any(
        "duplicates the registry default for display.window_mode" in issue
        for issue in validate_repository(root)
    )


def test_gate_confines_legacy_key_to_declared_migration_owner(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    assert validate_repository(root) == []
    consumer = root / "godot/Tet4D.Godot/scripts/ui/settings/wrong_consumer.gd"
    consumer.write_text('const KEY := "display.grid_visible"\n', encoding="utf-8")
    assert any(
        "unknown setting id display.grid_visible" in issue
        for issue in validate_repository(root)
    )


def test_gate_rejects_legacy_migration_without_known_replacement(
    tmp_path: Path,
) -> None:
    root = _contract_root(tmp_path)
    path, registry = _registry(root)
    for replacement in ("display.missing", None, [], {}):
        registry["legacy_setting_migrations"]["display.grid_visible"]["replacement"] = (
            replacement
        )
        _write_registry(path, registry)
        assert any(
            "invalid legacy setting migration" in issue
            for issue in validate_repository(root)
        )


def test_gate_rejects_escaping_legacy_migration_consumer(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    path, registry = _registry(root)
    registry["legacy_setting_migrations"]["display.grid_visible"]["consumer"] = (
        "../outside.gd"
    )
    _write_registry(path, registry)
    assert any(
        "invalid migration consumer" in issue for issue in validate_repository(root)
    )


def test_gate_rejects_missing_legacy_migration_consumer(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    path, registry = _registry(root)
    registry["legacy_setting_migrations"]["display.grid_visible"]["consumer"] = (
        "godot/Tet4D.Godot/scripts/missing.gd"
    )
    _write_registry(path, registry)
    assert any(
        "invalid migration consumer" in issue for issue in validate_repository(root)
    )


def test_gate_rejects_malformed_legacy_migrations(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    path, registry = _registry(root)
    registry["legacy_setting_migrations"] = []
    _write_registry(path, registry)
    assert "legacy setting migrations must be an object" in validate_repository(root)


def _tuning(root: Path, key: str = "visual_tuning") -> dict:
    policy = json.loads((root / POLICY_PACK_PATH).read_text(encoding="utf-8"))
    return policy["governance"]["godot_settings_externalization_contract"][key]


def test_gate_rejects_tuning_constant_in_consumer(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    consumer = root / _tuning(root)["consumer_paths"][0]
    consumer.write_text(
        consumer.read_text(encoding="utf-8") + "\nconst LUMINOUS_HALO_ALPHA := 0.45\n",
        encoding="utf-8",
    )
    issues = validate_repository(root)
    assert any(
        "declares tuning constant LUMINOUS_HALO_ALPHA" in issue for issue in issues
    )


def test_gate_rejects_consumer_that_bypasses_loader(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    tuning = _tuning(root)
    consumer = root / tuning["loading_consumer_paths"][0]
    loader_resource = "res://" + str(
        Path(tuning["loader_path"]).relative_to("godot/Tet4D.Godot")
    )
    consumer.write_text(
        consumer.read_text(encoding="utf-8").replace(
            loader_resource, "res://elsewhere.gd"
        ),
        encoding="utf-8",
    )
    issues = validate_repository(root)
    assert any("must read tuning through" in issue for issue in issues)


def test_gate_rejects_missing_tuning_config(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    (root / _tuning(root)["config_path"]).unlink()
    issues = validate_repository(root)
    assert any("visual tuning config" in issue for issue in issues)


def test_contract_root_copy_satisfies_contract(tmp_path: Path) -> None:
    assert validate_repository(_contract_root(tmp_path)) == []


def test_gate_rejects_camera_constant_in_consumer(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    consumer = root / _tuning(root, "camera_tuning")["consumer_paths"][0]
    consumer.write_text(
        consumer.read_text(encoding="utf-8") + "\nconst LIVE_3D_FIT_MARGIN := 1.04\n",
        encoding="utf-8",
    )
    issues = validate_repository(root)
    assert any(
        "declares tuning constant LIVE_3D_FIT_MARGIN" in issue for issue in issues
    )


def test_gate_rejects_camera_consumer_that_bypasses_loader(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    tuning = _tuning(root, "camera_tuning")
    consumer = root / tuning["loading_consumer_paths"][0]
    loader_resource = "res://" + str(
        Path(tuning["loader_path"]).relative_to("godot/Tet4D.Godot")
    )
    consumer.write_text(
        consumer.read_text(encoding="utf-8").replace(
            loader_resource, "res://elsewhere.gd"
        ),
        encoding="utf-8",
    )
    issues = validate_repository(root)
    assert any(
        f"{tuning['loading_consumer_paths'][0]} must read tuning through" in issue
        for issue in issues
    )


def test_gate_rejects_camera_config_without_views(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    config_path = root / _tuning(root, "camera_tuning")["config_path"]
    config = json.loads(config_path.read_text(encoding="utf-8"))
    del config["views"]
    config_path.write_text(json.dumps(config), encoding="utf-8")
    issues = validate_repository(root)
    assert any("must declare a views section" in issue for issue in issues)


def test_gate_rejects_missing_camera_contract(tmp_path: Path) -> None:
    root = _contract_root(tmp_path)
    policy_path = root / POLICY_PACK_PATH
    policy = json.loads(policy_path.read_text(encoding="utf-8"))
    del policy["governance"]["godot_settings_externalization_contract"]["camera_tuning"]
    policy_path.write_text(json.dumps(policy), encoding="utf-8")
    issues = validate_repository(root)
    assert "camera tuning contract is missing" in issues
