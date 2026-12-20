class_name Switchboard
extends RefCounted

const CUSTOM := 3
const EDIT := 4

var current := 0
var active := 0
var won := false
var has_custom: bool:
	get:
		return not _example.is_empty()
var _return := 0
var _drafts := [
	SwitchRoutes.empty(),
	SwitchRoutes.empty(),
	SwitchRoutes.empty(),
	SwitchRoutes.empty(),
	SwitchRoutes.empty()
]
var _best := [[], [], [], []]
var _example := []
var _starts := []
var _inputs := SwitchRoutes.SIGNALS.duplicate()


func unlocked() -> bool:
	return not _best[0].is_empty() or not _best[1].is_empty() or not _best[2].is_empty()


func starts() -> Array:
	if current == EDIT:
		return _inputs.duplicate()
	return _starts.duplicate() if current == CUSTOM else SwitchRoutes.STARTS[current]


func goals() -> Array:
	if current == EDIT:
		return SwitchRoutes.outputs(_drafts[EDIT])
	return SwitchRoutes.outputs(_example) if current == CUSTOM else SwitchRoutes.GOALS[current]


func row(index: int) -> PackedStringArray:
	return PackedStringArray(_drafts[current][index])


func owner(id: String) -> int:
	return SwitchRoutes.owner(_drafts[current], id)


func record() -> int:
	if current == EDIT or _best[current].is_empty():
		return 0
	return SwitchRoutes.count(_best[current])


func minimum() -> int:
	if current == EDIT:
		return 0
	return SwitchRoutes.count(SwitchRoutes.shortest(starts(), goals(), current == 0))


func ready() -> bool:
	if won:
		return false
	if current == EDIT:
		return SwitchRoutes.valid(_drafts[EDIT], _inputs, true)
	return SwitchRoutes.solved(_drafts[current], starts(), goals(), current == 0)


func conflict() -> String:
	if current == EDIT or won:
		return ""
	if current == 0 and (owner("photo") == 1 or owner("relay") == 2):
		return "switch.cat"
	if SwitchRoutes.shortest(starts(), goals(), current == 0, _drafts[current]).is_empty():
		return "switch.conflict"
	return ""


func add(id: String) -> bool:
	if won or owner(id) >= 0:
		return false
	var route: Array = _drafts[current][active]
	var source: String = starts()[active] if route.is_empty() else SwitchRoutes.OUTPUT[route[-1]]
	if route.size() == 2 or SwitchRoutes.INPUT.get(id) != source:
		return false
	route.append(id)
	return true


func remove(id: String) -> void:
	var index := owner(id)
	if not won and index >= 0:
		var route: Array = _drafts[current][index]
		route.resize(route.find(id))


func cycle(index: int) -> void:
	if current == EDIT and index in [0, 1, 2]:
		active = index
		_inputs[index] = SwitchRoutes.SIGNALS[(SwitchRoutes.SIGNALS.find(_inputs[index]) + 1) % 3]
		_drafts[EDIT][index].clear()


func hint() -> void:
	if not won and current != EDIT:
		_drafts[current] = SwitchRoutes.shortest(starts(), goals(), current == 0)


func change() -> void:
	if current == EDIT:
		current = _return
	else:
		current = (current + 1) % (4 if has_custom else 3)
	active = 0
	won = false


func create() -> void:
	if unlocked() and current != EDIT:
		_return = current
		current = EDIT
		_inputs = SwitchRoutes.SIGNALS.duplicate()
		_drafts[EDIT] = SwitchRoutes.empty()
		active = 0
		won = false


func submit(replace := false) -> bool:
	if not ready():
		return false
	if current == EDIT:
		if has_custom and not replace:
			return false
		_save_example()
	else:
		_remember(_drafts[current])
		won = true
	return true


func _save_example() -> void:
	var same := has_custom and _starts == _inputs and SwitchRoutes.outputs(_example) == goals()
	if not same:
		_best[CUSTOM] = []
	_starts = _inputs.duplicate()
	_example = _drafts[EDIT].duplicate(true)
	current = CUSTOM
	active = 0
	_remember(_example)
	_drafts[CUSTOM] = SwitchRoutes.empty()


func _remember(rows: Array) -> void:
	if record() == 0 or SwitchRoutes.count(rows) < record():
		_best[current] = rows.duplicate(true)


func retry() -> void:
	if won:
		_drafts[current] = SwitchRoutes.empty()
		active = 0
		won = false


func snapshot() -> Dictionary:
	return (
		{
			"current": current,
			"active": active,
			"won": won,
			"return": _return,
			"drafts": _drafts,
			"best": _best,
			"example": _example,
			"starts": _starts,
			"inputs": _inputs
		}
		. duplicate(true)
	)


func valid_snapshot(data: Variant, available: bool) -> bool:
	if not data is Dictionary:
		return false
	if data.is_empty():
		return true
	if not SwitchSave.valid(data):
		return false
	if available:
		return true
	# JSON decodes indices as floats. Compare normalized state before unlocking the journal.
	var copy := Switchboard.new()
	copy.apply_snapshot(data)
	return copy.snapshot() == Switchboard.new().snapshot()


func apply_snapshot(data: Dictionary) -> void:
	var copy := Switchboard.new().snapshot() if data.is_empty() else data.duplicate(true)
	current = int(copy.current)
	active = int(copy.active)
	won = copy.won
	_return = int(copy["return"])
	_drafts = copy.drafts
	_best = copy.best
	_example = copy.example
	_starts = copy.starts
	_inputs = copy.inputs
