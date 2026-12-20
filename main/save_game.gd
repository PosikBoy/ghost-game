class_name SaveGame
extends RefCounted

var recovered: bool = false
var requires_update := false
var offline_gain := 0.0
var saved_at_ms: int = 0
var _path: String


func _init(path: String = "user://progress.json") -> void:
	_path = path


func save(state: GameState, unix_ms: int) -> bool:
	var previous := _select_save()
	if previous.is_empty() and _has_progress():
		return false
	return _write(state, maxi(unix_ms, int(previous.get("saved_at_ms", 0))), previous)


func load_into(state: GameState, unix_ms: int) -> bool:
	offline_gain = 0.0
	var data := _select_save()
	if data.is_empty():
		return not _has_progress()
	var restored := GameState.new()
	if not restored.restore(data):
		return false
	var timestamp := int(data["saved_at_ms"])
	saved_at_ms = timestamp
	var clock := GameClock.new()
	clock.pause(timestamp)
	var before := restored.fear
	restored.advance(clock.resume(unix_ms))
	var answered := restored.flour.answer_biscuit()
	# Commit even on an immediate restart, before exposing the answer or offline rewards.
	if answered or recovered or unix_ms > timestamp:
		if not _write(restored, maxi(timestamp, unix_ms), data):
			return false
	if not state.restore(restored.snapshot()):
		return false
	offline_gain = snappedf(state.fear - before, 0.0001)
	return true


func _has_progress() -> bool:
	return FileAccess.file_exists(_path) or FileAccess.file_exists(_path + ".bak")


func _select_save() -> Dictionary:
	recovered = false
	requires_update = false
	for path in [_path, _path + ".bak"]:
		if not FileAccess.file_exists(path):
			continue
		var json := JSON.new()
		if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
			continue
		var data: Dictionary = json.data
		var version: Variant = data.get("version")
		if typeof(version) in [TYPE_INT, TYPE_FLOAT] and version > GameState.SAVE_VERSION:
			# A newer client owns this slot, even if a readable old backup exists.
			requires_update = true
			return {}
		var timestamp: Variant = data.get("saved_at_ms")
		if typeof(timestamp) not in [TYPE_INT, TYPE_FLOAT]:
			continue
		if (
			not is_finite(timestamp)
			or timestamp < 0
			or timestamp > 1e14
			or timestamp != int(timestamp)
		):
			continue
		if GameState.new().restore(data):
			recovered = path != _path
			return data
	return {}


func _write(state: GameState, unix_ms: int, previous: Dictionary) -> bool:
	var data := state.snapshot()
	data["saved_at_ms"] = unix_ms
	if not _store_temp(_path, data):
		return false
	if not previous.is_empty() and not recovered:
		var backup := _path + ".bak"
		if not _store_temp(backup, previous):
			return false
		if DirAccess.rename_absolute(backup + ".tmp", backup) != OK:
			return false
	if DirAccess.rename_absolute(_path + ".tmp", _path) != OK:
		return false
	saved_at_ms = unix_ms
	return true


func _store_temp(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		return false
	var written := file.store_string(JSON.stringify(data, "", true, true))
	file.flush()
	var ok := written and file.get_error() == OK
	file.close()
	return ok
