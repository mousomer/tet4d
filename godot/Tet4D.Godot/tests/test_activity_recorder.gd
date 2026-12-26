extends RefCounted

const Store = preload("res://scripts/history/player_store.gd")
const Recorder = preload("res://scripts/history/activity_recorder.gd")

func run() -> Array:
	var root := "user://test-" + Store.uuid()
	var store := Store.new(root)
	var r := Recorder.new(store)
	r.begin("play",{}, {})
	if not r.doc.is_empty(): return ["guest"]
	store.create("A")
	for duration in [119999,120000,120001,360001]:
		r.begin("play",{}, {})
		r.advance(duration)
		var expected := []
		for i in range(0,duration,120000):
			expected.append(mini(duration-i,120000))
		if r.doc.windows.map(func(w): return w.duration_ms) != expected: return ["boundary"]
		r.doc.clear()
	r.begin("play",{}, {})
	r.advance(800)
	r.action("move_left")
	r.advance(200)
	r.action("move_right")
	if r.window().planning != [1,800,640000] or r.window().actions.move_right.slice(4) != [1,200,40000]:
		return ["latency"]
	r.advance(118900)
	r.action("move_left")
	r.advance(200)
	r.action("move_right")
	if r.window().actions.move_right[2] != 1: return ["inverse"]
	var receipt := {"revision":1,"outcome":"accepted","lock":{"completed":true},"completion":{"layers":[1,2]}}
	for i in 2:
		r.observe("hard_drop","direct",receipt,{"score":2},false)
	if r.doc.locks != 1 or r.doc.layers != 2 or r.window().actions.hard_drop[0] != 1: return ["duplicate"]
	for i in range(2,11):
		receipt.revision = i
		r.observe("hard_drop","direct",receipt,{"score":2},false)
	var path := root.path_join(store.active).path_join(r.doc.record_id+".json")
	r.finish("restart")
	r.finish("quit")
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data.locks != 10 or data.windows[0].locks != 0: return ["qualification"]
	r.begin("play",{}, {})
	r.advance(40000)
	for i in 6:
		receipt.revision = i+1
		r.observe("tick","gravity",receipt,{"score":2},false)
	r.finish("quit")
	var short := root.path_join(store.active).path_join("short-"+Time.get_date_string_from_system(true)+".json")
	var totals = JSON.parse_string(FileAccess.get_file_as_string(short))
	if totals.count != 1 or totals.active_ms != 40000 or totals.size()!=4: return ["short"]
	# A save cut short on Windows leaves only the backup, and the day continues from it.
	DirAccess.rename_absolute(ProjectSettings.globalize_path(short),ProjectSettings.globalize_path(short+Store.Safe.BACKUP_SUFFIX))
	r.begin("play",{}, {})
	r.advance(1000)
	r.finish("quit")
	totals = JSON.parse_string(FileAccess.get_file_as_string(short))
	if totals.count != 2 or totals.revision != 2 or totals.active_ms != 41000: return ["short backup"]
	r.begin("play",{}, {})
	r.advance(600)
	store.edit({"record":false})
	if not r.doc.is_empty(): return ["opt out"]
	store.edit({"record":true})
	r.begin("play",{}, {})
	var origin := r.last_tick
	r.tick(false,true,origin+75000)
	r.tick(true,false,origin+82000)
	r.tick(false,false,origin+127000)
	if r.elapsed != 120000 or r.doc.windows.size() != 1 or r.doc.windows[0].help_ms != 7000:
		return ["help exposure"]
	r.doc.clear()
	for duration in [275000,90000,120000]:
		r.begin("play",{}, {})
		r.advance(duration)
		for i in 10:
			receipt.revision = i+1
			r.observe("tick","gravity",receipt,{"score":2},false)
		var filename := root.path_join(store.active).path_join(r.doc.record_id+".json")
		r.finish("quit")
		r.finish("restart")
		var result = JSON.parse_string(FileAccess.get_file_as_string(filename))
		if result.windows.size() != (3 if duration==275000 else 1) or not result.windows.back().actions.is_empty():
			return ["qualifying duration or gravity"]
	r.begin("play",{}, {})
	r.advance(40000)
	for i in 9:
		receipt.revision = i+1
		r.observe("tick","gravity",receipt,{"score":2},false)
	var old_id := store.active
	store.create("B")
	if not r.doc.is_empty() or JSON.parse_string(FileAccess.get_file_as_string(short)).count != 3:
		return ["profile switch threshold"]
	store.remove_current()
	store.select(old_id)
	store.remove_current()
	DirAccess.remove_absolute(root.path_join("profiles.json"))
	DirAccess.remove_absolute(root)
	return []
