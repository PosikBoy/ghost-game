extends "res://tests/functional/episode_case.gd"


func test_free_shifts_and_own_record(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _shifts)


func _press(names: String) -> void:
	for key in names.split(" "):
		await _tap("Switch" + key)


func _shifts() -> bool:
	var state := _game.state
	state.stage = 3
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	var legacy := state.snapshot()
	legacy.erase("board")
	if not state.restore(legacy):
		return false
	_game.refresh()
	await _tap("Journal")
	if _button("Switchboard").is_visible_in_tree():
		return false
	await _tap("JournalBack")
	for i in 3:
		state.tea.reveal()
		state.tea.submit()
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language("ru")
	await _tap("Journal")
	await _tap("Switchboard")
	var board := state.board
	var initial := _label("SwitchFeedback")
	await _press("Call1 Photo")
	if board.row(1) != PackedStringArray(["photo"]) or initial == _label("SwitchFeedback"):
		return false
	await _press("Close")
	await _language("English")
	await _tap("Switchboard")
	if board.row(1) != PackedStringArray(["photo"]):
		return false
	await _press("Photo Call1 Relay Mic Call0 Night Call2 Photo Send")
	if not board.won or not board.unlocked():
		return false
	return await _next_shifts()


func _next_shifts() -> bool:
	var state := _game.state
	var board := state.board
	await _press("Next Photo Spoon Call1 Relay Call2 Mic Send")
	if not board.won or board.current != 1:
		return false
	await _press("Next Indicator Relay Call1 Spoon Call2 Night Send")
	if not board.won or board.current != 2:
		return false
	return await _custom()


func _custom() -> bool:
	var state := _game.state
	var board := state.board
	await _press("Create Photo Spoon Call1 Mic Call2 Indicator Send")
	if board.current != 3 or board.record() != 4 or board.minimum() != 3:
		return false
	return await _record()


func _record() -> bool:
	var state := _game.state
	var board := state.board
	await _press("Relay Call1 Mic")
	var copy := GameState.new()
	if not copy.restore(JSON.parse_string(JSON.stringify(state.snapshot()))):
		return false
	if copy.board.snapshot() != board.snapshot() or copy.board.record() != 4:
		return false
	await _press("Call2 Indicator Send")
	if board.record() != 3 or not board.won:
		return false
	await _press("Create Relay Call1 Night Call2 Indicator Send")
	if not _button("SwitchReplace").is_visible_in_tree() or not board.has_custom:
		return false
	await _press("Cancel Cancel")
	var old := state.snapshot()
	old["tea"] = {}
	return (
		not copy.restore(old)
		and copy.restore(state.snapshot())
		and copy.board.record() == 3
		and state.fear == 0
		and not state.letter
		and not state.radio_letter
		and state.doors.first.is_empty()
		and not state.alarm.solved
		and state.radio_solved
	)
