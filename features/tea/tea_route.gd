class_name TeaRoute
extends RefCounted

enum Stage { CALL, QUIET, INVITE, VISIT }

const ITEMS := [["photo", "spoon"], ["relay", "photo", "mic"], ["relay", "photo", "spoon"], []]
const INPUT := {"photo": "light", "spoon": "radio", "relay": "light", "mic": "knock"}
const OUTPUT := {"photo": "radio", "spoon": "knock", "relay": "knock", "mic": "radio"}

var stage: int = Stage.CALL
var draft := PackedStringArray()
var mistakes := 0
var rejected := ""
var destination := ""
var rehearsal := false
var introduced := false


func begin_call() -> bool:
	if introduced or stage != Stage.CALL or not draft.is_empty() or mistakes > 0:
		return false
	introduced = true
	return true


func status_key() -> String:
	if stage == Stage.VISIT:
		return "tea.visit." + destination
	return ["tea.call", "tea.quiet", "tea.invite"][stage]


func signal_id() -> String:
	return "light" if draft.is_empty() else OUTPUT[draft[-1]]


func target() -> String:
	return "radio" if stage == Stage.QUIET else "knock"


func noisy() -> bool:
	return stage == Stage.QUIET and "relay" in draft


func can_submit() -> bool:
	return stage != Stage.VISIT and signal_id() == target() and not noisy()


func preview() -> String:
	if stage == Stage.INVITE and can_submit():
		return "workshop" if draft[-1] == "relay" else "kitchen"
	return ""


func choose(id: String) -> bool:
	if id not in ITEMS[stage] or id in draft:
		return false
	if INPUT[id] != signal_id():
		rejected = id
		_mistake()
		return false
	draft.append(id)
	rejected = ""
	if noisy() and signal_id() == target():
		_mistake()
	return true


func _mistake() -> void:
	mistakes = mini(2, mistakes + 1)


func undo() -> void:
	rejected = ""
	if not draft.is_empty():
		draft.remove_at(draft.size() - 1)


func clear() -> void:
	rejected = ""
	draft.clear()


func hint() -> String:
	if mistakes < 2 or stage == Stage.VISIT or can_submit():
		return ""
	if noisy():
		return "clear"
	return "photo" if draft.is_empty() else "spoon"


func reveal() -> void:
	if stage == Stage.VISIT:
		return
	clear()
	if stage == Stage.INVITE:
		choose("relay")
	else:
		choose("photo")
		if stage == Stage.CALL:
			choose("spoon")


func submit() -> bool:
	if not can_submit():
		return false
	destination = preview()
	stage += 1
	mistakes = 0
	clear()
	return true


# A journal replay uses an independent draft and never replaces the first destination.
func replay() -> TeaRoute:
	var trial := TeaRoute.new()
	trial.stage = Stage.INVITE
	trial.rehearsal = true
	return trial


func snapshot() -> Dictionary:
	return {
		"stage": stage,
		"introduced": introduced,
		"draft": Array(draft),
		"mistakes": mistakes,
		"rejected": rejected,
		"destination": destination,
	}


func valid_snapshot(data: Variant, available: bool) -> bool:
	if not data is Dictionary:
		return false
	var seen: Variant = data.get("introduced", false)
	if typeof(seen) != TYPE_BOOL or (seen and not available):
		return false
	var step: Variant = data.get("stage", 0)
	var errors: Variant = data.get("mistakes", 0)
	if not _integer_in_range(step, Stage.VISIT) or not _integer_in_range(errors, 2):
		return false
	var place: Variant = data.get("destination", "")
	if (
		typeof(place) != TYPE_STRING
		or place not in ["", "kitchen", "workshop"]
		or (step == Stage.VISIT) != (place != "")
		or (step == Stage.VISIT and errors != 0)
	):
		return false
	var signs: Variant = data.get("draft", [])
	if not signs is Array or signs.size() > ITEMS[int(step)].size():
		return false
	return _valid_path(int(step), signs, int(errors), data.get("rejected", ""), available)


func _valid_path(step: int, signs: Array, errors: int, failed: Variant, available: bool) -> bool:
	if typeof(failed) != TYPE_STRING:
		return false
	if not available:
		return step == 0 and signs.is_empty() and failed == "" and errors == 0
	var probe := TeaRoute.new()
	probe.stage = step
	for item: Variant in signs:
		if typeof(item) != TYPE_STRING or not probe.choose(item):
			return false
	if failed != "":
		if probe.choose(failed) or probe.rejected != failed:
			return false
	return errors >= probe.mistakes


func _integer_in_range(value: Variant, limit: int) -> bool:
	return (
		typeof(value) in [TYPE_INT, TYPE_FLOAT]
		and value >= 0
		and value <= limit
		and int(value) == value
	)


func apply_snapshot(data: Dictionary) -> void:
	stage = int(data.get("stage", 0))
	introduced = data.get("introduced", false)
	draft = PackedStringArray(data.get("draft", []))
	mistakes = int(data.get("mistakes", 0))
	rejected = data.get("rejected", "")
	destination = data.get("destination", "")
	rehearsal = false
