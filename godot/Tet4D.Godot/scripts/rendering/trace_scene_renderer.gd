extends Node3D

class_name TraceSceneRenderer

const GridDisplayMode = preload("res://scripts/presentation/grid_display_mode.gd")
const ReplayVisuals = preload("res://scripts/ui/replay_visuals.gd")
const GridRendererScript = preload("res://scripts/rendering/grid_renderer.gd")
const CellRendererScript = preload("res://scripts/rendering/cell_renderer.gd")
const ParticleRendererScript = preload("res://scripts/rendering/particle_renderer.gd")
const EventMarkerRendererScript = preload("res://scripts/rendering/event_marker_renderer.gd")
const BoardPresentationModelScript = preload("res://scripts/presentation/board_presentation_model.gd")
const SliceBasis4DScript = preload("res://scripts/presentation/slice_basis_4d.gd")
const SliceLocalOrientationScript = preload("res://scripts/presentation/slice_local_orientation.gd")
const PresentationProfileScript = preload("res://scripts/presentation/presentation_profile.gd")
const SpatialReadability = preload("res://scripts/presentation/spatial_readability.gd")

signal completion_wave(identity: Array, wave: int, phase: float)
signal completion_finished(identity: Array)
const CompletionTimeline = preload("res://scripts/presentation/feedback/completion_pop_timeline.gd")
var _completion_timeline = CompletionTimeline.new()
var _completion_root: Node3D
var _completion_nodes: Array = []
var _completion_hold_nodes: Array = []
var _completion_destinations: Dictionary = {}
var _completion_batches: Dictionary = {}
var _completion_templates: Dictionary = {}

var current_slice_stride := 6.0
var _presentation_profile = PresentationProfileScript.canonical_defaults()
var _projection_strength := float(_presentation_profile.value("display.projection_strength"))
var _cell_scale := ReplayVisuals.CELL_SCALE * _projection_strength
var _particle_scale := ReplayVisuals.PARTICLE_SCALE * _projection_strength
var _event_scale := ReplayVisuals.EVENT_SCALE * _projection_strength
var _display_mode := str(_presentation_profile.value("theme.name"))
var _show_w_labels = _presentation_profile.value("display.show_w_labels")
var _board_detail := str(_presentation_profile.value("display.board_detail"))
var _slice_transition := str(_presentation_profile.value("slice_set.transition"))
# Slice transition of the live piece: a pure slice move (Q/E) briefly draws each
# cell in both the slice it left and the one it entered. Display only; the
# piece's real position changes at once, and any later move cuts it short.
var _slice_transition_seconds := 0.0
var _slice_move: Dictionary = {}
var _last_active_slices: Array = []
var _grid_mode := GridDisplayMode.from_value(_presentation_profile.value("display.grid_mode"))
var _locked_cell_opacity := float(_presentation_profile.value("settled_cells.opacity"))
var _high_contrast = _presentation_profile.value("accessibility.high_contrast")
var _reduced_motion = _presentation_profile.value("accessibility.reduced_motion")
var _grid_opacity := float(_presentation_profile.value("board.grid_opacity"))
var _boundary_opacity := float(_presentation_profile.value("board.boundary_opacity"))
var _active_cell_opacity := float(_presentation_profile.value("active_cells.opacity"))
var _ghost_opacity_multiplier := float(_presentation_profile.value("ghost.opacity"))
var _last_case_id := ""
var _last_frame_index := -1
var _particle_trails: Dictionary = {}
var _presentation := BoardPresentationModelScript.new()
var _slice_gutter_scale := 1.0
var _slice_label_side_pad := ReplayVisuals.W_SLICE_LABEL_BOUNDS_PAD
var _last_bounds: Dictionary = {"ok": false}
var _live_4d_basis = SliceBasis4DScript.identity()
var _live_4d_local_orientation = SliceLocalOrientationScript.new()
var _layout_viewport_size := Vector2(1600.0, 960.0)
var _basis_transition_progress := 1.0
var _basis_transition_duration := 0.16
var _live_4d_fit_reference: Dictionary = {}
var _live_4d_fit_reference_layer_count := 1
var _live_4d_fit_frame: Dictionary = {}
var _basis_fit_scale := 1.0
var _basis_fit_position := Vector3.ZERO
var _settled_weight_view := Vector3.ZERO
var experimental_4d_view: int = TraceCoordinateMapper.View4D.W_SLICES
var inspection_cells: Array[Dictionary] = []
var isolated_slice := -1


func inspection_slice_labels() -> PackedStringArray:
	var labels := PackedStringArray()
	var mapper = _presentation.projection.mapper
	var axis: String = mapper.slice_axis_label()
	for layer in range(mapper.current_layer_count()):
		labels.append("%s slice %d" % ["W" if axis == "+W" else axis, mapper.semantic_slice_coordinate(layer) + 1])
	return labels


func set_isolated_slice(layer: int) -> void:
	isolated_slice = layer
	var drawn := {}
	# In a collapsed volume draw one cell at a position, giving active and
	# ghost cells priority. Inspection retains the hidden contributions.
	for index in range(inspection_cells.size() - 1, -1, -1):
		var entry := inspection_cells[index]
		var node: Node3D = entry.node
		var selected: bool = layer < 0 or int(entry.layer) == layer
		var key: Vector3 = node.position
		node.visible = selected and (experimental_4d_view != TraceCoordinateMapper.View4D.PROJECTION or not drawn.has(key))
		if node.visible:
			drawn[key] = true
	_sync_board_batches()


func _add_inspection_cell(node: Node3D, cell: Dictionary, role: String, edge: float) -> void:
	var mapper = _presentation.projection.mapper
	if mapper.experimental_4d_view == TraceCoordinateMapper.View4D.W_SLICES:
		return
	var coordinate: Array = cell.get("position", [])
	var mapped: Dictionary = mapper.presentation_coordinate(coordinate, role == "active")
	if not mapped.get("ok", false):
		return
	inspection_cells.append({
		"node": node, "coordinate": coordinate.duplicate(), "role": role,
		"layer": int(mapped.layer_index), "local_cell": mapped.visible_cell_3d, "edge": edge,
	})

var _annotation_root: Node3D
var _seam_annotations: Node3D
var _surface_charts: Node3D
var _grid: GridRenderer
var _grid_root: Node3D
var _release_api
var _release_profile_enabled := false
var _release_profile: Dictionary = {}
var _release_policy: Dictionary = {}
var _release_state_cache: Dictionary = {}
var _release_state_dirty := false
var _release_state: Dictionary:
	get:
		if _release_state_dirty and _release_api != null:
			_release_state_cache = _release_api.endgame_snapshot()
			_release_state_dirty = false
		return _release_state_cache
	set(value):
		_release_state_cache = value
		_release_state_dirty = false

func endgame_active() -> bool:
	return _release_api != null and _release_api.endgame_active()

var _release_root: Node3D
var _release_batches: Dictionary = {}
var _release_parts: Dictionary = {}
var _release_sources: Dictionary = {}
var _release_shape: Array = []
var _release_suspended := false
var _release_modes: Dictionary = {}
var _release_mode := str(_presentation_profile.value("endgame.boundary_mode"))

func begin_endgame(snapshot: Dictionary) -> bool:
	cancel_endgame()
	if _reduced_motion or _release_policy.is_empty() or not snapshot.get("game_over", false): return false
	if not ClassDB.class_exists("Tet4DCoreApi"): return false
	var policy: Dictionary = preload("res://scripts/presentation/endgame_release_policy.gd").select(_release_policy, _release_modes, _release_mode)
	if policy.is_empty(): return false
	_release_api = ClassDB.instantiate("Tet4DCoreApi")
	_release_state = _release_api.endgame_begin(snapshot.get("board_shape", []), snapshot.get("locked_cells", []), policy)
	if not _release_state.get("ok", false):
		cancel_endgame()
		return false
	_release_shape = snapshot.board_shape.duplicate()
	for cell in snapshot.locked_cells:
		_release_sources[int(cell.color_id)] = cell
	for color_id in _release_sources:
		_release_sources[color_id] = _release_sources[color_id].duplicate(true)
	_release_root = _ensure_child("EndgameRelease")
	_release_suspended = false
	_draw_endgame()
	return endgame_active()

func cancel_endgame(_generation: int = 0, reason: String = "") -> void:
	if reason == "suspended":
		_release_suspended = true
		return
	if _release_api != null: _release_api.endgame_cancel()
	_release_api = null
	_release_state = {}
	_release_parts.clear()
	_release_batches.clear()
	_release_sources.clear()
	_release_shape.clear()
	if _cell_root != null: _cell_root.visible = true
	if _board_batch_root != null: _board_batch_root.visible = true
	if _release_root != null: _clear_root(_release_root)
	for pool in _board_pool.values():
		for node in pool:
			if node.get_parent() == _cell_root: node.visible = true
	set_isolated_slice(isolated_slice)

func advance_endgame(delta: float) -> void:
	if not endgame_active() or _release_suspended: return
	var started := Time.get_ticks_usec() if _release_profile_enabled else 0
	var advanced: bool = _release_api.endgame_advance_in_place(delta)
	_release_state_dirty = true
	if _release_profile_enabled: _release_profile.native_us = Time.get_ticks_usec() - started
	if not advanced:
		cancel_endgame()
		return
	_draw_endgame()

func _draw_endgame() -> void:
	var started := Time.get_ticks_usec() if _release_profile_enabled else 0
	if not endgame_active(): return
	var step: Array = _release_policy.get("single_slice_anchor_step", [])
	if step.size() != 3:
		cancel_endgame()
		return
	var singleton := Vector3(float(step[0]), float(step[1]), float(step[2]))
	var groups: Dictionary = {}
	# Escaping cells leave the board; once outside the view (plus the configured margin)
	# they are retired natively so they are neither simulated nor drawn again.
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var view_rect := get_viewport().get_visible_rect() if camera != null else Rect2()
	var margin := float(_release_policy.escape_screen_margin_fraction)
	view_rect = view_rect.grow_individual(view_rect.size.x * margin, view_rect.size.y * margin, view_rect.size.x * margin, view_rect.size.y * margin)
	var context: Dictionary = _presentation.continuous_projection_context(singleton, _slice_transition == "simple")
	var projected: Dictionary = _release_api.endgame_render_groups(context, camera, view_rect, global_transform if camera != null else Transform3D.IDENTITY)
	if not projected.get("ok", false):
		cancel_endgame()
		return
	groups = projected.groups
	if _release_profile_enabled: _release_profile.mapping_us = Time.get_ticks_usec() - started
	if not projected.gone.is_empty():
		_release_api.endgame_retire_in_place(projected.gone)
		if not endgame_active():
			cancel_endgame()
			return
		_release_state_dirty = true
	var packed := Time.get_ticks_usec() if _release_profile_enabled else 0
	for key in _release_batches:
		_release_batches[key].multimesh.visible_instance_count = 0
	for color_id in groups:
		if not _release_parts.has(color_id):
			var template := _make_locked_cell(_release_sources[color_id], _release_root)
			var parts: Array = []
			for child in template.get_children():
				if child is MeshInstance3D:
					# Release batches fade per instance, so they draw with their own copy of
					# the production material instead of changing the shared one.
					var material: Material = child.material_override
					if material is StandardMaterial3D:
						material = material.duplicate()
						material.vertex_color_use_as_albedo = true
						if material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED: material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
					parts.append({"mesh": child.mesh, "material": material, "transform": child.transform})
			_release_root.remove_child(template)
			template.free()
			_release_parts[color_id] = parts
		var parts: Array = _release_parts[color_id]
		var transforms: Array = []
		var capacities: Array = []
		for part_index in parts.size():
			var part: Dictionary = parts[part_index]
			var key := str(color_id) + "/" + str(part_index)
			if not _release_batches.has(key):
				var batch := MultiMeshInstance3D.new()
				var instances := MultiMesh.new()
				instances.transform_format = MultiMesh.TRANSFORM_3D
				instances.use_colors = true
				instances.mesh = part.mesh
				batch.multimesh = instances
				batch.material_override = part.material
				_release_root.add_child(batch)
				_release_batches[key] = batch
			var batch: MultiMeshInstance3D = _release_batches[key]
			var count: int = groups[color_id].positions.size()
			if batch.multimesh.instance_count < count: batch.multimesh.instance_count = count
			batch.multimesh.visible_instance_count = count
			transforms.append(part.transform)
			capacities.append(batch.multimesh.instance_count)
		var buffers: Array = _release_api.endgame_instance_buffers(groups[color_id].positions, groups[color_id].weights, _presentation.local_render_basis(), transforms, capacities, _slice_transition == "resize")
		if buffers.size() != parts.size():
			cancel_endgame()
			return
		for part_index in parts.size():
			_release_batches[str(color_id) + "/" + str(part_index)].multimesh.buffer = buffers[part_index]
	if _release_profile_enabled: _release_profile.buffers_us = Time.get_ticks_usec() - packed
	_cell_root.visible = false
	if _board_batch_root != null: _board_batch_root.visible = false

var _board_pool: Dictionary = {}
var _board_used: Dictionary = {}
var _board_batches: Dictionary = {}
var _board_batch_root: Node3D
var _board_context := ""

func _exit_tree() -> void:
	# Unused pooled cells are detached; the scene tree cannot free them for us.
	for pool in _board_pool.values():
		for node in pool:
			if is_instance_valid(node) and node.get_parent() == null: node.free()
	_board_pool.clear()
	_board_batches.clear()

func _reset_board_pool() -> void:
	for pool in _board_pool.values():
		for node in pool:
			if is_instance_valid(node): node.free()
	_board_pool.clear()
	_board_used.clear()
	_board_batches.clear()
	if _board_batch_root != null: _clear_root(_board_batch_root)
	_slice_move.clear()
	_last_active_slices.clear()
	if _cell_root != null: _clear_root(_cell_root)

func _acquire_board_cell(key: String) -> Dictionary:
	var index: int = _board_used.get(key, 0)
	_board_used[key] = index + 1
	if not _board_pool.has(key): _board_pool[key] = []
	var pool: Array = _board_pool[key]
	if index < pool.size():
		var existing: Node3D = pool[index]
		if existing.get_parent() == null: _cell_root.add_child(existing)
		existing.visible = true
		existing.set_meta("completion_hidden", false)
		existing.set_meta("slice_transition_weight", 1.0)
		return {"node": existing, "fresh": false}
	var node := CellRendererScript.new()
	_cell_root.add_child(node)
	node.set_meta("board_batch_key", key)
	pool.append(node)
	# Only the appearance prototype owns mesh-part nodes. Other identities keep
	# transforms/visibility/inspection state and draw through the same MultiMesh.
	# Hidden per-cell mesh nodes still consume RenderingServer instance capacity.
	return {"node": node, "fresh": pool.size() == 1}

func _sync_board_batches() -> void:
	if endgame_active(): return
	if _board_batch_root == null: _board_batch_root = _ensure_child("BoardBatches")
	for batch in _board_batches.values(): batch.multimesh.visible_instance_count = 0
	for key in _board_pool:
		var pool: Array = _board_pool[key]
		var count: int = _board_used.get(key, 0)
		if count == 0: continue
		var template: Node3D = pool[0]
		var part_index := 0
		for part in template.get_children():
			if not part is MeshInstance3D: continue
			var part_key: String = key + "/" + str(part_index)
			part_index += 1
			if not _board_batches.has(part_key):
				var batch := MultiMeshInstance3D.new()
				var instances := MultiMesh.new()
				instances.transform_format = MultiMesh.TRANSFORM_3D
				instances.use_colors = true
				instances.mesh = part.mesh
				batch.multimesh = instances
				var material = part.material_override.duplicate()
				if template._base_colors.has(part.material_override):
					material.albedo_color = template._base_colors[part.material_override][0]
					material.emission = template._base_colors[part.material_override][1]
				material.vertex_color_use_as_albedo = true
				# Live pieces fade between slices through instance alpha.
				if key.begins_with("active/") and material.transparency == BaseMaterial3D.TRANSPARENCY_DISABLED: material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
				batch.material_override = material
				_board_batch_root.add_child(batch)
				_board_batches[part_key] = batch
			var batch: MultiMeshInstance3D = _board_batches[part_key]
			if batch.multimesh.instance_count < count: batch.multimesh.instance_count = count
			batch.multimesh.visible_instance_count = count
			for index in count:
				var node: Node3D = pool[index]
				var slice_weight: float = node.get_meta("slice_transition_weight", 1.0)
				var resize := slice_weight < 1.0 and _slice_transition == "resize"
				var transform: Transform3D = (Transform3D(node.transform.basis * slice_weight, node.transform.origin) if resize else node.transform) * part.transform
				if not node.visible: transform.basis = Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
				batch.multimesh.set_instance_transform(index, transform)
				var weight: float = node.presentation_weight()
				# Halos are camera-facing sprites that ignore instance scale, so in
				# Shrink and Grow they fade with the cell instead of popping in full size.
				var fades := slice_weight < 1.0 and (_slice_transition == "fade" or str(part.name) == "Halo")
				batch.multimesh.set_instance_color(index, Color(weight, weight, weight, slice_weight if fades else 1.0))
		for index in count:
			for part in pool[index].get_children():
				if part is MeshInstance3D: part.visible = false

var _cell_root: Node3D
var _particle_root: Node3D
var _marker_root: Node3D


func _ready() -> void:
	_grid_root = _ensure_child("GridRoot")
	_annotation_root = _ensure_child("AnnotationRoot")
	_cell_root = _ensure_child("CellRoot")
	_particle_root = _ensure_child("ParticleRoot")
	_marker_root = _ensure_child("MarkerRoot")
	_completion_root = _ensure_child("CompletionRoot")
	_apply_profile_values()


func _process(delta: float) -> void:
	advance_slice_move(delta)
	advance_endgame(delta)
	advance_completion(delta)
	_refresh_settled_weights()
	if _basis_transition_progress >= 1.0:
		return
	_basis_transition_progress = minf(1.0, _basis_transition_progress + delta / maxf(_basis_transition_duration, 0.001))
	_apply_basis_presentation_transform(_basis_settle_scale())


func set_display_mode(display_mode: String) -> void:
	_apply_parameter_override("theme.name", ReplayVisuals.normalize_display_mode(display_mode))


func apply_presentation_profile(profile) -> bool:
	if profile == null or not profile.has_method("contract_conforms") or not profile.contract_conforms():
		return false
	cancel_endgame()
	cancel_completion()
	_release_completion_pool()
	_reset_board_pool()
	_presentation_profile = profile.detached_copy()
	_apply_profile_values()
	return true


func _apply_parameter_override(setting_id: String, value) -> bool:
	return apply_presentation_profile(_presentation_profile.with_overrides({setting_id: value}))


func _apply_profile_values() -> void:
	_display_mode = ReplayVisuals.normalize_display_mode(str(_presentation_profile.value("theme.name")))
	_show_w_labels = bool(_presentation_profile.value("display.show_w_labels"))
	_projection_strength = float(_presentation_profile.value("display.projection_strength"))
	_cell_scale = ReplayVisuals.CELL_SCALE * _projection_strength
	_particle_scale = ReplayVisuals.PARTICLE_SCALE * _projection_strength
	_event_scale = ReplayVisuals.EVENT_SCALE * _projection_strength
	_board_detail = str(_presentation_profile.value("display.board_detail"))
	_slice_transition = str(_presentation_profile.value("slice_set.transition"))
	_release_mode = str(_presentation_profile.value("endgame.boundary_mode"))
	_grid_mode = GridDisplayMode.from_value(_presentation_profile.value("display.grid_mode"))
	_locked_cell_opacity = float(_presentation_profile.value("settled_cells.opacity"))
	_high_contrast = bool(_presentation_profile.value("accessibility.high_contrast"))
	_reduced_motion = bool(_presentation_profile.value("accessibility.reduced_motion"))
	if _reduced_motion and _completion_timeline.active(): cancel_completion()
	_grid_opacity = float(_presentation_profile.value("board.grid_opacity"))
	_boundary_opacity = float(_presentation_profile.value("board.boundary_opacity"))
	_active_cell_opacity = float(_presentation_profile.value("active_cells.opacity"))
	_ghost_opacity_multiplier = float(_presentation_profile.value("ghost.opacity"))


func set_live_4d_basis(basis, animate: bool = true) -> void:
	_live_4d_basis = basis
	_basis_transition_progress = 1.0 if _reduced_motion or not animate else 0.0
	_apply_basis_presentation_transform(_basis_settle_scale())


func set_live_4d_local_orientation(orientation) -> void:
	if orientation != null:
		_live_4d_local_orientation = orientation


func set_layout_viewport_size(viewport_size: Vector2) -> void:
	if viewport_size.x >= 240.0 and viewport_size.y >= 120.0:
		_layout_viewport_size = viewport_size


func live_4d_local_orientation_snapshot() -> Dictionary:
	return _live_4d_local_orientation.snapshot()


func reset_live_4d_fit_envelope() -> void:
	_live_4d_fit_reference = {}
	_live_4d_fit_reference_layer_count = 1
	_basis_fit_scale = 1.0
	_basis_fit_position = Vector3.ZERO
	_apply_basis_presentation_transform(1.0)


# The camera's fitted screen area (CameraRig.fitted_view_frame()). Turning the
# slices never moves the camera, so the board is sized to stay inside this area.
# Empty shows the board at its natural size, ready to be measured by a fit.
func set_live_4d_fit_frame(frame: Dictionary) -> void:
	_live_4d_fit_frame = frame
	if frame.is_empty():
		reset_live_4d_fit_envelope()
	else:
		_update_live_4d_fit_envelope("live_4d")


# Synchronously drops presentation-owned geometry and derived fit/layout state.
# Shell preferences intentionally survive; B/L are restored by the app-owned
# lifecycle seam immediately after this teardown.
func clear_presentation() -> void:
	cancel_endgame()
	cancel_completion()
	_release_completion_pool()
	_reset_board_pool()
	inspection_cells.clear()
	_clear_root(_grid_root)
	_clear_root(_annotation_root)
	_seam_annotations = null
	_grid = null
	_clear_root(_cell_root)
	_clear_root(_particle_root)
	_clear_root(_marker_root)
	_particle_trails.clear()
	_presentation = BoardPresentationModelScript.new()
	_last_bounds = {"ok": false}
	_last_case_id = ""
	_last_frame_index = -1
	_basis_transition_progress = 1.0
	set_live_4d_fit_frame({})


func live_4d_basis_snapshot() -> Dictionary:
	var snapshot: Dictionary = _live_4d_basis.indicator_snapshot()
	snapshot["transition_progress"] = _basis_transition_progress
	return snapshot


# The game cockpit draws 4D slices closer together than the canonical spacing.
func set_compact_slice_label_scale(scale_factor: float) -> void:
	if is_instance_valid(_grid):
		_grid.set_compact_slice_label_scale(scale_factor)


func set_slice_spacing(gutter_scale: float, label_side_pad: float) -> void:
	_slice_gutter_scale = gutter_scale
	_slice_label_side_pad = label_side_pad


func render_snapshot(snapshot: Dictionary) -> void:
	render_interpolated_snapshot(snapshot, {}, 0.0)


func render_interpolated_snapshot(snapshot: Dictionary, next_snapshot: Dictionary = {}, alpha: float = 0.0) -> void:
	if snapshot.is_empty():
		return
	if _completion_timeline.active() and not _completion_context_matches(snapshot):
		cancel_completion()
		_release_completion_pool()
	if endgame_active() and (snapshot.get("board_shape", []) != _release_shape or not snapshot.get("game_over", false)): cancel_endgame()
	var case_id := str(snapshot.get("case_id", ""))
	var frame_index := int(snapshot.get("frame_index", 0))
	if case_id != _last_case_id or frame_index < _last_frame_index:
		_particle_trails.clear()
	_last_case_id = case_id
	_last_frame_index = frame_index

	var is_live_4d := str(snapshot.get("trace_type", "")) == "live_4d"
	var presentation_basis = _live_4d_basis if is_live_4d else null
	inspection_cells.clear()
	_presentation.projection.mapper.experimental_4d_view = experimental_4d_view if is_live_4d else TraceCoordinateMapper.View4D.W_SLICES
	_presentation.set_slice_spacing(
		_slice_gutter_scale if is_live_4d else 1.0,
		_slice_label_side_pad if is_live_4d else ReplayVisuals.W_SLICE_LABEL_BOUNDS_PAD
	)
	_presentation.configure(
		snapshot,
		presentation_basis,
		_live_4d_local_orientation if str(snapshot.get("trace_type", "")) == "live_4d" else null,
		1.0,
		_layout_viewport_size
	)
	current_slice_stride = _presentation.projection.mapper.slice_stride
	_last_bounds = _presentation.current_bounds()
	_update_live_4d_fit_envelope(str(snapshot.get("trace_type", "")))
	var board_context := str(snapshot.get("trace_type", "")) + "/" + str(_presentation.uses_live_exterior_cells)
	if board_context != _board_context:
		_reset_board_pool()
		_board_context = board_context
	_board_used.clear()
	for pool in _board_pool.values():
		for node in pool:
			node.visible = false
			if node.get_parent() == _cell_root: _cell_root.remove_child(node)
	_clear_root(_particle_root)
	_clear_root(_marker_root)

	if not is_instance_valid(_grid):
		_grid = GridRendererScript.new()
		_grid_root.add_child(_grid)
	_grid.visible = not snapshot.has("explorer_charts")
	if snapshot.has("explorer_charts"):
		if not is_instance_valid(_surface_charts):
			_surface_charts = preload("res://scripts/rendering/explorer_surface_charts.gd").new()
			_grid_root.add_child(_surface_charts)
		_surface_charts.visible = true
		_surface_charts.rebuild(snapshot, _presentation, _rebuild_chart_grid, _display_mode)
	else:
		if is_instance_valid(_surface_charts): _surface_charts.visible = false
		_rebuild_chart_grid(_grid, _presentation)

	if not is_instance_valid(_seam_annotations):
		_seam_annotations = preload("res://scripts/rendering/explorer_seam_annotations.gd").new()
		_annotation_root.add_child(_seam_annotations)
	_seam_annotations.rebuild(snapshot, _presentation, _display_mode)
	if _seam_annotations.visible and _last_bounds.get("ok", false):
		var padding := Vector3.ONE * ReplayVisuals.SEAM_FIT_PADDING
		_last_bounds = _last_bounds.duplicate(true)
		_last_bounds["min"] -= padding
		_last_bounds["max"] += padding

	var locked_material := ReplayVisuals.locked_cell_material(_display_mode, _locked_cell_opacity)
	var probe_before_material := ReplayVisuals.probe_before_material(_display_mode)
	var probe_after_material := ReplayVisuals.probe_after_material(_display_mode)
	var event_material := ReplayVisuals.event_marker_material(_display_mode)
	var receding_layers := SpatialReadability.recession_layers(_presentation.active_layer_indices(), _presentation.is_live)

	for cell in _presentation.locked_cells():
		var acquired := _acquire_board_cell("locked/" + str(cell.get("color_id", 0)))
		var node: Node3D = acquired.node
		if acquired.fresh:
			_cell_root.remove_child(node)
			_board_pool[node.get_meta("board_batch_key")].pop_back()
			node.free()
			node = _make_locked_cell(cell, _cell_root, locked_material)
			_board_pool["locked/" + str(cell.get("color_id", 0))].append(node)
		node.position = _presentation.render_cell_world_position(cell.position)
		node.basis = _presentation.local_render_basis()
		node.set_meta("canonical_position", cell.position.duplicate())
		node.name = "LockedCell"
		node.set_meta("presentation_role", "locked")
		var layer := _presentation.layer_index(cell.get("position", []))
		node.set_meta("presentation_layer", layer)
		node.set_meta("slice_weight", SpatialReadability.slice_weight(SpatialReadability.slice_distance(layer, receding_layers)))
		var locked_size := ReplayVisuals.LIVE_3D_LOCKED_CELL_SCALE if _presentation.uses_live_exterior_cells else ReplayVisuals.LIVE_LOCKED_CELL_SCALE
		_add_inspection_cell(node, cell, "locked", locked_size + ReplayVisuals.LIVE_3D_LOCKED_CELL_BORDER_DELTA * _edge_weight())
	_remap_completion()

	for cell in _presentation.ghost_cells():
		var acquired := _acquire_board_cell("ghost/" + str(cell.get("color_id", 0)))
		var ghost_node: Node3D = acquired.node
		ghost_node.name = "GhostCell"
		ghost_node.set_meta("presentation_role", "ghost")
		ghost_node.set_meta("canonical_position", cell.get("position", []).duplicate())
		var ghost_size := ReplayVisuals.LIVE_3D_GHOST_CELL_SCALE if _presentation.uses_live_exterior_cells else ReplayVisuals.LIVE_GHOST_CELL_SCALE
		if acquired.fresh:
			ghost_node.setup(
				_presentation.render_cell_world_position(cell.get("position", [])),
				ReplayVisuals.ghost_cell_material(_display_mode, int(cell.get("color_id", 0)), _high_contrast, _ghost_opacity_multiplier),
				ghost_size,
				ghost_size,
				ReplayVisuals.ghost_cell_border_material(_display_mode, _high_contrast),
				ghost_size + ReplayVisuals.LIVE_CELL_BORDER_DELTA * _edge_weight()
			)
		ghost_node.position = _presentation.render_cell_world_position(cell.get("position", []))
		ghost_node.basis = _presentation.local_render_basis()
		_add_inspection_cell(ghost_node, cell, "ghost", ghost_size + ReplayVisuals.LIVE_CELL_BORDER_DELTA * _edge_weight())

	var active_cells := _presentation.active_cells()
	var active_records: Array = []
	for active_index in range(active_cells.size()):
		var cell = active_cells[active_index]
		var active_key := "active/" + str(cell.get("color_id", 1)) + "/" + str(active_index == 0 and not bool(snapshot.get("practice", false))) + "/" + str(_live_3d_rotation_pulse(snapshot))
		var position := _presentation.render_active_world_position(cell.get("position", []))
		var node := _prepare_active_node(_acquire_board_cell(active_key), cell, active_index, snapshot, position)
		node.name = "ActiveCell"
		node.set_meta("presentation_role", "active")
		node.set_meta("canonical_position", cell.get("position", []).duplicate())
		var active_size := ReplayVisuals.LIVE_3D_ACTIVE_CELL_SCALE if _presentation.uses_live_exterior_cells else ReplayVisuals.LIVE_ACTIVE_CELL_SCALE
		_add_inspection_cell(node, cell, "active", active_size + ReplayVisuals.LIVE_3D_ACTIVE_CELL_BORDER_DELTA * _edge_weight())
		active_records.append({"node": node, "key": active_key, "cell": cell, "index": active_index, "world": position, "layer": _presentation.layer_index(cell.get("position", []))})
	_update_slice_move(snapshot, is_live_4d, active_records)
	set_isolated_slice(isolated_slice)
	_refresh_settled_weights(true)
	if endgame_active(): _draw_endgame()
	_render_markers_and_particles(next_snapshot, alpha, probe_before_material, probe_after_material, event_material)


# Gameplay cells do not carry stable per-cell IDs in the exported traces, so a
# cell is drawn on the current discrete frame; only a pure slice move animates.
func _prepare_active_node(acquired: Dictionary, cell: Dictionary, active_index: int, snapshot: Dictionary, position: Vector3) -> Node3D:
		var node: Node3D = acquired.node
		var active_color_id := int(cell.get("color_id", 1))
		var active_size := ReplayVisuals.LIVE_3D_ACTIVE_CELL_SCALE if _presentation.uses_live_exterior_cells else ReplayVisuals.LIVE_ACTIVE_CELL_SCALE
		var show_origin_marker := active_index == 0 and not bool(snapshot.get("practice", false))
		if acquired.fresh:
			if _presentation.uses_live_exterior_cells:
				node.setup_exterior_block(
					position,
					ReplayVisuals.live_3d_active_face_materials(_display_mode, active_color_id, _active_cell_opacity),
					ReplayVisuals.live_3d_active_cell_border_material(_display_mode),
					active_size,
					active_size + ReplayVisuals.LIVE_3D_ACTIVE_CELL_BORDER_DELTA * _edge_weight(),
					_live_3d_rotation_pulse(snapshot),
					ReplayVisuals.live_3d_origin_marker_material(_display_mode) if show_origin_marker else null,
					ReplayVisuals.LIVE_3D_ORIGIN_MARKER_SCALE if show_origin_marker else 0.0
				)
			else:
				node.setup(
					position,
					_live_active_material(active_color_id, _presentation.uses_live_exterior_cells, _presentation.is_live),
					active_size if _presentation.is_live else ReplayVisuals.ACTIVE_GAMEPLAY_CELL_SCALE,
					active_size if _presentation.is_live else -1.0,
					_live_active_border_material(_presentation.uses_live_exterior_cells, _presentation.is_live),
					(active_size + ReplayVisuals.LIVE_CELL_BORDER_DELTA * _edge_weight()) if _presentation.is_live else 0.0,
					ReplayVisuals.live_cell_bevel_materials(_display_mode, active_color_id, true, _active_cell_opacity) if _presentation.is_live else {}
				)
			if _presentation.is_live:
				node.add_halo(ReplayVisuals.live_active_halo_material(_display_mode, active_color_id), active_size * ReplayVisuals.luminous_halo_scale())
		node.position = position
		node.basis = _presentation.local_render_basis()
		return node


func _update_slice_move(snapshot: Dictionary, is_live_4d: bool, records: Array) -> void:
	var mapper = _presentation.projection.mapper
	var allowed: bool = is_live_4d and _slice_transition != "simple" and not _reduced_motion and _slice_transition_seconds > 0.0 \
		and not bool(snapshot.get("game_over", false)) and isolated_slice < 0 and mapper.experimental_4d_view == TraceCoordinateMapper.View4D.W_SLICES
	var current: Array = []
	for record in records:
		var local: Vector3 = record.world - mapper.slice_anchor(record.layer) if record.layer >= 0 else Vector3.INF
		current.append({"world": record.world, "layer": record.layer, "local": local})
	var targets: Array = current.map(func(entry): return entry.world)
	if allowed and _is_slice_move(_last_active_slices, current):
		_slice_move = {"from": _last_active_slices.map(func(entry): return entry.world), "to": targets, "elapsed": 0.0, "pairs": []}
	elif not _slice_move.is_empty() and (not allowed or _slice_move.to != targets):
		_slice_move.clear()
	_last_active_slices = current
	if _slice_move.is_empty(): return
	var pairs: Array = []
	for index in records.size():
		var record: Dictionary = records[index]
		var source := _prepare_active_node(_acquire_board_cell(record.key), record.cell, record.index, snapshot, _slice_move.from[index])
		source.name = "ActiveCellSliceSource"
		source.set_meta("presentation_role", "active_slice_source")
		pairs.append({"target": record.node, "source": source})
	_slice_move.pairs = pairs
	_apply_slice_move_weights()


# Every cell changed slice by the same step while keeping its place within the slice.
func _is_slice_move(previous: Array, current: Array) -> bool:
	if previous.is_empty() or previous.size() != current.size(): return false
	var step := 0
	for index in current.size():
		var before: Dictionary = previous[index]
		var after: Dictionary = current[index]
		if before.layer < 0 or after.layer < 0 or before.layer == after.layer: return false
		if index == 0: step = after.layer - before.layer
		elif after.layer - before.layer != step: return false
		if not before.local.is_equal_approx(after.local): return false
	return true


func advance_slice_move(delta: float) -> void:
	if _slice_move.is_empty(): return
	_slice_move.elapsed += delta
	_apply_slice_move_weights()
	_sync_board_batches()


func _apply_slice_move_weights() -> void:
	var progress := clampf(float(_slice_move.elapsed) / _slice_transition_seconds, 0.0, 1.0)
	for pair in _slice_move.pairs:
		pair.target.set_meta("slice_transition_weight", progress)
		pair.source.set_meta("slice_transition_weight", 1.0 - progress)
		if progress >= 1.0: pair.source.visible = false
	if progress >= 1.0: _slice_move.clear()


func slice_move_progress() -> float:
	return -1.0 if _slice_move.is_empty() else clampf(float(_slice_move.elapsed) / _slice_transition_seconds, 0.0, 1.0)


func _render_markers_and_particles(next_snapshot: Dictionary, alpha: float, probe_before_material: Material, probe_after_material: Material, event_material: Material) -> void:
	for marker in _presentation.probe_markers():
		var marker_node := EventMarkerRendererScript.new()
		_marker_root.add_child(marker_node)
		var probe_material := probe_after_material if str(marker.get("kind", "")) == "probe_after" else probe_before_material
		marker_node.setup(
			_presentation.render_world_position_with_local_offset(
				marker.get("position", []),
				Vector3.UP * ReplayVisuals.PROBE_MARKER_HEIGHT
			),
			probe_material,
			1.35 if str(marker.get("presentation_role", "")) == "lesson_target" else _event_scale * 1.05,
			1.0,
			not _reduced_motion
		)

	for marker in _presentation.event_markers():
		var marker_node := EventMarkerRendererScript.new()
		_marker_root.add_child(marker_node)
		marker_node.setup(
			_presentation.render_world_position_with_local_offset(
				marker.get("position", []),
				Vector3.UP * ReplayVisuals.EVENT_MARKER_HEIGHT
			),
			event_material,
			_event_scale,
			1.0 - ((0.0 if _reduced_motion else alpha) * 0.65),
			not _reduced_motion
		)

	for particle in _presentation.particles():
		var particle_node := ParticleRendererScript.new()
		_particle_root.add_child(particle_node)
		var radius := maxf(_particle_scale, float(particle.get("radius", _particle_scale)))
		var escaped := bool(particle.get("escaped", false))
		var color_id := int(particle.get("color_id", 0))
		var particle_id := int(particle.get("particle_id", -1))
		var particle_position := _presentation.render_world_position(particle.get("position", []))
		var next_particle := _matching_particle(particle_id, next_snapshot.get("particles", []))
		if not next_particle.is_empty():
			# Endgame particles have stable trace IDs, so this is visual-only
			# interpolation between exported frames, not simulation.
			particle_position = particle_position.lerp(
				_presentation.render_world_position(next_particle.get("position", [])),
				0.0 if _reduced_motion else alpha
			)
		var trail_positions := _trail_positions_for_particle(particle_id, particle_position)
		particle_node.setup(
			particle_position,
			ReplayVisuals.particle_material(_display_mode, escaped, color_id),
			ReplayVisuals.particle_core_material(_display_mode, escaped, color_id),
			radius,
			particle.get("velocity", []),
			ReplayVisuals.particle_trail_material(_display_mode, escaped, color_id),
			trail_positions
		)


func current_bounds() -> Dictionary:
	if not _last_bounds.get("ok", false):
		return _last_bounds
	# Basis-envelope stabilization is a real renderer-root transform. Camera
	# fitting must consume the render-effective bounds, not the larger unscaled
	# source AABB, or non-identity presentations are fitted twice and look tiny.
	var minimum: Vector3 = _last_bounds.get("min", Vector3.ZERO) * scale + position
	var maximum: Vector3 = _last_bounds.get("max", Vector3.ZERO) * scale + position
	return {"ok": true, "min": minimum, "max": maximum}


# Global position of a board cell as currently presented (basis, slice row,
# renderer transform and world reflection included), so callers can measure
# which way a board axis actually runs on screen.
func cell_global_position(coordinates: Array) -> Vector3:
	return to_global(_presentation.render_cell_world_position(coordinates))


func presented_board_shape() -> Array:
	return _presentation.board_shape() if _presentation != null else []


# Render-effective per-slice boxes, transformed exactly as current_bounds()
# transforms the collection AABB so both describe the same rendered geometry.
func current_content_boxes(include_fit_padding: bool = true) -> Array:
	if not _last_bounds.get("ok", false) or _presentation == null:
		return []
	var boxes: Array = []
	for box in _presentation.content_slice_boxes(include_fit_padding):
		boxes.append({
			"min": (box.get("min", Vector3.ZERO) as Vector3) * scale + position,
			"max": (box.get("max", Vector3.ZERO) as Vector3) * scale + position,
		})
	return boxes


func _update_live_4d_fit_envelope(trace_type: String) -> void:
	if trace_type != "live_4d" or not _last_bounds.get("ok", false):
		_basis_fit_scale = 1.0
		_basis_fit_position = Vector3.ZERO
		_apply_basis_presentation_transform(1.0)
		return
	if _live_4d_fit_reference.is_empty() or _live_4d_basis.is_identity():
		_live_4d_fit_reference = _last_bounds.duplicate(true)
		_live_4d_fit_reference_layer_count = _presentation.projection.mapper.current_layer_count()
	if not _live_4d_fit_frame.is_empty():
		_fit_live_4d_to_frame()
		return
	var reference_min: Vector3 = _live_4d_fit_reference.get("min", Vector3.ZERO)
	var reference_max: Vector3 = _live_4d_fit_reference.get("max", Vector3.ZERO)
	var current_min: Vector3 = _last_bounds.get("min", Vector3.ZERO)
	var current_max: Vector3 = _last_bounds.get("max", Vector3.ZERO)
	var reference_size := reference_max - reference_min
	var current_size := current_max - current_min
	_basis_fit_scale = 1.0
	for axis in range(3):
		if current_size[axis] > 0.001:
			_basis_fit_scale = minf(_basis_fit_scale, reference_size[axis] / current_size[axis])
	var minimum_legible_scale := 0.65 if _live_4d_fit_reference_layer_count >= 4 else (0.45 if _live_4d_fit_reference_layer_count >= 2 else 0.20)
	_basis_fit_scale = clampf(_basis_fit_scale, minimum_legible_scale, 1.0)
	var reference_center := (reference_min + reference_max) * 0.5
	var current_center := (current_min + current_max) * 0.5
	_basis_fit_position = reference_center - current_center * _basis_fit_scale
	_apply_basis_presentation_transform(_basis_settle_scale())


# Centres the slices on the fitted area and shrinks them only as far as every
# slice, with its label, needs to stay inside it. Measured on screen, so depth
# that the player cannot see never makes the board smaller.
func _fit_live_4d_to_frame() -> void:
	var right: Vector3 = _live_4d_fit_frame["right"]
	var up: Vector3 = _live_4d_fit_frame["up"]
	var half_size: Vector2 = _live_4d_fit_frame["half_size"]
	var center: Vector3 = ((_last_bounds["min"] as Vector3) + (_last_bounds["max"] as Vector3)) * 0.5
	var reach := Vector2.ZERO
	for box in _presentation.content_slice_boxes():
		var box_center: Vector3 = (box["min"] + box["max"]) * 0.5 - center
		var box_half: Vector3 = (box["max"] - box["min"]) * 0.5
		reach.x = maxf(reach.x, absf(box_center.dot(right)) + box_half.dot(right.abs()))
		reach.y = maxf(reach.y, absf(box_center.dot(up)) + box_half.dot(up.abs()))
	_basis_fit_scale = 1.0
	for axis in 2:
		if reach[axis] > 0.001:
			_basis_fit_scale = minf(_basis_fit_scale, half_size[axis] / reach[axis])
	_basis_fit_position = (_live_4d_fit_frame["center"] as Vector3) - center * _basis_fit_scale
	if _basis_fit_position.length() < 0.001:
		_basis_fit_position = Vector3.ZERO
	_apply_basis_presentation_transform(_basis_settle_scale())


# Snapshot refreshes retain the same in-progress pose as animation frames.
func _basis_settle_scale() -> float:
	return lerpf(0.965, 1.0, 1.0 - pow(1.0 - _basis_transition_progress, 3.0))


func _apply_basis_presentation_transform(settle_scale: float) -> void:
	scale = Vector3.ONE * _basis_fit_scale * settle_scale
	position = _basis_fit_position


func _live_locked_material(color_id: int, is_live_3d_snapshot: bool, is_live_snapshot: bool, replay_material: Material) -> Material:
	if is_live_3d_snapshot:
		return ReplayVisuals.live_3d_locked_cell_material(_display_mode, color_id, _locked_cell_opacity)
	if is_live_snapshot:
		return ReplayVisuals.live_locked_cell_material(_display_mode, color_id, _locked_cell_opacity)
	return replay_material


func _live_active_material(color_id: int, is_live_3d_snapshot: bool, is_live_snapshot: bool) -> Material:
	if is_live_3d_snapshot:
		return ReplayVisuals.live_3d_active_cell_material(_display_mode, color_id, _active_cell_opacity)
	if is_live_snapshot:
		return ReplayVisuals.live_active_cell_material(_display_mode, color_id, _active_cell_opacity)
	return ReplayVisuals.gameplay_active_cell_material(_display_mode, _active_cell_opacity)


func _live_locked_border_material(is_live_3d_snapshot: bool, is_live_snapshot: bool) -> Material:
	if is_live_3d_snapshot:
		return ReplayVisuals.live_3d_locked_cell_border_material(_display_mode)
	if is_live_snapshot:
		return ReplayVisuals.live_locked_cell_border_material(_display_mode)
	return null


func _live_active_border_material(is_live_3d_snapshot: bool, is_live_snapshot: bool) -> Material:
	if is_live_3d_snapshot:
		return ReplayVisuals.live_3d_active_cell_border_material(_display_mode)
	if is_live_snapshot:
		return ReplayVisuals.live_active_cell_border_material(_display_mode)
	return null


func _live_3d_rotation_pulse(snapshot: Dictionary) -> float:
	if _reduced_motion:
		return 0.0
	var last_command := str(snapshot.get("last_command", ""))
	if not last_command.begins_with("rotate_"):
		return 0.0
	return 1.0 if str(snapshot.get("last_command_status", "")) == "accepted" else 0.55


func presentation_preferences_snapshot() -> Dictionary:
	return {
		"board_detail": _board_detail,
		"high_contrast": _high_contrast,
		"reduced_motion": _reduced_motion,
		"profile": _presentation_profile.snapshot(),
	}


func _edge_weight() -> float:
	var detail_weight := 0.9 if _board_detail == "minimal" else (1.25 if _board_detail == "full" else 1.0)
	return detail_weight * (1.55 if _high_contrast else 1.0)


# Stage 58C: settled cells recede with distance from the active 4D slice and
# with camera depth across their own board box. Depth weights depend only on
# the view direction in board space, so they follow camera orbit and
# presentation rotation without frame-time state.
func _refresh_settled_weights(force: bool = false) -> void:
	if _cell_root == null or endgame_active():
		return
	var view := _board_view_direction()
	if not force and view.is_equal_approx(_settled_weight_view):
		return
	_settled_weight_view = view
	var depth_ranges := {}
	for node in _cell_root.get_children():
		if str(node.get_meta("presentation_role", "")) != "locked":
			continue
		var weight := float(node.get_meta("slice_weight", 1.0))
		if view != Vector3.ZERO:
			var layer := int(node.get_meta("presentation_layer", 0))
			if not depth_ranges.has(layer):
				depth_ranges[layer] = SpatialReadability.depth_range(_presentation.slice_corners(layer), view)
			weight *= SpatialReadability.depth_weight(SpatialReadability.normalized_depth((node as Node3D).position, view, depth_ranges[layer]))
		node.set_presentation_weight(SpatialReadability.quantized(weight))
	_sync_board_batches()


# Camera forward expressed in this renderer's board space; zero when the board
# has no live exterior cells or no camera looks at it.
func _board_view_direction() -> Vector3:
	if not is_inside_tree() or not _presentation.uses_live_exterior_cells:
		return Vector3.ZERO
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return Vector3.ZERO
	return (global_transform.basis.inverse() * -camera.global_transform.basis.z).normalized()


func _matching_particle(particle_id: int, particles: Array) -> Dictionary:
	if particle_id < 0:
		return {}
	for particle in particles:
		if int(particle.get("particle_id", -1)) == particle_id:
			return particle
	return {}


func _trail_positions_for_particle(particle_id: int, position: Vector3) -> Array:
	if particle_id < 0:
		return []
	var key := str(particle_id)
	var trail: Array = _particle_trails.get(key, [])
	if trail.is_empty() or trail[trail.size() - 1].distance_to(position) > 0.02:
		trail.append(position)
	while trail.size() > ReplayVisuals.PARTICLE_TRAIL_HISTORY:
		trail.pop_front()
	_particle_trails[key] = trail
	return trail.duplicate()


func _ensure_child(node_name: String) -> Node3D:
	var existing := get_node_or_null(node_name)
	if existing != null:
		return existing
	var node := Node3D.new()
	node.name = node_name
	add_child(node)
	return node


func _clear_root(root: Node) -> void:
	if root == null:
		return
	for child in root.get_children():
		# queue_free() alone keeps obsolete presentation geometry attached until
		# the frame ends. Detach synchronously so a lock/spawn refresh exposes
		# only the authoritative locked/Ghost/active node sets immediately.
		root.remove_child(child)
		child.queue_free()


func _rebuild_chart_grid(grid, model) -> void:
	grid.rebuild(
		model.dimension,
		model.projection,
		_display_mode,
		model.is_live,
		_show_w_labels and model.projection.mapper.experimental_4d_view != TraceCoordinateMapper.View4D.PROJECTION,
		[0] if model.projection.mapper.experimental_4d_view == TraceCoordinateMapper.View4D.PROJECTION else model.active_layer_indices(),
		_board_detail,
		_high_contrast,
		_grid_mode,
		_grid_opacity,
		_boundary_opacity,
		float(_presentation_profile.value("board.enclosure_opacity")),
		float(_presentation_profile.value("board.back_scaffold_opacity")),
		float(_presentation_profile.value("board.cell_volume_opacity"))
	)


func _make_locked_cell(cell: Dictionary, parent: Node3D, locked_material: Material = null) -> Node3D:
	var node := CellRendererScript.new()
	node.set_meta("canonical_position", cell.position.duplicate())
	parent.add_child(node)
	if locked_material == null and not _presentation.is_live:
		locked_material = ReplayVisuals.locked_cell_material(_display_mode, _locked_cell_opacity)
	var locked_color_id := int(cell.get("color_id", 0))
	var locked_size := ReplayVisuals.LIVE_3D_LOCKED_CELL_SCALE if _presentation.uses_live_exterior_cells else ReplayVisuals.LIVE_LOCKED_CELL_SCALE
	var locked_position := _presentation.render_cell_world_position(cell.get("position", []))
	if _presentation.uses_live_exterior_cells:
		node.setup_exterior_block(
			locked_position,
			ReplayVisuals.live_3d_locked_face_materials(_display_mode, locked_color_id, _locked_cell_opacity),
			ReplayVisuals.live_3d_locked_cell_border_material(_display_mode),
			locked_size,
			locked_size + ReplayVisuals.LIVE_3D_LOCKED_CELL_BORDER_DELTA * _edge_weight()
		)
	else:
		node.setup(
			locked_position,
			_live_locked_material(locked_color_id, _presentation.uses_live_exterior_cells, _presentation.is_live, locked_material),
			locked_size if _presentation.is_live else _cell_scale * 0.95,
			locked_size if _presentation.is_live else -1.0,
			_live_locked_border_material(_presentation.uses_live_exterior_cells, _presentation.is_live),
			(locked_size + ReplayVisuals.LIVE_CELL_BORDER_DELTA * _edge_weight()) if _presentation.is_live else 0.0,
			ReplayVisuals.live_cell_bevel_materials(_display_mode, locked_color_id, false, _locked_cell_opacity) if _presentation.is_live else {}
		)
	node.basis = _presentation.local_render_basis()
	return node

func configure_completion(config: Dictionary) -> bool:
	cancel_endgame()
	_release_policy.clear()
	_release_modes.clear()
	var modes = config.get("endgame_boundary_modes", {})
	if modes is Dictionary: _release_modes = modes.duplicate(true)
	var release = config.get("endgame_release", {})
	if release is Dictionary:
		var step = release.get("single_slice_anchor_step", [])
		var valid: bool = step is Array and step.size() == 3
		if valid:
			for value in step: valid = valid and (typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT) and is_finite(float(value))
		var margin = release.get("escape_screen_margin_fraction")
		valid = valid and (typeof(margin) == TYPE_INT or typeof(margin) == TYPE_FLOAT) and is_finite(float(margin)) and float(margin) >= 0.0
		if valid and Vector3(float(step[0]), float(step[1]), float(step[2])).length_squared() > 0.0: _release_policy = release.duplicate(true)
	_slice_transition_seconds = 0.0
	var slice_policy = config.get("slice_transition", {})
	if slice_policy is Dictionary:
		var seconds = slice_policy.get("duration_seconds")
		if (typeof(seconds) == TYPE_INT or typeof(seconds) == TYPE_FLOAT) and is_finite(float(seconds)) and float(seconds) > 0.0: _slice_transition_seconds = float(seconds)
	cancel_completion()
	_release_completion_pool()
	return _completion_timeline.configure(config.get("completion_pop", {}))

func begin_completion(geometry: Dictionary) -> bool:
	cancel_completion()
	if not _completion_timeline.start(geometry, _reduced_motion): return false
	for entry in _completion_timeline.cells:
		_completion_nodes.append({"cell": entry.cell, "entry": entry, "parts": []})
	if not _reduced_motion:
		for entry in _completion_timeline.survivors:
			var survivor: Dictionary = entry.survivor
			_completion_destinations[str(survivor.destination)] = true
			_completion_hold_nodes.append({"cell": {"position": survivor.source.duplicate(), "color_id": survivor.color_id}, "entry": entry, "parts": []})
	_build_completion_batches()
	_remap_completion()
	return true

func completion_animated() -> bool:
	return _completion_timeline.active() and not _completion_timeline.reduced

func advance_completion(delta: float) -> void:
	if not _completion_timeline.active(): return
	var identity := [_completion_timeline.geometry.owner, _completion_timeline.geometry.generation, _completion_timeline.geometry.attempt]
	var waves: Array = _completion_timeline.advance(delta)
	if not _completion_timeline.active():
		cancel_completion()
		completion_finished.emit(identity)
		return
	_remap_completion()
	for wave in waves: completion_wave.emit(identity, int(wave.index), float(wave.phase))

func cancel_completion(_generation: int = 0, _reason: String = "") -> void:
	_completion_timeline.cancel()
	_completion_nodes.clear()
	_completion_hold_nodes.clear()
	_completion_destinations.clear()
	for batch in _completion_batches.values(): batch.multimesh.visible_instance_count = 0
	if _cell_root != null:
		for node in _cell_root.get_children():
			if node.has_meta("completion_hidden"):
				node.visible = true
				node.remove_meta("completion_hidden")
	_sync_board_batches()

func _release_completion_pool() -> void:
	_completion_batches.clear()
	_completion_templates.clear()
	if _completion_root != null: _clear_root(_completion_root)

# Build each approved cell appearance once per color/style, then reuse its mesh
# parts/materials in MultiMesh batches. Per-frame work updates instance data only.
func _completion_parts(color_id: int) -> Array:
	var key := "%s/%s/%s/%d" % [_display_mode, _presentation.uses_live_exterior_cells, _reduced_motion, color_id]
	if _completion_templates.has(key): return _completion_templates[key]
	var template: Node3D
	if _reduced_motion:
		template = CellRendererScript.new()
		_completion_root.add_child(template)
		var size := ReplayVisuals.LIVE_3D_LOCKED_CELL_SCALE if _presentation.uses_live_exterior_cells else ReplayVisuals.LIVE_LOCKED_CELL_SCALE
		template.setup_static_outline(Vector3.ZERO, size, size * float(_completion_timeline.policy.static_outline_scale), _live_locked_border_material(_presentation.uses_live_exterior_cells, true))
	else:
		template = _make_locked_cell({"position": _completion_timeline.cells[0].cell.position, "color_id": color_id}, _completion_root)
	var parts: Array = []
	for child in template.get_children():
		if not child is MeshInstance3D: continue
		var material = child.material_override.duplicate()
		material.vertex_color_use_as_albedo = true
		parts.append({"key": key + "/" + str(parts.size()), "mesh": child.mesh, "material": material, "transform": child.transform})
	_completion_root.remove_child(template)
	template.free()
	_completion_templates[key] = parts
	return parts

func _build_completion_batches() -> void:
	var groups: Dictionary = {}
	for record in _completion_nodes + _completion_hold_nodes:
		var parts: Array = _completion_parts(int(record.cell.color_id))
		var group_key: String = parts[0].key
		if not groups.has(group_key): groups[group_key] = {"parts": parts, "records": []}
		record["parts"] = parts
		record["instance_index"] = groups[group_key].records.size()
		groups[group_key].records.append(record)
	for group in groups.values():
		var count: int = group.records.size()
		for part in group.parts:
			var batch: MultiMeshInstance3D
			if _completion_batches.has(part.key):
				batch = _completion_batches[part.key]
			else:
				batch = MultiMeshInstance3D.new()
				batch.name = "CompletionCellBatch"
				var instances := MultiMesh.new()
				instances.transform_format = MultiMesh.TRANSFORM_3D
				instances.use_colors = true
				instances.mesh = part.mesh
				batch.multimesh = instances
				batch.material_override = part.material
				_completion_root.add_child(batch)
				_completion_batches[part.key] = batch
			if batch.multimesh.instance_count < count: batch.multimesh.instance_count = count
			batch.multimesh.visible_instance_count = count
			part["batch"] = batch

func _write_completion_record(record: Dictionary, pose: Dictionary, base_weight: float, world_override = null) -> void:
	var world: Vector3 = _presentation.render_cell_world_position(record.cell.position) if world_override == null else world_override
	var cell_transform := Transform3D(_presentation.local_render_basis().scaled(Vector3.ONE * float(pose.scale)), world)
	record["cell_transform"] = cell_transform
	record["pose"] = pose
	var displayed := cell_transform
	if not pose.visible: displayed.basis = Basis.IDENTITY.scaled(Vector3.ZERO)
	for part in record.parts:
		part.batch.multimesh.set_instance_transform(int(record.instance_index), displayed * part.transform)
		part.batch.multimesh.set_instance_color(int(record.instance_index), Color(base_weight * float(pose.weight), base_weight * float(pose.weight), base_weight * float(pose.weight), 1.0))

func _remap_completion() -> void:
	if not _completion_timeline.active(): return
	var view := _board_view_direction()
	var receding: Array = SpatialReadability.recession_layers(_presentation.active_layer_indices(), _presentation.is_live)
	var depths: Dictionary = {}
	for record in _completion_nodes:
		_write_completion_record(record, _completion_timeline.pose(record.entry), 1.0 if _reduced_motion else _completion_base_weight(record.cell.position, view, receding, depths))
	for record in _completion_hold_nodes:
		var survivor: Dictionary = record.entry.survivor
		var mapped: Dictionary = _presentation.interpolate_cell_path(survivor.source, survivor.destination, _completion_timeline.survivor_progress(record.entry))
		if not mapped.get("ok", false):
			cancel_completion()
			return
		_write_completion_record(record, {"visible": true, "scale": 1.0, "weight": 1.0}, _completion_base_weight(record.cell.position, view, receding, depths, mapped.world_position), mapped.world_position)
	for node in _cell_root.get_children():
		if node.get_meta("presentation_role", "") == "locked" and _completion_destinations.has(str(node.get_meta("canonical_position", []))):
			node.visible = false
			node.set_meta("completion_hidden", true)
	_sync_board_batches()

func completion_visible_instances() -> int:
	var count := 0
	for batch in _completion_batches.values(): count += batch.multimesh.visible_instance_count
	return count

func _completion_context_matches(snapshot: Dictionary) -> bool:
	var shape = snapshot.get("board_shape", [])
	var expected: Array = _completion_timeline.geometry.board_shape
	if not shape is Array or shape.size() != expected.size(): return false
	for axis in expected.size():
		if (typeof(shape[axis]) != TYPE_INT and typeof(shape[axis]) != TYPE_FLOAT) or float(shape[axis]) != float(expected[axis]): return false
	return str(snapshot.get("trace_type", "")) == "live_%dd" % _completion_timeline.geometry.dimension

func _completion_base_weight(coordinate: Array, view: Vector3, receding: Array, depths: Dictionary, world_override = null) -> float:
	var layer := _presentation.layer_index(coordinate)
	var weight := SpatialReadability.slice_weight(SpatialReadability.slice_distance(layer, receding))
	if view != Vector3.ZERO:
		if not depths.has(layer): depths[layer] = SpatialReadability.depth_range(_presentation.slice_corners(layer), view)
		weight *= SpatialReadability.depth_weight(SpatialReadability.normalized_depth(_presentation.render_cell_world_position(coordinate) if world_override == null else world_override, view, depths[layer]))
	return SpatialReadability.quantized(weight)
