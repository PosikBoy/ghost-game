class_name AlarmCase
extends RefCounted

const VERSIONS := ["relay", "indicator", "spoon"]

var version := ""
var solved := false
var hinted := false
var mistakes := 0


func scene_id() -> String:
	return "weekend" if solved else ""


func try_version(id: String) -> bool:
	if id not in VERSIONS:
		return false
	version = id
	hinted = false
	if id == "spoon":
		solved = true
		mistakes = 0
	elif not solved:
		mistakes = mini(2, mistakes + 1)
	return true


func hint() -> void:
	hinted = true


func snapshot() -> Dictionary:
	return {"version": version, "solved": solved, "hinted": hinted, "mistakes": mistakes}


func valid_snapshot(data: Variant, available: bool) -> bool:
	if not data is Dictionary:
		return false
	var id: Variant = data.get("version", "")
	var done: Variant = data.get("solved", false)
	var help: Variant = data.get("hinted", false)
	var errors: Variant = data.get("mistakes", 0)
	if typeof(id) != TYPE_STRING or (id != "" and id not in VERSIONS):
		return false
	if typeof(done) != TYPE_BOOL or typeof(help) != TYPE_BOOL:
		return false
	if (
		typeof(errors) not in [TYPE_INT, TYPE_FLOAT]
		or not (0 <= errors and errors <= 2 and int(errors) == errors)
	):
		return false
	if id == "":
		return not done and errors == 0 and (available or not help)
	return available and (errors == 0 if done else id != "spoon" and errors > 0)


func apply_snapshot(data: Dictionary) -> void:
	version = data.get("version", "")
	solved = data.get("solved", false)
	hinted = data.get("hinted", false)
	mistakes = int(data.get("mistakes", 0))
