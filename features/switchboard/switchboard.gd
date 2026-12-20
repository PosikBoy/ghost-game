class_name Switchboard
extends SwitchProgress


func can_rewire() -> bool:
	return not _best[0].is_empty()


func rewire() -> void:
	if not can_rewire():
		return
	if _rewire.is_empty():
		_rewire = {"rows": _best[0].duplicate(true), "active": 1, "won": false, "best": []}
	current = REWIRE


func original() -> void:
	if current != REWIRE:
		return
	_rewire.open = false


func _rows() -> Array:
	return _rewire.rows if current == REWIRE else _drafts[current]


func _quiet() -> bool:
	return current == 0 or current == REWIRE


func unlocked() -> bool:
	return not _best[0].is_empty() or not _best[1].is_empty() or not _best[2].is_empty()


func starts() -> Array:
	if current == REWIRE:
		return SwitchRoutes.STARTS[0]
	if current == EDIT:
		return _inputs.duplicate()
	return _starts.duplicate() if current == CUSTOM else SwitchRoutes.STARTS[current]


func goals() -> Array:
	if current == REWIRE:
		return SwitchRoutes.REWIRE_GOALS
	if current == EDIT:
		return SwitchRoutes.outputs(_drafts[EDIT])
	return SwitchRoutes.outputs(_example) if current == CUSTOM else SwitchRoutes.GOALS[current]


func row(index: int) -> PackedStringArray:
	return PackedStringArray(_rows()[index])


func owner(id: String) -> int:
	return SwitchRoutes.owner(_rows(), id)


func record() -> int:
	if current == EDIT:
		return 0
	var best: Array = _rewire.best if current == REWIRE else _best[current]
	return 0 if best.is_empty() else SwitchRoutes.count(best)


func minimum() -> int:
	if current == EDIT:
		return 0
	return SwitchRoutes.count(SwitchRoutes.shortest(starts(), goals(), _quiet()))


func ready() -> bool:
	if won:
		return false
	if current == EDIT:
		return SwitchRoutes.valid(_drafts[EDIT], _inputs, true)
	return SwitchRoutes.solved(_rows(), starts(), goals(), _quiet())


func conflict() -> String:
	if current == EDIT or won:
		return ""
	if _quiet() and (owner("photo") == 1 or owner("relay") == 2):
		return "switch.cat"
	if SwitchRoutes.shortest(starts(), goals(), _quiet(), _rows()).is_empty():
		return "switch.conflict"
	return ""


func add(id: String) -> bool:
	if won or owner(id) >= 0:
		return false
	var route: Array = _rows()[active]
	var source: String = starts()[active] if route.is_empty() else SwitchRoutes.OUTPUT[route[-1]]
	if route.size() == 2 or SwitchRoutes.INPUT.get(id) != source:
		return false
	route.append(id)
	return true


func remove(id: String) -> void:
	var index := owner(id)
	if not won and index >= 0:
		var route: Array = _rows()[index]
		route.resize(route.find(id))


func cycle(index: int) -> void:
	if current == EDIT and index in [0, 1, 2]:
		active = index
		_inputs[index] = SwitchRoutes.SIGNALS[(SwitchRoutes.SIGNALS.find(_inputs[index]) + 1) % 3]
		_drafts[EDIT][index].clear()


func hint() -> void:
	if not won and current != EDIT:
		_rows().assign(SwitchRoutes.shortest(starts(), goals(), _quiet()))


func change() -> void:
	if current == REWIRE:
		if _current == EDIT:
			original()
			return
		current = 1
	elif current == EDIT:
		current = _return
	else:
		current = (current + 1) % (4 if has_custom else 3)
	active = 0
	won = false


func create() -> void:
	if unlocked() and current not in [EDIT, REWIRE]:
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
		if current == REWIRE:
			_rewire.best = _rows().duplicate(true)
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
	if current == REWIRE:
		_rewire.rows = _best[0].duplicate(true)
		active = 1
		won = false
	elif won:
		_drafts[current] = SwitchRoutes.empty()
		active = 0
		won = false
