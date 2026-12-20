class_name FlourTrail
extends RefCounted

const PLACES := ["bowl", "wall"]
const MAX_PRINTS := 3

var place := ""
var prints := 0
var biscuit := ""


func choose(id: String) -> bool:
	if not biscuit.is_empty() or id == place or id not in PLACES:
		return false
	place = id
	prints = 0
	return true


func blink(count: int) -> bool:
	if place.is_empty() or count <= 0 or prints >= MAX_PRINTS:
		return false
	prints += mini(count, MAX_PRINTS - prints)
	return true


func leave_biscuit() -> bool:
	if prints != MAX_PRINTS or not biscuit.is_empty():
		return false
	biscuit = "waiting"
	return true


func take_biscuit() -> bool:
	if biscuit != "waiting":
		return false
	biscuit = ""
	return true


func answer_biscuit() -> bool:
	if biscuit != "waiting":
		return false
	biscuit = "answered"
	return true


func again() -> bool:
	if biscuit != "answered":
		return false
	place = ""
	prints = 0
	biscuit = ""
	return true


func snapshot() -> Dictionary:
	var data := {"place": place, "prints": prints}
	if not biscuit.is_empty():
		data["biscuit"] = biscuit
	return data


func valid_snapshot(data: Variant, available: bool) -> bool:
	if not data is Dictionary:
		return false
	var id: Variant = data.get("place")
	var count: Variant = data.get("prints")
	if typeof(id) != TYPE_STRING or typeof(count) not in [TYPE_INT, TYPE_FLOAT]:
		return false
	if not is_finite(count) or count < 0 or count > MAX_PRINTS or int(count) != count:
		return false
	var status: Variant = data.get("biscuit", "")
	if typeof(status) != TYPE_STRING or status not in ["", "waiting", "answered"]:
		return false
	if status != "" and count != MAX_PRINTS:
		return false
	return count == 0 if id == "" else available and id in PLACES


func apply_snapshot(data: Dictionary) -> void:
	place = data.get("place", "")
	prints = int(data.get("prints", 0))
	biscuit = data.get("biscuit", "")
