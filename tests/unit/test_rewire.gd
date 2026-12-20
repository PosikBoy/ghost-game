extends RefCounted

const FIRST := [["night"], ["relay", "mic"], ["photo"]]
const ANSWER := [["mic", "indicator"], ["relay", "night"], ["photo"]]


func _first() -> Switchboard:
	var board := Switchboard.new()
	board.hint()
	board.submit()
	return board


func _rows(board: Switchboard) -> Array:
	return [Array(board.row(0)), Array(board.row(1)), Array(board.row(2))]


func _reload(board: Switchboard) -> Switchboard:
	var restored := Switchboard.new()
	var data: Variant = JSON.parse_string(JSON.stringify(board.snapshot()))
	if not restored.valid_snapshot(data, true) or restored.valid_snapshot(data, false):
		return null
	restored.apply_snapshot(data)
	return restored if restored.snapshot() == board.snapshot() else null


func test_only_a_submitted_first_shift_opens_the_request(_tree: SceneTree) -> bool:
	var board := Switchboard.new()
	board.hint()
	board.rewire()
	if board.current != 0 or board.can_rewire() or board.snapshot().has("rewire"):
		return false
	board.change()
	board.hint()
	board.submit()
	board.rewire()
	if board.current != 1 or board.can_rewire() or not board.won:
		return false
	board.change()
	board.change()
	if not board.submit() or not board.can_rewire() or board.snapshot().has("rewire"):
		return false
	board = _reload(board)
	if not board or not board.won or board.record() != 4 or _rows(board) != FIRST:
		return false
	board.change()
	board.rewire()
	return (
		board.current == Switchboard.REWIRE
		and board.active == 1
		and not board.won
		and board.starts() == ["knock", "light", "light"]
		and board.goals() == ["light", "light", "radio"]
		and _rows(board) == FIRST
		and board.record() == 0
		and not board.ready()
	)


func test_resume_removed_night_light_and_replay_both_wins(_tree: SceneTree) -> bool:
	var board := _first()
	var original := board.snapshot()
	board.rewire()
	board.remove("night")
	board.active = 0
	board = _reload(board)
	if not board or board.active != 0 or _rows(board) != [[], ["relay", "mic"], ["photo"]]:
		return false
	board.original()
	if not board.won or _rows(board) != FIRST or board.record() != 4:
		return false
	board.rewire()
	if board.add("mic") or board.owner("night") != -1:
		return false
	board.remove("mic")
	if not board.add("mic") or not board.add("indicator"):
		return false
	board.active = 1
	if not board.add("night") or not board.submit() or board.submit():
		return false
	return _both_wins(board, original)


func _both_wins(board: Switchboard, original: Dictionary) -> bool:
	board.original()
	board = _reload(board)
	if not board or not board.won or board.current != 0 or board.snapshot().best != original.best:
		return false
	board.rewire()
	if not board.won or _rows(board) != ANSWER or board.record() != 5:
		return false
	board = _reload(board)
	if not board or not board.won or board.current != Switchboard.REWIRE:
		return false
	board.retry()
	if board.won or board.ready() or _rows(board) != FIRST or board.record() != 5:
		return false
	board.hint()
	return _rows(board) == ANSWER and board.submit() and board.snapshot().drafts == original.drafts


func test_no_empty_pass_through_or_reuse(_tree: SceneTree) -> bool:
	var board := _first()
	board.rewire()
	board.remove("relay")
	if board.ready() or board.submit() or board.owner("mic") >= 0:
		return false
	if board.add("photo") or not board.add("relay") or board.add("night"):
		return false
	board.remove("night")
	board.active = 0
	if not board.add("mic") or not board.add("indicator"):
		return false
	board.active = 1
	board.remove("relay")
	return not board.ready() and not board.submit() and board.row(1).is_empty()


func test_own_shift_and_previous_records_are_independent(_tree: SceneTree) -> bool:
	var board := _first()
	board.create()
	for i in 3:
		board.active = i
		board.add(["relay", "mic", "indicator"][i])
	if not board.submit() or not board.add("photo"):
		return false
	var own := board.snapshot()
	board.rewire()
	board.remove("night")
	board.change()
	if board.current != 1 or board.won:
		return false
	board = _reload(board)
	if not board:
		return false
	board.rewire()
	if board.owner("night") >= 0 or board.won:
		return false
	board.hint()
	board.submit()
	board.change()
	board.change()
	board.change()
	var result := board.snapshot()
	return (
		board.current == Switchboard.CUSTOM
		and board.record() == 3
		and board.owner("photo") == 0
		and result.drafts == own.drafts
		and result.example == own.example
		and result.best == own.best
		and result.starts == own.starts
	)


func test_corrupt_variant_and_legacy_saves(_tree: SceneTree) -> bool:
	var board := _first()
	var legacy := board.snapshot()
	board.rewire()
	var base := board.snapshot()
	for bad: Variant in [null, 1, [], {}, {"rows": FIRST}]:
		var broken := base.duplicate(true)
		broken.rewire = bad
		if board.valid_snapshot(broken, true):
			return false
	if not _reject_fields(board, base):
		return false
	var locked := Switchboard.new().snapshot()
	locked["rewire"] = base.rewire
	if board.valid_snapshot(locked, true):
		return false
	board.hint()
	board.submit()
	var wrong := board.snapshot()
	wrong.rewire.rows = FIRST
	if board.valid_snapshot(wrong, true) or not board.valid_snapshot(legacy, true):
		return false
	board.apply_snapshot(legacy)
	if board.snapshot() != legacy or board.current != 0 or not board.can_rewire():
		return false
	board.apply_snapshot({})
	return not board.can_rewire() and not board.snapshot().has("rewire")


func _reject_fields(board: Switchboard, data: Dictionary) -> bool:
	var invalid := {
		"open": [null, 0, "yes"],
		"won": [true, 1, null],
		"active": [true, -1, 0.1, 3],
		"rows": [null, {}, [], [["night"], ["relay", "night"], ["photo"]]],
		"best": [null, FIRST, [[], [], []]]
	}
	for key: String in invalid:
		for value: Variant in invalid[key]:
			var broken := data.duplicate(true)
			broken.rewire[key] = value
			if board.valid_snapshot(broken, true):
				return false
	return true


func test_exhaustive_check_for_unique_rewire_solution(_tree: SceneTree) -> bool:
	# All connected paths of length one or two for each source, before allocating shared items.
	var knocks := [
		["night"],
		["night", "relay"],
		["night", "photo"],
		["mic"],
		["mic", "spoon"],
		["mic", "indicator"]
	]
	var lights := [
		["relay"],
		["relay", "night"],
		["relay", "mic"],
		["photo"],
		["photo", "indicator"],
		["photo", "spoon"]
	]
	var board := _first()
	board.rewire()
	var solutions := []
	for nina: Array in knocks:
		for semyon: Array in lights:
			for cat: Array in lights:
				var candidate := [nina, semyon, cat]
				if _attempt(board, candidate):
					solutions.append(candidate)
	print("Rewire: 216 combinations, solutions ", solutions)
	return solutions == [ANSWER] and board.minimum() == 5


func _attempt(board: Switchboard, rows: Array) -> bool:
	board.retry()
	for id: String in ["night", "relay", "photo"]:
		board.remove(id)
	for index in 3:
		board.active = index
		for id: String in rows[index]:
			if not board.add(id):
				return false
	return board.submit()
