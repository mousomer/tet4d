extends RefCounted

const Policy = preload("res://scripts/history/history_policy.gd")
static var policy: Dictionary = Policy.settings.recording
const Store = preload("res://scripts/history/player_store.gd")
const Safe = preload("res://scripts/persistence/persistent_file_replacement.gd")
static var period: int = policy.window_ms
enum Stat { ATTEMPTS, REJECTED, REVERSALS, REPEATS, INTERVALS, SUM_MS, SUM_MS2 }
signal completed(player: String, path: String)
signal failed
var error := ""
var store
var doc := {}
var elapsed := 0
var last_tick := 0
var running := false
var revision := -1
var spawn := 0
var previous := -1
var accepted := ""
var accepted_at := 0
var previous_action := ""
var help_window := {}
var last_score := 0
var last_level := 1
# Records of games set aside by a change of dimension, by mode.
const PARKED_FIELDS := ["doc", "elapsed", "revision", "last_score", "last_level"]
var _parked := {}


func _init(model) -> void:
	store = model
	store.changing.connect(_changing)


func _changing(_owner: Dictionary, discard: bool) -> void:
	if discard:
		doc.clear()
		_parked.clear()
	else:
		finish_all("switch")


func begin(kind: String, config: Dictionary, snapshot: Dictionary) -> void:
	finish("restart")
	if not store.current().get("record",false):
		return
	elapsed = 0
	revision = -1
	last_tick = Time.get_ticks_msec()
	running = true
	help_window = {}
	last_score = int(snapshot.get("score",0))
	last_level = int(snapshot.get("speed_level",1))
	doc = {"schema":6,"kind":kind,"player_id":store.active,"record_id":Store.uuid(),
		"started":Time.get_datetime_string_from_system(true)+"Z","build":str(ProjectSettings.get_setting("application/config/version","dev")),
		"config":config,"active_ms":0,"windows":[]}
	if kind == "play":
		doc.merge({"locks":0,"score":last_score,"start_score":last_score,"layers":0,"clears":{},"max_level":int(snapshot.get("speed_level",1)),"occupied":null})
	interrupt()


# Sets the current record aside; no time passes in it until it is resumed.
func park(key: String) -> void:
	if doc.is_empty():
		return
	_parked[key] = _take()


func is_parked(key: String) -> bool:
	return _parked.has(key)


func resume(key: String) -> void:
	finish("switch")
	if not _parked.has(key):
		return
	_load(_parked[key])
	_parked.erase(key)
	last_tick = Time.get_ticks_msec()
	running = true
	help_window = {}
	interrupt()


func finish_all(reason: String) -> void:
	finish(reason)
	finish_parked(reason)


# Ends one parked record, or all of them, leaving the current one alone.
func finish_parked(reason: String, only: String = "") -> void:
	for key in _parked.keys():
		if not only.is_empty() and key != only:
			continue
		var current := _take()
		_load(_parked[key])
		_parked.erase(key)
		finish(reason)
		_load(current)


func _take() -> Dictionary:
	var state := {}
	for field in PARKED_FIELDS:
		state[field] = get(field)
	doc = {}
	return state


func _load(state: Dictionary) -> void:
	for field in PARKED_FIELDS:
		set(field, state[field])


func interrupt() -> void:
	previous = -1
	previous_action = ""
	accepted = ""
	spawn = elapsed


func window(terminal := false) -> Dictionary:
	var index := maxi(0,elapsed - int(terminal)) / period
	while doc.windows.size() <= index:
		var start: int = doc.windows.size() * period
		var row := {"start_ms":start,"duration_ms":0,"complete":true,"help_ms":0,"help_count":0,
			"actions":{},"pairs":{},"planning":[0,0,0],"travel":{},"changes":[]}
		if doc.kind == "play":
			row.merge({"locks":0,"layers":0,"score_delta":0,"occupied":doc.occupied,"peak":null,"level":last_level,"start_level":last_level})
		doc.windows.append(row)
	return doc.windows[index]


func advance(ms: int) -> void:
	if doc.is_empty() or ms <= 0:
		return
	var remaining := ms
	while remaining > 0:
		var w := window()
		var step := mini(remaining,period - elapsed % period)
		w.duration_ms += step
		elapsed += step
		remaining -= step


func tick(active: bool, help: bool = false, now: int = Time.get_ticks_msec()) -> void:
	if doc.is_empty():
		return
	var delta := maxi(0,now-last_tick)
	last_tick = now
	if not help_window.is_empty():
		help_window.help_ms += delta
	elif running:
		advance(delta)
	if help and help_window.is_empty():
		help_window = window()
		help_window.help_count += 1
	elif not help:
		help_window = {}
	if running and (not active or help):
		interrupt()
	running = active and not help


static func family(action: String) -> String:
	if action.begins_with("move"): return "move"
	if action.begins_with("rotate"): return "w" if "w" in action.trim_prefix("rotate").trim_suffix("_cw").trim_suffix("_ccw") else "rotate"
	if action.begins_with("camera"): return "camera"
	if "drop" in action: return "drop"
	if "hold" in action: return "hold"
	return "other"


static func inverse(a: String, b: String) -> bool:
	for pair in [["_left","_right"],["_pos","_neg"],["_cw","_ccw"],["_up","_down"]]:
		for i in 2:
			if a.ends_with(pair[i]) and a.trim_suffix(pair[i])+pair[1-i] == b:
				return true
	return false


func travel(method: String, amount: float) -> void:
	if not doc.is_empty() and running:
		var totals: Dictionary = window().travel
		totals[method] = totals.get(method,0.0)+absf(amount)


func action(name: String, ok := true, terminal := false, automatic := false) -> void:
	if doc.is_empty() or not running or name == "":
		return
	var w := window(terminal)
	var key := ("auto_" if automatic else "") + name
	var row: Array = w.actions.get(key,[0,0,0,0,0,0,0])
	w.actions[key] = row
	row[Stat.ATTEMPTS] += 1
	row[Stat.REJECTED] += int(not ok)
	if automatic:
		return
	if previous < 0:
		var ms := elapsed-spawn
		w.planning[0] += 1
		w.planning[1] += ms
		w.planning[2] += ms*ms
	else:
		var ms := elapsed-previous
		row[Stat.REPEATS] += int(previous_action == name)
		row[Stat.INTERVALS] += 1
		row[Stat.SUM_MS] += ms
		row[Stat.SUM_MS2] += ms*ms
	previous = elapsed
	previous_action = name
	if ok:
		if accepted != "":
			row[Stat.REVERSALS] += int(elapsed-accepted_at <= policy.reversal_ms and inverse(accepted,name))
			var pair := family(accepted)+"/"+family(name)
			w.pairs[pair] = w.pairs.get(pair,0)+1
		accepted = name
		accepted_at = elapsed


func observe(command: String, origin: String, receipt: Dictionary, snapshot: Dictionary, terminal: bool) -> void:
	if doc.is_empty() or doc.kind != "play":
		return
	var w := window(terminal)
	if not receipt.has("revision") or not receipt.has("outcome"):
		w.complete = false
		return
	var rev := int(receipt.revision)
	if rev <= revision:
		return
	if revision >= 0 and rev != revision+1:
		w.complete = false
	revision = rev
	if command != "tick":
		action(command,receipt.outcome == "accepted",terminal,origin == "repeat")
	if receipt.get("lock",{}).get("completed",false):
		w.locks += 1
		doc.locks += 1
		var count: int = receipt.get("completion",{}).get("layers",[]).size()
		if count > 0:
			w.layers += count
			doc.layers += count
			doc.clears[str(count)] = doc.clears.get(str(count),0)+1
		interrupt()
	if snapshot.has("score"):
		doc.score = int(snapshot.score)
		w.score_delta += doc.score-last_score
		last_score = doc.score
	else:
		w.complete = false
	if snapshot.has("locked_cells"):
		doc.occupied = snapshot.locked_cells.size()
		w.occupied = doc.occupied
	w.level = int(snapshot.get("speed_level",w.level))
	if w.level != last_level:
		w.changes.append([elapsed,"level",w.level])
		last_level = w.level
	doc.max_level = maxi(doc.max_level,w.level)
	if terminal:
		finish("top_out")


func finish(reason: String) -> void:
	if doc.is_empty():
		return
	var saved := doc
	doc = {}
	if elapsed == 0:
		return
	saved.active_ms = elapsed
	saved.end = reason
	if saved.kind != "play": saved.completed = reason == "completed"
	if saved.windows.back().duration_ms == 0:
		saved.windows.pop_back()
	var player: String = saved.player_id
	var folder: String = store.root.path_join(saved.player_id)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(folder))
	var short_game: bool = saved.kind == "play" and saved.locks < policy.minimum_locks
	var path := folder.path_join(saved.record_id+".json")
	if short_game:
		var day := Time.get_date_string_from_system(true)
		path = folder.path_join(Store.DAILY_PREFIX+day+".json")
		var totals = {"day":day,"revision":0,"count":0,"active_ms":0}
		var source := Safe.readable_path(path)
		if FileAccess.file_exists(source):
			var stored = JSON.parse_string(FileAccess.get_file_as_string(source))
			if stored is Dictionary and stored.has_all(["count","revision","active_ms","day"]):
				totals = stored
			# Keep the damaged file for repair and count the rest of the day.
			elif DirAccess.rename_absolute(ProjectSettings.globalize_path(source),ProjectSettings.globalize_path(path+Store.DAMAGED_SUFFIX)) != OK:
				error = "Unable to load short totals."
				failed.emit()
				return
		totals.count = int(totals.count)+1
		totals.revision = int(totals.revision)+1
		totals.active_ms = int(totals.active_ms)+elapsed
		saved = totals
	if Safe.write_text(path,JSON.stringify(saved),short_game).ok:
		error = ""
		completed.emit(player,path)
	else:
		error = "Unable to save completed history."
		failed.emit()
