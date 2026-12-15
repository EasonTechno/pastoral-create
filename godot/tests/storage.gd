extends SceneTree
## Run with --headless --script res://tests/storage.gd. Uses a disposable
## user:// subdirectory so real slots and preferences are never touched.

const Store := preload("res://src/storage.gd")
const Farm := preload("res://src/farm.gd")
const Story := preload("res://src/story.gd")
var store := Store.new()
var checks := 0
var failures := 0


func _initialize() -> void:
	var directory := "user://storage-test-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if DirAccess.make_dir_absolute(directory) != OK:
		push_error("Cannot create test directory")
		quit(1)
		return
	store._root = directory
	var tests: Array[Callable] = [
		_empty, _round_trip, _copy_and_erase, _interruption, _corrupt_files,
		_reject_bad_values, _preferences, _farm_resume,
	]
	for test in tests:
		var before := failures
		if test.call() != true:
			failures += 1
		print("PASS " if failures == before else "FAIL ", test.get_method())
	for file in DirAccess.get_files_at(directory):
		DirAccess.remove_absolute(directory.path_join(file))
	_check(DirAccess.remove_absolute(directory) == OK, "Remove test directory")
	print("Storage: %d tests, %d checks, %d failures" % [tests.size(), checks, failures])
	quit(1 if failures else 0)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error("%s (%s)" % [label, store.last_error])


func _put(path: String, content: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(content)
	file.close()


func _sample(day: int) -> Dictionary:
	return {
		"v": 3, "day": day, "player": {"x": -8.594736574, "z": 1.0},
		"machines": {"-3,4": {"input": {"wood": 4, "coal": 1}, "progress": 1.0 / 7.0}},
		"notes": ["星穗谷", true, null], "custom": {"music": false},
	}


func _empty() -> bool:
	for slot in [1, 2, 3]:
		_check(store.read(slot).is_empty() and store.last_error.is_empty(), "Unused slot")
		_check(store.read(slot, true).is_empty(), "No backup")
		_check(store.modified(slot) == 0, "No timestamp")
	for slot in [-1, 0, 4]:
		_check(not store.write(slot, _sample(1)) and not store.last_error.is_empty(), "Slot bounds")
		_check(store.read(slot).is_empty() and not store.last_error.is_empty(), "Invalid read")
		_check(not store.erase(slot), "Invalid erase")
	_check(not store.duplicate_slot(1, 2), "No empty copies")
	_check(not store.write(1, {}), "No empty saves")
	return true


func _round_trip() -> bool:
	_check(store.write(1, _sample(1)), "First save")
	var first := store.read(1)
	_check(first.get("v") == 3 and first.notes == ["星穗谷", true, null], "Nested Unicode and null")
	var machine: Dictionary = first.machines["-3,4"]
	_check(machine.input.keys() == ["wood", "coal"], "Preserve inventory order")
	_check(absf(machine.progress - 1.0 / 7.0) < 1e-14, "Preserve progress precision")
	_check(store.read(1, true).is_empty(), "No backup before overwrite")
	_check(absi(store.modified(1) - int(Time.get_unix_time_from_system())) <= 3, "Unix timestamp")
	_check(store.write(1, _sample(2)), "Second save")
	_check(store.write(1, _sample(3)), "Third save")
	_check(store.read(1).get("day") == 3 and store.read(1, true).get("day") == 2, "Rotate once")
	_check(DirAccess.get_files_at(store._root).size() == 2, "One backup, no temporary files")
	return true


func _copy_and_erase() -> bool:
	_check(not store.duplicate_slot(1, 1), "Reject same slot")
	_check(not store.duplicate_slot(1, 4), "Reject unknown target")
	_check(store.write(2, _sample(15)), "Seed target")
	_check(store.duplicate_slot(1, 2), "Copy farm")
	_check(store.read(2).get("day") == 3 and store.read(2, true).get("day") == 15, "Backup target")
	_check(store.erase(2), "Move to backup")
	_check(store.read(2).is_empty() and store.modified(2) == 0, "Erasure survives reload")
	_check(not store.erase(2), "Second erase cannot delete backup")
	var backup := store.read(2, true)
	_check(backup.get("day") == 3 and store.write(2, backup), "Restore deleted slot")
	_check(store.read(2).get("day") == 3 and store.read(1).get("day") == 3, "Independent slots")
	return true


func _interruption() -> bool:
	var path := store._slot(1)
	_put(path + ".tmp", "{")
	_put(path + ".bak.tmp", "partial")
	_check(store.read(1).get("day") == 3 and store.read(1, true).get("day") == 2, "Ignore debris")
	_check(store.write(1, _sample(4)), "Replace stale staging files")
	_check(not FileAccess.file_exists(path + ".tmp"), "Publish primary")
	_check(not FileAccess.file_exists(path + ".bak.tmp"), "Publish backup")
	for suffix in [".tmp", ".bak.tmp"]:
		var blocked: String = path + suffix
		_check(DirAccess.make_dir_absolute(blocked) == OK, "Block write path")
		_check(not store.write(1, _sample(99)) and not store.last_error.is_empty(), "Write fails safely")
		_check(DirAccess.remove_absolute(blocked) == OK, "Remove obstruction")
		_check(store.read(1).get("day") == 4 and store.read(1, true).get("day") == 3,
			"Keep both generations on failure")
	return true


func _corrupt_files() -> bool:
	var path := store._slot(1)
	for invalid in ["", "{", "[]", "null", "{}", "{\"day\":1e500}"]:
		_put(path, invalid)
		var recovered := store.read(1)
		_check(recovered.get("day") == 3 and not store.last_error.is_empty(), "Recover malformed file")
	_check(store.write(1, _sample(5)), "Repair damaged primary")
	_check(store.read(1, true).get("day") == 3, "Repair does not copy damaged data over backup")
	_put(path, "broken")
	_check(store.erase(1), "Erase corrupt primary")
	_check(store.read(1).is_empty() and store.read(1, true).get("day") == 3, "Keep readable backup")
	_put(path, "broken")
	_put(path + ".bak", "broken")
	_check(store.read(1).is_empty() and not store.last_error.is_empty(), "Report failed recovery")
	return true


func _reject_bad_values() -> bool:
	for invalid in [NAN, INF, Vector2(2, 5), {42: "number"}, 9007199254740992]:
		_check(not store.write(2, {"data": invalid}), "Reject non-JSON or unsafe value")
	var deep := {}
	var cursor := deep
	for i in 70:
		cursor.child = {}
		cursor = cursor.child
	_check(not store.write(2, deep), "Bound nesting")
	_check(store.read(2).get("day") == 3, "Keep previous file after rejected values")
	return true


func _preferences() -> bool:
	_check(store.settings().is_empty() and store.last_error.is_empty(), "Default settings")
	var prefs := {"music": true, "volume": 0.65, "locale": "简体中文"}
	_check(store.save_settings(prefs), "Save preferences")
	_check(store.settings().locale == "简体中文", "Read preferences")
	_check(store.save_settings({"music": false, "volume": 0.0}), "Update preferences")
	_check(not store.save_settings({"x": "a".repeat(Store.SETTINGS_LIMIT)}), "Bound file size")
	_check(store.settings().music == false, "Failed write keeps preferences")
	_put(store._root.path_join(Store.SETTINGS), "{")
	_check(store.settings().music == true and not store.last_error.is_empty(), "Recover preferences")
	_check(store.save_settings({}) and store.settings().is_empty(), "Reset preferences")
	return true


func _farm_resume() -> bool:
	var farm := Farm.new()
	var story := Story.new()
	farm.start()
	story.initialize(farm.s)
	farm.s.farm_name = "麦穗小屋"
	story.talk(farm.s, "qiao")
	farm.tick(17.4)
	_check(store.write(3, farm.s), "Save farm, machines and journal together")
	var other := Farm.new()
	other.s = store.read(3)
	_check(other.validate(other.s) and story.valid(other.s), "Validate resumed farm and story")
	_check(other.s.farm_name == farm.s.farm_name and other.s.story.people.qiao.visits == 1,
		"Preserve extra fields and character history")
	other.tick(42.6)
	_check(other.s.machines["5,-6"].output.get("iron") == 6, "Resume the starter line")
	return true
