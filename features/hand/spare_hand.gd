class_name SpareHand
extends RefCounted

const LIMIT := 12

var installed := ""
var selected := "whisk"
var _steps: Dictionary[String, int] = {"whisk": 0, "tongs": 0}


func steps(tool: String) -> int:
	return _steps.get(tool, 0)


func can_build(tool: String) -> bool:
	return _steps.has(tool) and _steps[tool] < LIMIT


func build(tool: String, impulses: int) -> int:
	if impulses <= 0 or not can_build(tool):
		return 0
	var accepted := mini(impulses, LIMIT - _steps[tool])
	_steps[tool] += accepted
	if installed.is_empty() and _steps[tool] == LIMIT:
		installed = tool
	return accepted


func install(tool: String) -> bool:
	if tool == installed or steps(tool) != LIMIT:
		return false
	installed = tool
	return true


func snapshot() -> Dictionary:
	return {
		"whisk": steps("whisk"),
		"tongs": steps("tongs"),
		"installed": installed,
		"selected": selected
	}


func valid_snapshot(data: Variant, available: bool) -> bool:
	if not data is Dictionary:
		return false
	var pattern: Variant = data.get("selected", "whisk")
	var choice: Variant = data.get("installed")
	if typeof(choice) != TYPE_STRING or typeof(pattern) != TYPE_STRING or not _steps.has(pattern):
		return false
	var complete := false
	for tool in _steps:
		var count: Variant = data.get(tool)
		if typeof(count) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(count):
			return false
		if count < 0 or count > LIMIT or int(count) != count or (not available and count > 0):
			return false
		if count == LIMIT:
			complete = true
	if complete:
		return _steps.has(choice) and data[choice] == LIMIT
	return choice == ""


func apply_snapshot(data: Dictionary) -> void:
	for tool in _steps:
		_steps[tool] = int(data.get(tool, 0))
	installed = data.get("installed", "")
	selected = data.get("selected", "whisk")
