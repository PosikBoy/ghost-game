class_name DoorPair
extends RefCounted

# Each scene has two paths in source order: light, then radio.
const ROUTES := {
	"slippers": [["relay"], ["spoon"]],
	"lawyer": [["photo", "spoon"], ["indicator", "relay"]],
}

var first: String:
	get:
		return "" if _seen.is_empty() else _seen[0]

var _rows: Array[Array] = [[], []]
var _seen := PackedStringArray()


func seen(id: String) -> bool:
	return id in _seen


func row(index: int) -> PackedStringArray:
	return PackedStringArray(_rows[index]) if index in [0, 1] else PackedStringArray()


func can_add(index: int, id: String) -> bool:
	if index not in [0, 1]:
		return false
	var candidate := _rows.duplicate(true)
	candidate[index].append(id)
	return _can_finish(candidate)


# Both prefixes must still fit the same scene, even when the second row is filled first.
func _can_finish(rows: Array) -> bool:
	for paths: Array in ROUTES.values():
		if (
			rows[0] == paths[0].slice(0, rows[0].size())
			and rows[1] == paths[1].slice(0, rows[1].size())
		):
			return true
	return false


func add(index: int, id: String) -> bool:
	if not can_add(index, id):
		return false
	_rows[index].append(id)
	return true


func undo(index: int) -> void:
	if index in [0, 1]:
		_rows[index].pop_back()


func clear() -> void:
	for path in _rows:
		path.clear()


func preview() -> String:
	for id: String in ROUTES:
		if _rows == ROUTES[id]:
			return id
	return ""


func submit() -> String:
	var id := preview()
	if not id.is_empty():
		if not seen(id):
			_seen.append(id)
		clear()
	return id


func snapshot() -> Dictionary:
	return {"rows": _rows.duplicate(true), "seen": Array(_seen)}


func valid_snapshot(data: Variant, available: bool) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	var rows: Variant = data.get("rows")
	var history: Variant = data.get("seen")
	if not rows is Array or rows.size() != 2 or not _valid_history(history):
		return false
	if not available and (rows != [[], []] or not history.is_empty()):
		return false
	for path: Variant in rows:
		if not path is Array or path.size() > 2:
			return false
	return _can_finish(rows)


func _valid_history(history: Variant) -> bool:
	if not history is Array or history.size() > ROUTES.size():
		return false
	for id: Variant in history:
		if typeof(id) != TYPE_STRING or id not in ROUTES or history.count(id) > 1:
			return false
	return true


func apply_snapshot(data: Dictionary) -> void:
	_rows.assign(data.get("rows", [[], []]).duplicate(true))
	_seen = PackedStringArray(data.get("seen", []))
