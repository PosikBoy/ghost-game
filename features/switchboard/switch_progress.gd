class_name SwitchProgress
extends RefCounted

const CUSTOM := 3
const EDIT := 4
const REWIRE := 5

# R09 overlays the R05 session, including selection and victory, without consuming its draft.
var current: int:
	get:
		return REWIRE if _rewire.get("open", false) else _current
	set(value):
		if not _rewire.is_empty():
			_rewire.open = value == REWIRE
		if value != REWIRE:
			_current = value
var active: int:
	get:
		return _rewire.active if current == REWIRE else _active
	set(value):
		if current == REWIRE:
			_rewire.active = value
		else:
			_active = value
var won: bool:
	get:
		return _rewire.won if current == REWIRE else _won
	set(value):
		if current == REWIRE:
			_rewire.won = value
		else:
			_won = value
var returns_to_win: bool:
	get:
		return _current == 0 and _won
var returns_to_editor: bool:
	get:
		return _current == EDIT
var has_custom: bool:
	get:
		return not _example.is_empty()
var _current := 0
var _active := 0
var _won := false
var _rewire := {}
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


func snapshot() -> Dictionary:
	var state := {
		"current": _current,
		"active": _active,
		"won": _won,
		"return": _return,
		"drafts": _drafts,
		"best": _best,
		"example": _example,
		"starts": _starts,
		"inputs": _inputs
	}
	if not _rewire.is_empty():
		state["rewire"] = _rewire
	return state.duplicate(true)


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
	var copy := SwitchProgress.new()
	copy.apply_snapshot(data)
	return copy.snapshot() == SwitchProgress.new().snapshot()


func apply_snapshot(data: Dictionary) -> void:
	var copy := SwitchProgress.new().snapshot() if data.is_empty() else data.duplicate(true)
	_current = int(copy.current)
	_active = int(copy.active)
	_won = copy.won
	_rewire = copy.get("rewire", {})
	if not _rewire.is_empty():
		_rewire.active = int(_rewire.active)
	_return = int(copy["return"])
	_drafts = copy.drafts
	_best = copy.best
	_example = copy.example
	_starts = copy.starts
	_inputs = copy.inputs
