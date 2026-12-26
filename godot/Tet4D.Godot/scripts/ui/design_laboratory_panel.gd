extends PanelContainer

class_name DesignLaboratoryPanel

const ResponsivePanelPolicy = preload("res://scripts/ui/responsive_panel_policy.gd")
const BuiltInStyleCatalogScript = preload("res://scripts/presentation/built_in_style_catalog.gd")
const PresentationProfileLibraryScript = preload("res://scripts/presentation/presentation_profile_library.gd")
const PresentationProfileScript = preload("res://scripts/presentation/presentation_profile.gd")
const DesignScenarioCatalogScript = preload("res://scripts/design_lab/design_scenario_catalog.gd")
const DesignPresetResolverScript = preload("res://scripts/design_lab/design_preset_resolver.gd")
const DesignComparisonSessionScript = preload("res://scripts/design_lab/design_comparison_session.gd")
const DesignEvaluationStoreScript = preload("res://scripts/design_lab/design_evaluation_store.gd")
const DesignCaptureOperationScript = preload("res://scripts/design_lab/design_capture_operation.gd")
const DesignCaptureStoreScript = preload("res://scripts/design_lab/design_capture_store.gd")
const DesignExportBundleScript = preload("res://scripts/design_lab/design_export_bundle.gd")
const DesignExportTransportScript = preload("res://scripts/design_lab/design_export_transport.gd")

signal close_requested()

const DEFAULT_EXPORT_DIRECTORY := "user://design_lab/exports"

var _registry
var _catalog
var _library
var _scenarios
var _resolver
var _comparison = DesignComparisonSessionScript.new()
var _evaluations = DesignEvaluationStoreScript.new()
var _captures = DesignCaptureStoreScript.new()
var _exporter
var _transport = DesignExportTransportScript.new()
var _last_export: Dictionary = {}
var _load_scenario: Callable
var _ensure_current: Callable
var _apply_selection: Callable
var _apply_style: Callable
var _apply_profile: Callable
var _current_fingerprint: Callable
var _capture_ui_revision := 0
var _capture_operation = DesignCaptureOperationScript.new()
var _capture_buttons: Array[Button] = []
var _capture_readiness: Callable
var _capture_image: Callable
var _build_identity: Callable
var _edit_candidate: Callable

var _scenario_select: OptionButton
var _catalog_select: OptionButton
var _pending_arms: Dictionary = {}
var _blind_check: CheckBox
var _arm_a_assignment: Label
var _arm_b_assignment: Label
var _arm_a_button: Button
var _arm_b_button: Button
var _toggle_button: Button
var _status: Label
var _preset_detail: Label
var _preference_select: OptionButton
var _rating_inputs: Dictionary = {}
var _notes: TextEdit
var _nominate_select: OptionButton
var _share_button: Button


func configure(registry, callbacks: Dictionary) -> bool:
	_registry = registry
	if _registry == null:
		return false
	_catalog = BuiltInStyleCatalogScript.new(_registry)
	_library = PresentationProfileLibraryScript.new(_registry)
	_scenarios = DesignScenarioCatalogScript.new(_registry)
	_resolver = DesignPresetResolverScript.new(_catalog, _library)
	_exporter = DesignExportBundleScript.new(_registry)
	_load_scenario = callbacks.get("load_scenario", Callable())
	_apply_profile = callbacks.get("apply_profile", Callable())
	_apply_style = callbacks.get("apply_style", _apply_profile)
	_ensure_current = callbacks.get("ensure_current", Callable())
	_apply_selection = callbacks.get("apply_selection", Callable())
	if callbacks.has("comparison"):
		_comparison.preview = callbacks["comparison"]
	_current_fingerprint = callbacks.get("current_fingerprint", Callable())
	_capture_image = callbacks.get("capture_image", Callable())
	_capture_readiness = callbacks.get("capture_readiness", Callable())
	_build_identity = callbacks.get("build_identity", Callable())
	_edit_candidate = callbacks.get("edit_candidate", Callable())
	if [_load_scenario, _apply_profile, _current_fingerprint, _capture_image, _build_identity, _edit_candidate].any(func(callback: Callable) -> bool: return not callback.is_valid()):
		return false
	_build_ui()
	_refresh_catalogs()
	return _catalog.diagnostics().is_empty() and _scenarios.diagnostics().is_empty()


func open() -> void:
	visible = true
	_refresh_catalogs()
	if _scenario_select != null:
		_scenario_select.grab_focus()


func close() -> void:
	_cancel_capture()
	visible = false


func _exit_tree() -> void:
	_cancel_capture()


func comparison_active() -> bool:
	return _comparison.active()


func show_comparison_arm(arm: String) -> bool:
	_cancel_capture()
	return _activate_arm(arm)


func end_comparison() -> void:
	_cancel_capture()
	_comparison.end()


func interaction_owns_input() -> bool:
	return visible


func deterministic_snapshot() -> Dictionary:
	return {
		"visible": visible,
		"capture_busy": _capture_operation.busy(),
		"scenario_count": _scenarios.list_scenarios().size() if _scenarios != null else 0,
		"preset_count": _resolver.list_presets().size() if _resolver != null else 0,
		"comparison": _comparison.snapshot(),
		"status": _status.text if _status != null else "",
		"export_transport": str(_transport.profile().export_transport_id()),
	}


func _build_ui() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	name = "DesignLaboratoryPanel"
	custom_minimum_size = Vector2.ZERO
	var margin := MarginContainer.new()
	for side in ["left", "top", "right", "bottom"]:
		margin.add_theme_constant_override("margin_%s" % side, 16)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 10)
	margin.add_child(root)
	var header := HFlowContainer.new()
	root.add_child(header)
	var title := Label.new()
	title.text = "DESIGN LABORATORY"
	title.theme_type_variation = "AccentLabel"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	var close_button := Button.new()
	close_button.text = "Close"
	close_button.pressed.connect(func() -> void: close_requested.emit())
	header.add_child(close_button)
	var subtitle := Label.new()
	subtitle.text = "Compare frozen presentation presets on one deterministic state. Production defaults never change."
	subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	subtitle.theme_type_variation = "SecondaryLabel"
	root.add_child(subtitle)
	var scroll := ScrollContainer.new()
	scroll.name = "LaboratoryContentScroll"
	ResponsivePanelPolicy.configure_scroll(scroll)
	root.add_child(scroll)
	var form := VBoxContainer.new()
	form.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_theme_constant_override("separation", 8)
	scroll.add_child(form)
	form.add_child(_section_label("SCENARIO"))
	_scenario_select = OptionButton.new()
	_scenario_select.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form.add_child(_scenario_select)
	form.add_child(_section_label("PRESET CATALOG"))
	_catalog_select = OptionButton.new()
	_catalog_select.name = "PresetCatalogSelect"
	form.add_child(_labeled_control("Preset", _catalog_select))
	_catalog_select.item_selected.connect(func(_index: int) -> void: _update_preset_detail())
	_preset_detail = Label.new()
	_preset_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preset_detail.theme_type_variation = "SecondaryLabel"
	form.add_child(_preset_detail)
	var catalog_actions := HFlowContainer.new()
	var apply_button := Button.new()
	apply_button.name = "ApplyLiveButton"
	apply_button.text = "Apply Live"
	apply_button.pressed.connect(_apply_selected)
	catalog_actions.add_child(apply_button)
	var set_a_button := Button.new()
	set_a_button.name = "SetArmAButton"
	set_a_button.text = "Set as A"
	set_a_button.pressed.connect(_set_selected_arm.bind("A"))
	catalog_actions.add_child(set_a_button)
	var set_b_button := Button.new()
	set_b_button.name = "SetArmBButton"
	set_b_button.text = "Set as B"
	set_b_button.pressed.connect(_set_selected_arm.bind("B"))
	catalog_actions.add_child(set_b_button)
	var duplicate_button := Button.new()
	duplicate_button.text = "Duplicate / Edit"
	duplicate_button.pressed.connect(_duplicate_selected)
	catalog_actions.add_child(duplicate_button)
	form.add_child(catalog_actions)
	form.add_child(_section_label("A/B COMPARISON"))
	_arm_a_assignment = Label.new()
	_arm_a_assignment.name = "ArmAAssignmentLabel"
	_arm_b_assignment = Label.new()
	_arm_b_assignment.name = "ArmBAssignmentLabel"
	_arm_a_assignment.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_arm_b_assignment.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	form.add_child(_arm_a_assignment)
	form.add_child(_arm_b_assignment)
	_blind_check = CheckBox.new()
	_blind_check.text = "Blind labels"
	_blind_check.button_pressed = false
	_blind_check.toggled.connect(func(enabled: bool) -> void:
		_cancel_capture()
		if _comparison.active():
			_comparison.set_blind(enabled)
			_refresh_arm_labels()
	)
	form.add_child(_blind_check)
	var start_button := Button.new()
	start_button.name = "StartComparisonButton"
	start_button.text = "Start comparison"
	start_button.pressed.connect(_start_comparison)
	form.add_child(start_button)
	var arm_row := HFlowContainer.new()
	_arm_a_button = Button.new()
	_arm_a_button.name = "ShowArmAButton"
	_arm_a_button.text = "Show A"
	_arm_a_button.pressed.connect(func() -> void: show_comparison_arm("A"))
	arm_row.add_child(_arm_a_button)
	_arm_b_button = Button.new()
	_arm_b_button.name = "ShowArmBButton"
	_arm_b_button.text = "Show B"
	_arm_b_button.pressed.connect(func() -> void: show_comparison_arm("B"))
	arm_row.add_child(_arm_b_button)
	_toggle_button = Button.new()
	_toggle_button.name = "ToggleArmButton"
	_toggle_button.text = "Toggle"
	_toggle_button.pressed.connect(_toggle_arm)
	arm_row.add_child(_toggle_button)
	var reset_button := Button.new()
	reset_button.text = "Reset scenario"
	reset_button.pressed.connect(_reset_scenario)
	arm_row.add_child(reset_button)
	form.add_child(arm_row)
	var capture_row := HFlowContainer.new()
	for arm in ["A", "B"]:
		var capture_button := Button.new()
		capture_button.text = "Capture %s" % arm
		capture_button.pressed.connect(_capture_arm.bind(arm))
		capture_row.add_child(capture_button)
		_capture_buttons.append(capture_button)
	var pair_button := Button.new()
	pair_button.text = "Capture pair"
	pair_button.pressed.connect(_capture_pair)
	capture_row.add_child(pair_button)
	_capture_buttons.append(pair_button)
	form.add_child(capture_row)
	form.add_child(_section_label("EVALUATION"))
	_preference_select = OptionButton.new()
	for preference in ["Prefer A", "Prefer B", "No preference"]:
		_preference_select.add_item(preference)
	form.add_child(_labeled_control("Preference", _preference_select))
	for rating_id in DesignEvaluationStoreScript.RATING_IDS:
		var rating := SpinBox.new()
		rating.min_value = 0
		rating.max_value = 5
		rating.step = 1
		rating.value = 0
		rating.allow_greater = false
		rating.tooltip_text = "0 = not rated; 1-5 = ordinal judgment"
		_rating_inputs[rating_id] = rating
		form.add_child(_labeled_control(str(rating_id).replace("_", " ").capitalize(), rating))
	_notes = TextEdit.new()
	_notes.custom_minimum_size = Vector2(0, 84)
	_notes.placeholder_text = "Optional observations and tradeoffs"
	form.add_child(_notes)
	var save_evaluation := Button.new()
	save_evaluation.text = "Save evaluation"
	save_evaluation.pressed.connect(_save_evaluation)
	form.add_child(save_evaluation)
	form.add_child(_section_label("NOMINATION / EXPORT"))
	_nominate_select = OptionButton.new()
	form.add_child(_labeled_control("Candidate", _nominate_select))
	var export_button := Button.new()
	export_button.text = "Nominate and export proposal"
	export_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	export_button.pressed.connect(_export_nomination)
	form.add_child(export_button)
	# Externalising the finished bundle is the only part of nomination that
	# differs by platform, so it is a separate control backed by the platform
	# transport rather than a branch inside bundle generation.
	_share_button = Button.new()
	_share_button.text = "Share exported bundle"
	_share_button.disabled = true
	_share_button.pressed.connect(_share_export)
	form.add_child(_share_button)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.theme_type_variation = "SecondaryLabel"
	root.add_child(_status)
	for select in [_scenario_select, _catalog_select, _preference_select, _nominate_select]:
		select.fit_to_longest_item = false
		select.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ResponsivePanelPolicy.bind_popup(select.get_popup(), self)


func _refresh_catalogs() -> void:
	if _resolver == null:
		return
	_fill_scenarios()
	_fill_presets()
	_update_preset_detail()
	_refresh_arm_labels()


func _fill_scenarios() -> void:
	_scenario_select.clear()
	for record in _scenarios.list_scenarios():
		_scenario_select.add_item(str(record.get("display_name", "Scenario")))
		_scenario_select.set_item_metadata(_scenario_select.item_count - 1, record.duplicate(true))
	if _scenario_select.item_count > 0:
		_scenario_select.select(0)


func _fill_presets() -> void:
	var presets: Array = _resolver.list_presets()
	for select in [_catalog_select, _nominate_select]:
		select.clear()
		for descriptor in presets:
			var prefix := "BUILT-IN" if bool(descriptor.get("read_only", false)) else "USER"
			select.add_item("%s · %s" % [prefix, str(descriptor.get("display_name", "Preset"))])
			select.set_item_metadata(select.item_count - 1, descriptor.duplicate(true))
	if _catalog_select.item_count > 1:
		_catalog_select.select(1)
		_nominate_select.select(1)
	if _pending_arms.is_empty() and presets.size() >= 2:
		_pending_arms = {
			"A": _resolver.resolve(str(presets[0].get("source_kind", "")), str(presets[0].get("preset_id", ""))),
			"B": _resolver.resolve(str(presets[1].get("source_kind", "")), str(presets[1].get("preset_id", ""))),
		}


func _selected_descriptor(select: OptionButton) -> Dictionary:
	if select == null or select.selected < 0:
		return {}
	var metadata = select.get_item_metadata(select.selected)
	return metadata.duplicate(true) if metadata is Dictionary else {}


func _resolve_selected(select: OptionButton) -> Dictionary:
	var descriptor := _selected_descriptor(select)
	return _resolver.resolve(str(descriptor.get("source_kind", "")), str(descriptor.get("preset_id", "")))


func _start_comparison() -> void:
	_cancel_capture()
	if _ensure_current.is_valid():
		_ensure_current.call()
	var scenario := _selected_scenario()
	var loaded: Dictionary = _load_scenario.call(scenario)
	if not bool(loaded.get("ok", false)):
		_set_status(str(loaded.get("error", "Scenario could not be loaded.")), true)
		return
	var started := _comparison.start(scenario, _pending_arms.get("A", {}), _pending_arms.get("B", {}), loaded.get("fingerprint", {}), _blind_check.button_pressed)
	if not bool(started.get("ok", false)):
		_set_status(str(started.get("error", "Comparison could not start.")), true)
		return
	_apply_snapshot(started.get("profile", {}))
	_refresh_arm_labels()
	_set_status("Comparison %s started on %s." % [_comparison.session_id(), scenario.get("display_name", "scenario")])


func _activate_arm(arm: String) -> bool:
	if not _comparison.active():
		_set_status("Start a comparison first.", true)
		return false
	var result := _comparison.activate(arm, _current_fingerprint.call())
	if not bool(result.get("ok", false)):
		_set_status(str(result.get("error", "Arm switch failed.")), true)
		return false
	if not _apply_snapshot(result.get("profile", {})):
		_set_status("Comparison arm could not be applied.", true)
		return false
	if not bool(_comparison.verify_non_style_fingerprint(_current_fingerprint.call()).get("ok", false)):
		_set_status("Comparison state changed while applying the arm.", true)
		return false
	_refresh_arm_labels()
	return true


func _toggle_arm() -> void:
	if not _comparison.active():
		_set_status("Start a comparison first.", true)
		return
	show_comparison_arm("B" if _comparison.shown_arm() == "A" else "A")


func _reset_scenario() -> void:
	_cancel_capture()
	if not _comparison.active():
		_set_status("Start a comparison first.", true)
		return
	var session := _comparison.snapshot()
	var loaded: Dictionary = _load_scenario.call(session.get("scenario", {}))
	if not bool(loaded.get("ok", false)) or str(loaded.get("fingerprint_hash", "")) != str(session.get("non_style_hash", "")):
		_set_status("Scenario reset did not reproduce the frozen deterministic identity.", true)
		return
	_comparison.activate("A", loaded.get("fingerprint", {}))
	_apply_snapshot(_comparison.arm_profile_snapshot("A"))
	_refresh_arm_labels()
	_set_status("Scenario reset to canonical state and arm A.")


func _apply_selected() -> void:
	_cancel_capture()
	var resolved := _resolve_selected(_catalog_select)
	var applied := false
	if bool(resolved.get("ok", false)):
		var profile = PresentationProfileScript.from_snapshot(_registry, resolved.get("snapshot", {}))
		if _apply_selection.is_valid():
			applied = bool(_apply_selection.call(resolved))
		else:
			applied = bool(_apply_style.call(profile)) if resolved.get("descriptor", {}).get("source_kind") == "built_in" else _apply_snapshot(resolved.get("snapshot", {}))
	if not applied:
		_set_status(str(resolved.get("error", "Preset could not be applied.")), true)
		return
	_set_status("Applied %s without changing gameplay state." % resolved.get("descriptor", {}).get("display_name", "preset"))


func _set_selected_arm(arm: String) -> void:
	_cancel_capture()
	var resolved := _resolve_selected(_catalog_select)
	if not bool(resolved.get("ok", false)):
		_set_status(str(resolved.get("error", "Preset could not be assigned.")), true)
		return
	if not _comparison.active():
		_pending_arms[arm] = resolved
		_refresh_arm_labels()
		_set_status("Prepared %s as comparison arm %s." % [resolved.get("descriptor", {}).get("display_name", "preset"), arm])
		return
	var assigned := _comparison.assign(arm, resolved, _current_fingerprint.call())
	if not bool(assigned.get("ok", false)):
		_set_status(str(assigned.get("error", "Preset could not be assigned.")), true)
		return
	_pending_arms[arm] = resolved
	if bool(assigned.get("refresh_shown", false)) and not _apply_snapshot(assigned.get("profile", {})):
		_set_status("The arm was assigned, but its shown profile could not be applied.", true)
		return
	_refresh_arm_labels()
	_set_status("Set %s as %s without changing the shown arm." % [resolved.get("descriptor", {}).get("display_name", "preset"), arm])


func _duplicate_selected() -> void:
	_cancel_capture()
	var descriptor := _selected_descriptor(_catalog_select)
	var result: Dictionary = _resolver.duplicate_as_candidate(str(descriptor.get("source_kind", "")), str(descriptor.get("preset_id", "")))
	if not bool(result.get("ok", false)):
		_set_status(str(result.get("error", "Candidate could not be duplicated.")), true)
		return
	var profile_id := str(result.get("record", {}).get("profile_id", ""))
	var resolved: Dictionary = _resolver.resolve(DesignPresetResolverScript.SOURCE_USER, profile_id)
	if not bool(resolved.get("ok", false)) or not _apply_snapshot(resolved.get("snapshot", {})):
		_set_status(str(resolved.get("error", "Candidate could not be opened for editing.")), true)
		return
	_refresh_catalogs()
	_edit_candidate.call(profile_id)
	_set_status("Created mutable user candidate %s and opened it in the live Designer." % result.get("record", {}).get("display_name", "candidate"))


func _save_evaluation() -> void:
	if not _comparison.active():
		_set_status("Start a comparison before saving an evaluation.", true)
		return
	var ratings: Dictionary = {}
	for rating_id in _rating_inputs.keys():
		var value := int((_rating_inputs.get(rating_id) as SpinBox).value)
		if value > 0:
			ratings[rating_id] = value
	var preference: String = ["prefer_a", "prefer_b", "no_preference"][_preference_select.selected]
	var created := _evaluations.create_record(_comparison.snapshot(), preference, ratings, _notes.text, _build_identity.call(), BuiltInStyleCatalogScript.CATALOG_SCHEMA_VERSION)
	var saved := _evaluations.save_record(created.get("record", {})) if bool(created.get("ok", false)) else created
	if not bool(saved.get("ok", false)):
		_set_status(str(saved.get("error", "Evaluation could not be saved.")), true)
		return
	_set_status("Evaluation saved with immutable preset provenance.")


func _capture_arm(arm: String) -> void:
	await _run_capture([arm], false)


func _capture_pair() -> void:
	await _run_capture(["A", "B"], true)


func _run_capture(arms: Array, restore: bool) -> void:
	if _capture_operation.busy():
		_set_status("A capture is already in progress.", true)
		return
	_capture_ui_revision += 1
	var revision := _capture_ui_revision
	_set_capture_busy(true)
	var build: Dictionary = _build_identity.call().duplicate(true)
	var result: Dictionary = await _capture_operation.run(get_tree(), {
		"snapshot": Callable(_comparison, "snapshot"),
		"fingerprint": _current_fingerprint,
		"activate": Callable(self, "_activate_arm"),
		"readiness": _capture_readiness,
		"image": _capture_image,
		"store": func(image, session: Dictionary, arm: String) -> Dictionary:
			return _captures.capture_arm(image, session, arm, build, BuiltInStyleCatalogScript.CATALOG_SCHEMA_VERSION),
	}, arms, restore, int(ProjectSettings.get_setting("design_lab/capture/max_settle_frames", 0)))
	# A cancelled operation may have been replaced while it was awaiting.
	if revision != _capture_ui_revision or _capture_operation.busy() or not is_inside_tree() or not visible:
		return
	_set_capture_busy(false)
	if bool(result.get("ok", false)):
		_set_status("Captured %s with settled provenance." % "/".join(arms))
	else:
		_set_status("Captured %s. %s %s" % [str(result.get("captured_arms", [])), str(result.get("error", "")), str(result.get("restoration_error", ""))], true)


func _cancel_capture() -> void:
	_capture_ui_revision += 1
	_capture_operation.cancel()
	_set_capture_busy(false)


func _set_capture_busy(value: bool) -> void:
	for button in _capture_buttons:
		button.disabled = value


func _export_nomination() -> void:
	var candidate := _resolve_selected(_nominate_select)
	var reference: Dictionary = _pending_arms.get("A", {})
	var evaluations := _evaluations.records_for_preset(str(candidate.get("descriptor", {}).get("source_kind", "")), str(candidate.get("descriptor", {}).get("preset_id", ""))) if bool(candidate.get("ok", false)) else []
	var result: Dictionary = _exporter.export_candidate(candidate, reference, evaluations, DEFAULT_EXPORT_DIRECTORY, _build_identity.call(), BuiltInStyleCatalogScript.CATALOG_SCHEMA_VERSION)
	if not bool(result.get("ok", false)):
		_set_status(str(result.get("error", "Nomination export failed.")), true)
		return
	var directory := str(result.get("directory", ""))
	var published: Dictionary = _transport.publish(directory)
	if not bool(published.get("ok", false)):
		# The canonical bundle is already written; only externalisation failed.
		_last_export = {"directory": directory, "archive_path": ""}
		_share_button.disabled = false
		_set_status("Exported to %s, but the portable archive failed: %s" % [
			ProjectSettings.globalize_path(directory),
			str(published.get("error", "unknown transport error")),
		], true)
		return
	_last_export = {
		"directory": directory,
		"archive_path": str(published.get("archive_path", "")),
	}
	_share_button.disabled = false
	var plan: Dictionary = published.get("plan", {})
	_set_status("Nominated proposal exported to %s · %s" % [
		ProjectSettings.globalize_path(directory),
		str(plan.get("hint", "")),
	])


func _share_export() -> void:
	if _last_export.is_empty():
		_set_status("Export a nominated proposal before sharing it.", true)
		return
	var shared: Dictionary = _transport.execute_share(
		str(_last_export.get("archive_path", "")),
		str(_last_export.get("directory", "")),
		_on_share_saved
	)
	if not bool(shared.get("ok", false)):
		_set_status(str(shared.get("error", "Sharing is unavailable on this device.")), true)
		return
	if bool(shared.get("pending", false)):
		_set_status("Choose where to save the nominated bundle.")
		return
	_set_status("Handed the nominated bundle to the %s transport." % str(shared.get("mechanism", "")))


func _on_share_saved(saved: Dictionary) -> void:
	if bool(saved.get("ok", false)):
		_set_status("Saved the nominated bundle to the chosen file.")
	else:
		_set_status(str(saved.get("error", "The nominated bundle could not be saved.")), true)


func _apply_snapshot(snapshot: Dictionary) -> bool:
	var profile = PresentationProfileScript.from_snapshot(_registry, snapshot)
	return profile != null and profile.contract_conforms() and bool(_apply_profile.call(profile.detached_copy()))


func _selected_scenario() -> Dictionary:
	if _scenario_select == null or _scenario_select.selected < 0:
		return {}
	var metadata = _scenario_select.get_item_metadata(_scenario_select.selected)
	return metadata.duplicate(true) if metadata is Dictionary else {}


func _refresh_arm_labels() -> void:
	if _arm_a_assignment == null or _arm_b_assignment == null:
		return
	_arm_a_button.text = "Show A"
	_arm_b_button.text = "Show B"
	if _comparison.active():
		_arm_a_assignment.text = "A: %s" % _comparison.arm_label("A")
		_arm_b_assignment.text = "B: %s" % _comparison.arm_label("B")
	else:
		_arm_a_assignment.text = "A: %s" % _pending_arm_name("A")
		_arm_b_assignment.text = "B: %s" % _pending_arm_name("B")
	_arm_a_button.disabled = not _comparison.active()
	_arm_b_button.disabled = not _comparison.active()
	_toggle_button.disabled = not _comparison.active()


func _update_preset_detail() -> void:
	if _preset_detail == null:
		return
	var descriptor := _selected_descriptor(_catalog_select)
	_preset_detail.text = "%s · %s · %s\n%s" % [
		str(descriptor.get("preset_id", "")),
		str(descriptor.get("status", "candidate")),
		str(descriptor.get("provenance", "")),
		str(descriptor.get("description", "")),
	]


func _pending_arm_name(arm: String) -> String:
	return str(_pending_arms.get(arm, {}).get("descriptor", {}).get("display_name", "Not assigned"))


func _set_status(text: String, error: bool = false) -> void:
	if _status != null:
		_status.text = ("ERROR · " if error else "OK · ") + text


static func _section_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.theme_type_variation = "AccentLabel"
	return label


static func _labeled_control(text: String, control: Control) -> HBoxContainer:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(138, 0)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(control)
	return row
