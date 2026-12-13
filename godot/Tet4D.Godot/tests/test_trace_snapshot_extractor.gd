extends RefCounted


func run() -> Array:
	var failures: Array = []
	var bundle_result := BundleLoader.load_bundle()
	if not bundle_result.get("ok", false):
		failures.append("bundle load failed: %s" % bundle_result.get("error", "unknown"))
		return failures
	for trace_type in ["topology", "gameplay", "endgame"]:
		var cases: Array = bundle_result.get("cases_by_type", {}).get(trace_type, [])
		if cases.is_empty():
			failures.append("no %s case available" % trace_type)
			continue
		for entry in cases:
			var loaded := BundleLoader.load_trace_document(bundle_result.bundle_root, entry)
			if not loaded.get("ok", false):
				failures.append("failed to load %s document %s" % [trace_type, entry.get("case_id", "")])
				continue
			var document: TraceDocument = loaded.document
			if document.frame_count() == 0:
				var empty := TraceSnapshotExtractor.extract(document, 0)
				if (
					document.expected_frame_count != 0
					or empty.frame_count != 0
					or empty.entity_count != 0
					or empty.case_id != document.case_id
					or empty.state_hash != entry.get("final_state_hash")
					or empty.metadata_lines != ["No frames in trace."]
				):
					failures.append("%s invalid empty snapshot" % document.case_id)
				continue
			for index in range(document.frame_count()):
				var snapshot := TraceSnapshotExtractor.extract(document, index)
				if snapshot.case_id != document.case_id or snapshot.frame_index != index or snapshot.trace_type != trace_type:
					failures.append("%s frame %d extracted wrong identity" % [document.case_id, index])
				if entry == cases[0] and index == 0:
					_check_first_snapshot(snapshot, trace_type, failures)
	return failures


func _check_first_snapshot(snapshot: Dictionary, trace_type: String, failures: Array) -> void:
	if str(snapshot.get("state_hash", "")).is_empty():
		failures.append("%s snapshot missing state hash" % trace_type)
	if trace_type == "endgame" and snapshot.get("particles", []).is_empty():
		failures.append("endgame snapshot missing particles")
	if trace_type == "gameplay" and snapshot.get("active_cells", []).is_empty():
		failures.append("gameplay snapshot missing active cells")
	if trace_type == "topology" and snapshot.get("probe_markers", []).is_empty():
		failures.append("topology snapshot missing probe markers")
