extends RefCounted

class_name TraceSnapshotExtractor


const Snapshot = preload("res://scripts/traces/snapshot_helpers.gd")


static func extract(document: TraceDocument, frame_index: int) -> Dictionary:
	var frame_total := document.frame_count()
	var snapshot := {
		"trace_type": document.trace_type,
		"case_id": document.case_id,
		"dimension": document.dimension,
		"frame_count": frame_total,
		"frame_index": 0,
		"state_hash": document.final.get("state_hash", ""),
		"board_shape": document.board_shape.duplicate(),
		"active_cells": [],
		"locked_cells": [],
		"probe_markers": [],
		"event_markers": [],
		"particles": [],
		"event_lines": [],
		"metadata_lines": [],
		"diagnostics_lines": [],
		"energy_lines": [],
		"trace_name": document.case_id,
		"entity_count": 0,
		"expected_frame_count": document.expected_frame_count,
		"frame_count_matches_metadata": document.expected_frame_count < 0 or document.expected_frame_count == frame_total,
		"entity_count_matches_metadata": true,
	}
	if frame_total == 0:
		snapshot["metadata_lines"] = ["No frames in trace."]
		return snapshot

	var clamped_index := clampi(frame_index, 0, frame_total - 1)
	var frame := document.frame_at(clamped_index)
	snapshot["frame_index"] = clamped_index
	snapshot["state_hash"] = str(frame.get("state_hash", document.final.get("state_hash", "")))

	match document.trace_type:
		"topology":
			TopologySnapshotExtractor.extract(document, frame, snapshot)
		"gameplay":
			GameplaySnapshotExtractor.extract(document, frame, snapshot)
		"endgame":
			EndgameSnapshotExtractor.extract(document, frame, snapshot)
		_:
			snapshot["metadata_lines"] = [
				"Unknown trace type: %s" % document.trace_type,
				"state_hash: %s" % snapshot.get("state_hash", ""),
			]
			snapshot["diagnostics_lines"] = [Snapshot.summary_of(frame)]
	snapshot["entity_count"] = (
		snapshot.get("active_cells", []).size()
		+ snapshot.get("locked_cells", []).size()
		+ snapshot.get("particles", []).size()
		+ snapshot.get("probe_markers", []).size()
		+ snapshot.get("event_markers", []).size()
	)
	snapshot["metadata_lines"].append("trace_name: %s" % snapshot.get("trace_name", ""))
	snapshot["metadata_lines"].append(
		"frame_count: %d expected %s match=%s" % [
			frame_total,
			"n/a" if document.expected_frame_count < 0 else str(document.expected_frame_count),
			str(snapshot.get("frame_count_matches_metadata", false)),
		]
	)
	snapshot["metadata_lines"].append("entity_count: %d" % int(snapshot.get("entity_count", 0)))
	return snapshot
