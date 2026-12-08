extends RefCounted
const Helper = preload("res://tests/test_completion_popping.gd")
const Renderer = preload("res://scripts/rendering/trace_scene_renderer.gd")
func run() -> Array:
	var failures: Array = []
	var tree := Engine.get_main_loop() as SceneTree
	var renderer = Renderer.new()
	tree.root.add_child(renderer)
	renderer.set_process(false)
	var corpus: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/fixtures/av0/clear_receipts.json"))
	var helper = Helper.new()
	for case in corpus.cases:
		if case.expected.layers.is_empty(): continue
		var snapshot: Dictionary = helper._snapshot(helper._geometry(case))
		renderer.render_snapshot(snapshot)
		var nodes: Array = renderer._cell_root.get_children()
		var batches: Dictionary = renderer._board_batches.duplicate()
		renderer.render_snapshot(snapshot)
		if renderer._cell_root.get_children() != nodes: failures.append("warm snapshot rebuilt cells: " + case.id)
		if renderer._board_batches != batches: failures.append("warm snapshot rebuilt draw batches: " + case.id)
		for batch in batches.values():
			if batch.multimesh.visible_instance_count < 1: failures.append("occupied group lost its instances")
		for key in renderer._board_pool:
			var pool: Array = renderer._board_pool[key]
			var count: int = renderer._board_used.get(key, 0)
			if count == 0: continue
			var part_index := 0
			for part in pool[0].get_children():
				if not part is MeshInstance3D: continue
				var batch: MultiMeshInstance3D = renderer._board_batches[key + "/" + str(part_index)]
				part_index += 1
				for index in count:
					if DisplayServer.get_name() != "headless" and not batch.multimesh.get_instance_transform(index).is_equal_approx(pool[index].transform * part.transform):
						failures.append("GPU batch transform differs from exact cell transform")

		renderer.clear_presentation()
		if not renderer._board_pool.is_empty() or not renderer._board_batches.is_empty(): failures.append("clear leaked geometry pool")
	renderer.queue_free()
	await tree.process_frame
	print("Board geometry reuse failures: ", failures.size())
	return failures
