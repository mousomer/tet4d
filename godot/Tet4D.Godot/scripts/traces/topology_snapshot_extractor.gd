extends RefCounted

class_name TopologySnapshotExtractor


const Snapshot = preload("res://scripts/traces/snapshot_helpers.gd")


static func extract(document: TraceDocument, frame: Dictionary, snapshot: Dictionary) -> void:
	var before_probe := _nested_array(frame, ["before", "probe_coord"])
	var after_probe := _nested_array(frame, ["after", "probe_coord"])
	Snapshot.append_marker(snapshot["probe_markers"], "probe_before", "Probe Before", before_probe)
	Snapshot.append_marker(snapshot["probe_markers"], "probe_after", "Probe After", after_probe)

	for moved_cell in _nested_array(frame, ["piece_transport", "moved_cells"]):
		Snapshot.append_cell(
			snapshot["active_cells"],
			"Transport",
			1,
			{"position": moved_cell},
			false
		)

	var traversal := _nested_dict(frame, ["probe_result", "traversal"])
	if not traversal.is_empty():
		Snapshot.append_marker(
			snapshot["event_markers"],
			"seam",
			Snapshot.summary_of(traversal),
			after_probe if not after_probe.is_empty() else before_probe
		)
		snapshot["event_lines"].append(Snapshot.summary_of(traversal))

	for cell_step in _nested_array(frame, ["piece_transport", "cell_steps"]):
		var cell_traversal_value: Variant = cell_step.get("traversal", {})
		var cell_traversal: Dictionary = cell_traversal_value if cell_traversal_value is Dictionary else {}
		if cell_traversal.is_empty():
			continue
		Snapshot.append_marker(
			snapshot["event_markers"],
			"cell_step",
			Snapshot.summary_of(cell_traversal),
			cell_step.get("to", before_probe)
		)
		snapshot["event_lines"].append(Snapshot.summary_of(cell_traversal))

	snapshot["metadata_lines"] = Snapshot.kv_lines(
		[
			["mode", "Topology Replay"],
			["case_id", document.case_id],
			["command", frame.get("command_id", "")],
			["legal", frame.get("legal", "")],
			["dimension", document.dimension],
			["state_hash", snapshot.get("state_hash", "")],
		]
	)
	var diagnostics: Variant = frame.get("diagnostics", document.initial.get("diagnostics", {}))
	if diagnostics is Dictionary:
		if diagnostics.has("summary"):
			snapshot["diagnostics_lines"].append("summary: %s" % diagnostics.get("summary"))
		for warning in diagnostics.get("warnings", []):
			snapshot["diagnostics_lines"].append("warning: %s" % warning)
		if snapshot["diagnostics_lines"].is_empty():
			snapshot["diagnostics_lines"].append(Snapshot.summary_of(diagnostics))
	else:
		snapshot["diagnostics_lines"].append(Snapshot.summary_of(diagnostics))


static func _nested_dict(source, path: Array) -> Dictionary:
	var value = Snapshot.nested_value(source, path, {})
	return value if value is Dictionary else {}


static func _nested_array(source, path: Array) -> Array:
	var value = Snapshot.nested_value(source, path, [])
	return value if value is Array else []
