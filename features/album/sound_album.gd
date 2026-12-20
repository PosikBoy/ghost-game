class_name SoundAlbum
extends RefCounted

const IDS := ["cord", "tea", "slippers", "lawyer", "weekend"]

var found := PackedStringArray()
var _ring := PackedStringArray()


func inspect(id: String, available: PackedStringArray) -> bool:
	if id not in IDS or id not in available or id in found:
		return false
	found.append(id)
	return true


func complete() -> bool:
	return found.size() == IDS.size()


func install(pair: PackedStringArray) -> bool:
	if pair.size() != 2 or pair[0] == pair[1] or pair[0] not in found or pair[1] not in found:
		return false
	_ring = pair.duplicate()
	return true


func installed() -> PackedStringArray:
	return _ring.duplicate()


func reset() -> void:
	_ring.clear()


func snapshot() -> Dictionary:
	return {"found": Array(found), "ring": Array(_ring)}


func valid_snapshot(data: Variant, available: PackedStringArray) -> bool:
	if not data is Dictionary:
		return false
	var records: Variant = data.get("found", [])
	var pair: Variant = data.get("ring", [])
	if not records is Array or records.size() > IDS.size() or not pair is Array:
		return false
	var probe := SoundAlbum.new()
	for id: Variant in records:
		if typeof(id) != TYPE_STRING or not probe.inspect(id, available):
			return false
	if pair.is_empty():
		return true
	return (
		pair.size() == 2
		and typeof(pair[0]) == TYPE_STRING
		and typeof(pair[1]) == TYPE_STRING
		and probe.install(PackedStringArray(pair))
	)


func apply_snapshot(data: Dictionary) -> void:
	found = PackedStringArray(data.get("found", []))
	_ring = PackedStringArray(data.get("ring", []))
