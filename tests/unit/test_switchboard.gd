extends RefCounted

const LONG := [["photo", "spoon"], ["mic"], ["indicator"]]
const SHORT := [["relay"], ["mic"], ["indicator"]]
const EDGE := {
	"relay": ["light", "knock"],
	"photo": ["light", "radio"],
	"mic": ["knock", "radio"],
	"night": ["knock", "light"],
	"indicator": ["radio", "light"],
	"spoon": ["radio", "knock"]
}


func _fill(board: Switchboard, rows: Array) -> bool:
	for i in 3:
		board.active = i
		for id: String in rows[i]:
			if not board.add(id):
				return false
	return board.ready()


func _editor() -> Switchboard:
	var board := Switchboard.new()
	board.hint()
	board.submit()
	board.create()
	return board


func _restored(board: Switchboard) -> Switchboard:
	var copy := Switchboard.new()
	var data: Variant = JSON.parse_string(JSON.stringify(board.snapshot()))
	if not copy.valid_snapshot(data, true) or copy.valid_snapshot(data, false):
		return null
	copy.apply_snapshot(data)
	return copy if copy.snapshot() == board.snapshot() else null


func test_cat_needs_the_only_quiet_route(_tree: SceneTree) -> bool:
	var board := Switchboard.new()
	board.create()
	if board.current != 0 or board.unlocked() or board.add("spoon") or board.submit():
		return false
	board.active = 1
	if not board.add("photo") or board.conflict() != "switch.cat":
		return false
	board.active = 2
	if board.add("photo") or not board.add("relay") or not board.add("mic"):
		return false
	board.active = 0
	if not board.add("night") or board.submit() or board.owner("photo") != 1:
		return false
	board.remove("relay")
	board.remove("photo")
	if board.owner("mic") >= 0 or not board.conflict().is_empty():
		return false
	return (
		_fill(board, [[], ["relay", "mic"], ["photo"]])
		and board.submit()
		and board.won
		and board.record() == 4
		and board.minimum() == 4
		and board.unlocked()
		and not board.submit()
	)


func test_equal_requests_allow_swaps_and_free_replays(_tree: SceneTree) -> bool:
	var board := Switchboard.new()
	for solution: Array in [
		[["relay"], ["photo", "spoon"], ["mic"]], [["spoon"], ["indicator", "relay"], ["night"]]
	]:
		board.change()
		if not _fill(board, solution) or not board.submit() or board.record() != 4:
			return false
		board.retry()
		if not _fill(board, [solution[1], solution[0], solution[2]]) or not board.submit():
			return false
		if board.record() != 4 or board.minimum() != 4 or _restored(board) == null:
			return false
	return true


func test_custom_example_rejects_reuse_and_keeps_shortest_record(_tree: SceneTree) -> bool:
	var board := _editor()
	if not board.add("photo") or not board.add("spoon") or board.add("night"):
		return false
	board.active = 1
	if not board.add("night") or board.add("photo"):
		return false
	board.remove("night")
	if board.submit() or not _fill(board, [[], ["mic"], ["indicator"]]) or not board.submit():
		return false
	if board.current != 3 or board.record() != 4 or board.minimum() != 3 or board.ready():
		return false
	if (
		board.goals() != ["knock", "radio", "light"]
		or not _fill(board, SHORT)
		or not board.submit()
	):
		return false
	board.retry()
	return (
		_fill(board, LONG) and board.submit() and board.record() == 3 and _restored(board) != null
	)


func test_save_drafts_and_confirm_replacement(_tree: SceneTree) -> bool:
	var board := _editor()
	_fill(board, LONG)
	board.submit()
	board.add("relay")
	board.change()
	board.retry()
	board.remove("night")
	board.change()
	board.add("photo")
	board = _restored(board)
	if board == null or board.owner("photo") != 0:
		return false
	board.change()
	board.change()
	if board.owner("relay") != 0 or board.record() != 4:
		return false
	board.create()
	board.cycle(0)
	if not _fill(board, [["night"], ["mic"], ["spoon"]]) or board.submit():
		return false
	board = _restored(board)
	if board == null or board.current != 4 or not board.ready() or not board.submit(true):
		return false
	return (
		board.starts() == ["knock", "knock", "radio"]
		and board.goals() == ["light", "radio", "knock"]
		and board.record() == 3
		and board.minimum() == 3
		and _restored(board) != null
	)


func test_custom_cancel_same_task_and_return_to_input(_tree: SceneTree) -> bool:
	var board := _editor()
	_fill(board, SHORT)
	board.submit()
	board.create()
	board.cycle(2)
	board.change()
	if board.record() != 3:
		return false
	board.create()
	if not _fill(board, LONG) or not board.submit(true) or board.record() != 3:
		return false
	board.create()
	# A radio input cannot start with a relay.
	if _fill(board, [["photo", "indicator"], ["mic", "spoon"], ["relay"]]) or board.ready():
		return false
	board.cycle(2)
	if not board.add("relay") or not board.submit(true):
		return false
	return board.minimum() == 5 and not board.ready() and board.record() == 5


func test_pre_tea_json_roundtrip_and_legacy_default(_tree: SceneTree) -> bool:
	var board := Switchboard.new()
	var empty: Variant = JSON.parse_string(JSON.stringify(board.snapshot()))
	if not board.valid_snapshot({}, false) or not board.valid_snapshot(empty, false):
		return false
	board.apply_snapshot(empty)
	empty.current = 1.0
	return board.current == 0 and not board.valid_snapshot(empty, false)


func test_reject_corrupt_history_and_partial_or_locked_saves(_tree: SceneTree) -> bool:
	var board := Switchboard.new()
	var empty := board.snapshot()
	for field: String in [
		"current", "active", "won", "return", "drafts", "best", "example", "starts", "inputs"
	]:
		for bad: Variant in [null, 0.3, {}, "radio", [null]]:
			var save := board.snapshot()
			save[field] = bad
			if board.valid_snapshot(save, true):
				return false
	board = _editor()
	_fill(board, LONG)
	board.submit()
	for key: String in ["best", "drafts", "example"]:
		var save := board.snapshot()
		if key == "example":
			save.example[1] = ["night", "photo"]
		else:
			save[key][3] = [["photo", "spoon"], ["night", "photo"], ["indicator"]]
		if board.valid_snapshot(save, true):
			return false
	var damaged := board.snapshot()
	damaged.won = true
	if board.valid_snapshot(damaged, true):
		return false
	board.apply_snapshot({})
	return board.snapshot() == empty


# Independent exhaustive enumeration: group distinct items into all chains of length 1–2.
func test_minimum_for_every_reachable_custom_problem(_tree: SceneTree) -> bool:
	var paths := []
	for id: String in EDGE:
		paths.append([id])
		for other: String in EDGE:
			if EDGE[id][1] == EDGE[other][0]:
				paths.append([id, other])
	var cases := {}
	for a: Array in paths:
		for b: Array in paths:
			for c: Array in paths:
				_count_example(cases, [a, b, c])
	for problem: Array in cases:
		var route := SwitchRoutes.shortest(problem[0], problem[1], false)
		if route.is_empty() or SwitchRoutes.count(route) != cases[problem]:
			printerr("Incorrect minimum ", problem)
			return false
	print("Switchboard checked ", cases.size(), " distinct tasks")
	return cases.size() == 558


func _count_example(cases: Dictionary, paths: Array) -> void:
	var starts := []
	var goals := []
	var used := {}
	for path: Array in paths:
		for id: String in path:
			if used.has(id):
				return
			used[id] = true
		starts.append(EDGE[path[0]][0])
		goals.append(EDGE[path[-1]][1])
	var key := [starts, goals]
	cases[key] = mini(cases.get(key, 7), used.size())


func test_compact_large_text_panel(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var ok := true
	for lang in ["ru", "en"]:
		TranslationServer.set_locale(lang)
		var panel := SwitchboardPanel.new()
		panel.theme = preload("res://ui/theme/game_theme.tres").duplicate()
		panel.theme.default_font_size = 19
		panel.board = Switchboard.new()
		panel.size = Vector2(300, 550)
		tree.root.add_child(panel)
		for step in 8:
			panel.present()
			await tree.process_frame
			await tree.process_frame
			var minimum := panel.get_combined_minimum_size()
			if minimum.x > 300 or minimum.y > 550:
				printerr("Switchboard overflow in ", lang, " step ", step, ": ", minimum)
				ok = false
			match step:
				0:
					panel.board.active = 1
					panel.board.add("photo")
				1:
					panel.board.hint()
				2:
					panel.board.submit()
				3:
					panel.board.create()
					_fill(panel.board, [["photo", "indicator"], ["mic", "spoon"], []])
				4:
					panel.board.cycle(2)
					panel.board.add("relay")
					panel.board.submit()
				5:
					if (
						(panel.find_child("SwitchFeedback", true, false) as Label).text
						!= tr("switch.minimum")
					):
						ok = false
					panel.board.hint()
				6:
					panel.board.create()
					_fill(
						panel.board, [["relay", "mic"], ["night", "photo"], ["indicator", "relay"]]
					)
		panel.free()
	TranslationServer.set_locale(original)
	return ok
