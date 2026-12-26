extends SceneTree

const TEST_SCRIPTS := [
	"res://tests/test_endgame_batch_conformance.gd",
	"res://tests/test_endgame_release.gd",
	"res://tests/test_endgame_boundary_lifecycle.gd",
	"res://tests/test_slice_transition.gd",
	"res://tests/test_board_geometry_reuse.gd",
	"res://tests/test_hud_refresh_reuse.gd",
	"res://tests/test_survivor_falling_cleanup.gd",
	"res://tests/test_completion_popping.gd",
	"res://tests/test_live_completion_geometry.gd",
	"res://tests/test_live_feedback_audio.gd",
	"res://tests/test_live_feedback_integration.gd",
	"res://tests/test_live_feedback_router.gd",
	"res://tests/test_bundle_loader.gd",
	"res://tests/test_trace_snapshot_extractor.gd",
	"res://tests/test_replay_visuals.gd",
	"res://tests/test_graphical_language_config.gd",
	"res://tests/test_camera_tuning.gd",
	"res://tests/test_flat_board_camera.gd",
	"res://tests/test_explore_pitch.gd",
	"res://tests/test_play_free_tilt.gd",
	"res://tests/test_tilt_direction.gd",
	"res://tests/test_live_lock_delay.gd",
	"res://tests/test_live_timing.gd",
	"res://tests/test_play_dimension_switch.gd",
	"res://tests/test_explore_frame.gd",
	"res://tests/test_shell_theme_palettes.gd",
	"res://tests/test_shell_style_manager.gd",
	"res://tests/test_shell_settings_registry.gd",
	"res://tests/test_presentation_parameter_contract.gd",
	"res://tests/test_presentation_designer.gd",
	"res://tests/test_current_design_state.gd",
	"res://tests/test_persistent_file_replacement.gd",
	"res://tests/test_player_store.gd",
	"res://tests/test_school_landing.gd",
	"res://tests/test_activity_recorder.gd",
	"res://tests/test_history_sync.gd",
	"res://tests/test_account_session.gd",
	"res://tests/test_account_entry.gd",
	"res://tests/test_history_game.gd",
	"res://tests/test_history_explore.gd",
	"res://tests/test_presentation_profile_library.gd",
	"res://tests/test_built_in_style_catalog.gd",
	"res://tests/test_design_evaluation_laboratory.gd",
	"res://tests/test_design_laboratory_runtime.gd",
	"res://tests/test_design_capture_operation.gd",
	"res://tests/test_product_bootstraps.gd",
	"res://tests/test_cross_platform_design_boundary.gd",
	"res://tests/test_shell_settings_store.gd",
	"res://tests/test_shell_settings_persistence.gd",
	"res://tests/test_shell_display_settings.gd",
	"res://tests/test_display_presentation_runtime.gd",
	"res://tests/test_menu_responsive_layout.gd",
	"res://tests/test_panel_responsiveness.gd",
	"res://tests/test_locked_shell_layouts.gd",
	"res://tests/test_cockpit_layout_stability.gd",
	"res://tests/test_typography_lock.gd",
	"res://tests/test_settings_setup_responsiveness.gd",
	"res://tests/test_designer_responsiveness.gd",
	"res://tests/test_accessibility_runtime.gd",
	"res://tests/test_game_setup_model.gd",
	"res://tests/test_board_extent_contract.gd",
	"res://tests/test_plain_setup_navigation.gd",
	"res://tests/test_setup_field_taxonomy.gd",
	"res://tests/test_setup_progressive_disclosure.gd",
	"res://tests/test_adaptive_4d_layer_layout.gd",
	"res://tests/test_stage_58b_readability.gd",
	"res://tests/test_stage_58c_spatial_readability.gd",
	"res://tests/test_live_presentation_regressions.gd",
	"res://tests/test_live_relative_translation.gd",
	"res://tests/test_practice_explorer.gd",
	"res://tests/test_explorer_input_dispatch.gd",
	"res://tests/test_explorer_surfaces.gd",
	"res://tests/test_explorer_cockpit_lock.gd",
	"res://tests/test_explorer_page_height.gd",
	"res://tests/test_slice_basis_4d.gd",
	"res://tests/test_slice_local_orientation.gd",
	"res://tests/test_control_frame_mapping.gd",
	"res://tests/test_next_piece_preview.gd",
	"res://tests/test_ghost_piece.gd",
	"res://tests/test_configurable_live_sessions.gd",
	"res://tests/test_local_board_presentation_geometry.gd",
	"res://tests/test_board_lattice_geometry.gd",
	"res://tests/test_spatial_scaffold.gd",
	"res://tests/test_coordinate_mapper.gd",
	"res://tests/test_board_presentation_model.gd",
	"res://tests/test_camera_rig.gd",
	"res://tests/test_shell_viewport_layout.gd",
	"res://tests/test_live_4d_orientation_rosette.gd",
	"res://tests/test_live_4d_slice_tiling.gd",
	"res://tests/test_live_4d_view_fit.gd",
	"res://tests/test_live_board_visual_grammar.gd",
	"res://tests/test_live_input_contract.gd",
	"res://tests/test_board_binding_contract.gd",
	"res://tests/test_keyboard_routing.gd",
	"res://tests/test_view_action_agreement.gd",
	"res://tests/test_semantic_control_helpers.gd",
	"res://tests/test_live_cockpit.gd",
	"res://tests/test_p4_slice_inspection.gd",
	"res://tests/test_helper_fit_state.gd",
	"res://tests/test_cockpit_layout_coordinator.gd",
	"res://tests/test_fit_scale_container.gd",
	"res://tests/test_designer_panel_session.gd",
	"res://tests/test_live_3d_shared_cockpit.gd",
	"res://tests/test_live_4d_spatial_legend.gd",
	"res://tests/test_live_2d_shared_cockpit.gd",
	"res://tests/test_hints_toggle_cockpit.gd",
	"res://tests/test_stage_56g_responsive_cockpit.gd",
	"res://tests/test_cockpit_density_control_hierarchy.gd",
	"res://tests/test_trace_scene_renderer.gd",
	"res://tests/test_tet4d_core_extension.gd",
	"res://tests/test_topology_contract_document.gd",
	"res://tests/test_topology_transport_boundary.gd",
	"res://tests/test_live_loop_parity_acceptance.gd",
	"res://tests/test_demo_entry_flow.gd",
	"res://tests/test_guided_onboarding.gd",
	"res://tests/test_navigation_contract.gd",
	"res://tests/test_player_facing_copy.gd",
	"res://tests/test_stage_47b_acceptance_contract.gd",
	"res://tests/test_stage_48_acceptance_regressions.gd",
	"res://tests/test_live_menu_input_routing.gd",
	"res://tests/test_live_pause_status.gd",
	"res://tests/test_live_focus_loss_pause.gd",
	"res://tests/test_live_onboarding_suspension.gd",
	"res://tests/test_live_soft_drop_binding.gd",
	"res://tests/test_ordinary_live_entry.gd",
	"res://tests/test_fast_session_flow.gd",
	"res://tests/test_consistent_keys.gd",
	"res://tests/test_help_per_dimension.gd",
	"res://tests/test_game_replay_demos_retired.gd",
	"res://tests/test_gameplay_ergonomics.gd",
	"res://tests/test_render_region_fit_lifecycle.gd",
	"res://tests/test_designer_panel_geometry.gd",
	"res://tests/test_style_grid_mode_composition.gd",
	"res://tests/test_in_game_locked_opacity.gd",
	"res://tests/test_settings_slider_restyle.gd",
	"res://tests/test_blocked_soft_drop_locking.gd",
	"res://tests/test_live_viewer_restoration.gd",
	"res://tests/test_live_2d_shell.gd",
	"res://tests/test_scene_integrity.gd",
	"res://tests/test_replay_viewer_layout.gd",
	"res://tests/test_settings_panel_generation.gd",
	"res://tests/test_settings_screen_navigation.gd",
	"res://tests/test_shell_style_application.gd",
	"res://tests/test_particle_renderer.gd",
]

const EXPECTED_NEGATIVE_PATH_TESTS := {
	"res://tests/test_shell_settings_store.gd": "settings write, backup, install, and restoration failures",
	"res://tests/test_slice_basis_4d.gd": "unsupported basis input",
	"res://tests/test_configurable_live_sessions.gd": "invalid fixed-seed setup inputs",
}


func _initialize() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	# Every registered script must load, run, and return its failures array; an
	# unread result is never treated as success.  A test that aborts mid-run
	# still returns [] because run() is typed, so that case is caught by the
	# SCRIPT ERROR check in scripts/verify_godot.sh, not here.
	var failures: Array = _unregistered_scripts()
	var shard_text := OS.get_environment("TET4D_GODOT_SHARD")
	var count_text := OS.get_environment("TET4D_GODOT_SHARD_COUNT")
	var shard := int(shard_text) if not shard_text.is_empty() else 0
	var count := int(count_text) if not count_text.is_empty() else 1
	var group := OS.get_environment("TET4D_GODOT_TEST_GROUP")
	if (not shard_text.is_empty() and not shard_text.is_valid_int()) or (not count_text.is_empty() and not count_text.is_valid_int()) or count < 1 or count > TEST_SCRIPTS.size() or shard < 0 or shard >= count or group not in ["", "explorer"]:
		push_error("Invalid Godot test selection")
		quit(1)
		return
	var selected: Array = []
	for index in TEST_SCRIPTS.size():
		var path: String = TEST_SCRIPTS[index]
		if group == "explorer":
			if "explorer" in path or "typography_lock" in path:
				selected.append(path)
		elif index % count == shard:
			selected.append(path)
	if selected.is_empty():
		push_error("Godot test selection is empty")
		quit(1)
		return
	print("Godot selection: group=%s shard=%d/%d scripts=%d" % [group, shard, count, selected.size()])
	var executed := 0
	for index in selected.size():
		var script_path: String = selected[index]
		print("Godot replay test %d/%d: %s" % [index + 1, selected.size(), script_path])
		if EXPECTED_NEGATIVE_PATH_TESTS.has(script_path):
			print("EXPECTED_NEGATIVE_PATH: %s" % EXPECTED_NEGATIVE_PATH_TESTS[script_path])
		var script: Resource = load(script_path)
		if script == null or not script.can_instantiate():
			failures.append("%s failed to load; parse error?" % script_path)
			continue
		var test_case = script.new()
		if not test_case.has_method("run"):
			failures.append("%s has no run() method" % script_path)
			continue
		# Awaited unconditionally: a coroutine called without await raises a
		# script error and hangs the run, and awaiting a plain Array returns it.
		var outcome: Variant = await test_case.run()
		if typeof(outcome) != TYPE_ARRAY:
			failures.append(
				"%s returned %s instead of a failures array"
				% [script_path, type_string(typeof(outcome))]
			)
			continue
		executed += 1
		failures.append_array(outcome)
	if executed != selected.size():
		failures.append(
			"executed %d of %d registered test scripts" % [executed, selected.size()]
		)
	if failures.is_empty():
		print("Godot replay tests passed: %d scripts executed." % executed)
		quit(0)
		return
	for failure in failures:
		push_error(str(failure))
		print(str(failure))
	quit(1)


func _unregistered_scripts() -> Array:
	# A test file that nobody registered would otherwise never run at all.
	var directory := DirAccess.open("res://tests")
	if directory == null:
		return ["could not open res://tests to check test registration"]
	var missing: Array = []
	for file_name in directory.get_files():
		if not file_name.begins_with("test_") or not file_name.ends_with(".gd"):
			continue
		var script_path := "res://tests/%s" % file_name
		if not TEST_SCRIPTS.has(script_path):
			missing.append("%s is not registered in run_tests.gd" % script_path)
	return missing
