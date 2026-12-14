extends RefCounted
## Three local farm slots and preferences. Each file has one prior generation.
## Reads are on demand. The caller validates farm rules before adopting a save.

const SLOT_LIMIT := 16 * 1024 * 1024
const SETTINGS_LIMIT := 256 * 1024
const SAFE_INT := 9007199254740991
const SETTINGS := "preferences.json"

var last_error := ""
var _root := "user://"


func _slot(slot: int) -> String:
	last_error = ""
	if slot < 1 or slot > 3:
		last_error = "请选择存档栏 1 至 3"
		return ""
	return _root.path_join("farm-%d.json" % slot)


## An empty slot stays empty after erase, even when its backup still exists.
## If a primary file exists but is damaged, try the backup and flag recovery.
func read(slot: int, backup: bool = false) -> Dictionary:
	var path := _slot(slot)
	if path.is_empty():
		return {}
	if backup:
		return _load_one(path + ".bak", SLOT_LIMIT)
	return _load_or_recover(path, SLOT_LIMIT)


func modified(slot: int) -> int:
	var path := _slot(slot)
	if path.is_empty() or not FileAccess.file_exists(path):
		return 0
	return FileAccess.get_modified_time(path)


func write(slot: int, data: Dictionary) -> bool:
	var path := _slot(slot)
	if path.is_empty():
		return false
	if data.is_empty():
		return _fail("不能保存空白进度")
	return _save(path, data, SLOT_LIMIT)


func duplicate_slot(source: int, target: int) -> bool:
	if source == target:
		return _fail("请另选一个存档栏")
	var data := read(source)
	if data.is_empty():
		if last_error.is_empty():
			last_error = "原存档栏为空"
		return false
	if not write(target, data):return false
	write_notes(target,read_notes(source))
	return true


func erase(slot: int) -> bool:
	var path := _slot(slot)
	if path.is_empty():
		return false
	if not FileAccess.file_exists(path):
		return _fail("存档栏为空")
	var backup := path + ".bak"
	# A damaged primary must never displace a good backup.
	if _load_one(path, SLOT_LIMIT).is_empty() and not _load_one(backup, SLOT_LIMIT).is_empty():
		if DirAccess.remove_absolute(path) != OK:
			return _fail("无法清空存档栏")
	elif DirAccess.rename_absolute(path, backup) != OK:
		return _fail("无法保留备份，未清空存档栏")
	last_error = ""
	return true


func settings() -> Dictionary:
	return _load_or_recover(_root.path_join(SETTINGS), SETTINGS_LIMIT)


func save_settings(config: Dictionary) -> bool:
	return _save(_root.path_join(SETTINGS), config, SETTINGS_LIMIT)


func _fail(message: String) -> bool:
	last_error = message
	return false


# Godot otherwise stringifies unsupported values such as engine objects and
# vectors. Reject them before rotating a good file out of the primary slot.
func _json_value(value: Variant, depth: int = 0) -> bool:
	if depth > 64:
		return false
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_STRING, TYPE_STRING_NAME:
			return true
		TYPE_INT:
			return value >= -SAFE_INT and value <= SAFE_INT
		TYPE_FLOAT:
			return is_finite(value)
		TYPE_DICTIONARY:
			for key in value:
				# Dot assignment creates StringName keys, which JSON writes as strings.
				if not (key is String or key is StringName) or not _json_value(value[key], depth + 1):
					return false
			return true
		TYPE_ARRAY:
			for element in value:
				if not _json_value(element, depth + 1):
					return false
			return true
	return false


func _load_one(path: String, limit: int) -> Dictionary:
	last_error = ""
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		last_error = "无法打开本地文件"
		return {}
	var size := file.get_length()
	if size <= 0 or size > limit:
		last_error = "本地文件为空或超过大小限制"
		return {}
	var raw := file.get_buffer(size)
	file.close()
	if raw.size() != size:
		last_error = "未能完整读取本地文件"
		return {}
	var parsed := JSON.new()
	var text := raw.get_string_from_utf8()
	if text.to_utf8_buffer() != raw or parsed.parse(text) != OK or not parsed.data is Dictionary:
		last_error = "本地文件格式有误"
		return {}
	var result: Dictionary = parsed.data
	if (limit == SLOT_LIMIT and result.is_empty()) or not _json_value(result):
		last_error = "本地数据无效"
		return {}
	return result


func _load_or_recover(path: String, limit: int) -> Dictionary:
	var data := _load_one(path, limit)
	if last_error.is_empty():
		return data
	var reason := last_error
	data = _load_one(path + ".bak", limit)
	last_error = reason if data.is_empty() else "主文件损坏，已读取上一次备份"
	return data


func _save(path: String, data: Dictionary, limit: int) -> bool:
	last_error = ""
	if not _json_value(data):
		return _fail("本地数据包含不支持的值")
	# Keep inventory order for conveyors and full float precision for timers.
	var raw := JSON.stringify(data, "", false, true).to_utf8_buffer()
	if raw.size() > limit:
		return _fail("本地数据超过大小限制")
	var staged := path + ".tmp"
	if not _stage(staged, raw):
		return false

	# Publish a verified copy of the old file first. The primary stays in
	# place until the final same-directory rename, including on write errors.
	if FileAccess.file_exists(path):
		_load_one(path, limit)
		if last_error.is_empty():
			var backup := path + ".bak"
			var previous := FileAccess.get_file_as_bytes(path)
			if previous.is_empty() or not _stage(backup + ".tmp", previous) or not _publish(backup):
				DirAccess.remove_absolute(staged)
				return _fail("无法更新备份，原文件已保留")
		# Repairing a broken primary keeps the last known readable backup.
		last_error = ""
	return _publish(path)


func _stage(temp: String, bytes: PackedByteArray) -> bool:
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return _fail("无法创建临时文件，请检查可用空间")
	file.store_buffer(bytes)
	file.flush()
	var ok := file.get_error() == OK and file.get_length() == bytes.size()
	file.close()
	if not ok or FileAccess.get_file_as_bytes(temp) != bytes:
		DirAccess.remove_absolute(temp)
		return _fail("写入未完成，原文件已保留")
	return true


func _publish(path: String) -> bool:
	var temp := path + ".tmp"
	if DirAccess.rename_absolute(temp, path) != OK:
		DirAccess.remove_absolute(temp)
		return _fail("无法替换本地文件")
	return true


func read_notes(slot: int) -> Dictionary:
	return _load_or_recover(_root.path_join("lessons-%d.json" % slot), SETTINGS_LIMIT)


func write_notes(slot: int, data: Dictionary) -> bool:
	return _save(_root.path_join("lessons-%d.json" % slot), data, SETTINGS_LIMIT)
