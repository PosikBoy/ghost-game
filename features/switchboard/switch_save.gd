class_name SwitchSave
extends RefCounted


static func valid(data: Dictionary) -> bool:
	if not _index(data.get("current"), 4) or not _index(data.get("active"), 2):
		return false
	if not _index(data.get("return"), 3) or typeof(data.get("won")) != TYPE_BOOL:
		return false
	if not _array(data.get("drafts"), 5) or not _array(data.get("best"), 4):
		return false
	if not _valid_shifts(data) or not _valid_edit(data) or not _valid_rewire(data):
		return false
	if data.won:
		var task := int(data.current)
		if task == 4 or data.best[task].is_empty():
			return false
		var starts: Array = data.starts if task == 3 else SwitchRoutes.STARTS[task]
		var goals: Array = (
			SwitchRoutes.outputs(data.example) if task == 3 else SwitchRoutes.GOALS[task]
		)
		return (
			SwitchRoutes.solved(data.drafts[task], starts, goals, task == 0)
			and SwitchRoutes.count(data.best[task]) <= SwitchRoutes.count(data.drafts[task])
		)
	return true


static func _valid_rewire(data: Dictionary) -> bool:
	if not data.has("rewire"):
		return true
	var variant: Variant = data.rewire
	if data.best[0].is_empty() or not variant is Dictionary:
		return false
	if typeof(variant.get("open")) != TYPE_BOOL or typeof(variant.get("won")) != TYPE_BOOL:
		return false
	var starts: Array = SwitchRoutes.STARTS[0]
	if not _index(variant.get("active"), 2) or not SwitchRoutes.valid(variant.get("rows"), starts):
		return false
	var best: Variant = variant.get("best")
	if _array(best, 0):
		return not variant.won
	return (
		SwitchRoutes.solved(best, starts, SwitchRoutes.REWIRE_GOALS, true)
		and (not variant.won or variant.rows == best)
	)


static func _valid_shifts(data: Dictionary) -> bool:
	for i in 3:
		if not SwitchRoutes.valid(data.drafts[i], SwitchRoutes.STARTS[i]):
			return false
		var best: Variant = data.best[i]
		if (
			not _array(best, 0)
			and not SwitchRoutes.solved(best, SwitchRoutes.STARTS[i], SwitchRoutes.GOALS[i], i == 0)
		):
			return false
	if not data.get("example") is Array:
		return false
	if data.example.is_empty():
		return (
			data.current != 3
			and data["return"] != 3
			and _array(data.get("starts"), 0)
			and _array(data.drafts[3], 3)
			and data.drafts[3] == SwitchRoutes.empty()
			and _array(data.best[3], 0)
		)
	return (
		_signals(data.get("starts"))
		and SwitchRoutes.valid(data.example, data.starts, true)
		and SwitchRoutes.valid(data.drafts[3], data.starts)
		and SwitchRoutes.solved(
			data.best[3], data.starts, SwitchRoutes.outputs(data.example), false
		)
		and SwitchRoutes.count(data.best[3]) <= SwitchRoutes.count(data.example)
	)


static func _valid_edit(data: Dictionary) -> bool:
	if not _signals(data.get("inputs")) or not SwitchRoutes.valid(data.drafts[4], data.inputs):
		return false
	if data.best.slice(0, 3) != [[], [], []]:
		return true
	return (
		data.current < 3
		and data["return"] == 0
		and data.example.is_empty()
		and data.inputs == SwitchRoutes.SIGNALS
		and data.drafts[4] == SwitchRoutes.empty()
	)


static func _signals(values: Variant) -> bool:
	if not _array(values, 3):
		return false
	for value: Variant in values:
		if typeof(value) != TYPE_STRING or value not in SwitchRoutes.SIGNALS:
			return false
	return true


static func _index(value: Variant, last: int) -> bool:
	return (
		typeof(value) in [TYPE_INT, TYPE_FLOAT]
		and value >= 0
		and value <= last
		and int(value) == value
	)


static func _array(value: Variant, length: int) -> bool:
	return value is Array and value.size() == length
