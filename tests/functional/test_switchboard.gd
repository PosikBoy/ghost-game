extends "res://tests/functional/episode_case.gd"


func test_free_shifts_and_own_record(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _shifts)


func _press(names: String) -> void:
	for key in names.split(" "):
		await _tap("Switch" + key)


func _open_board(language: String) -> bool:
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
	_game.set_language(language)
	await _tap("Journal")
	await _tap("Switchboard")
	return _button("SwitchCall0").is_visible_in_tree()


func _shifts() -> bool:
	if not await _open_board("ru"):
		return false
	var board := _game.state.board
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


func test_cancel_blocks_second_finger_replacement(tree: SceneTree) -> bool:
	for language in ["ru", "en"]:
		if not await _at_all_sizes(tree, _cancel_replacement.bind(language)):
			printerr("Custom shift cancellation failed in ", language)
			return false
	return true


func _cancel_replacement(language: String) -> bool:
	if not await _open_board(language):
		return false
	await _press("Hint Send Create Photo Spoon Call1 Mic Call2 Indicator Send")
	var board := _game.state.board
	if board.current != Switchboard.CUSTOM or board.record() != 4:
		return false
	var starts := board.starts()
	var goals := board.goals()
	await _press("Create Relay Call1 Night Call2 Indicator Send")
	var cancel := _button("SwitchCancel") as ActionButton
	var replace := _button("SwitchReplace")
	if not replace.is_visible_in_tree() or not cancel.is_visible_in_tree() or replace.disabled:
		return false
	var before := board.snapshot()
	var first := cancel.get_global_rect().get_center()
	var second := replace.get_global_rect().get_center()
	_touch(first, true)
	_touch(second, true, false, 1)
	_touch(second, false, false, 1)
	var pending := cancel.is_held() and replace.is_visible_in_tree() and board.snapshot() == before
	_touch(first, false)
	await _game.get_tree().process_frame
	if not pending or replace.is_visible_in_tree() or board.snapshot() != before:
		return false
	if not _button("SwitchSend").is_visible_in_tree() or not board.ready():
		return false
	await _press("Cancel")
	var preserved := (
		board.current == Switchboard.CUSTOM
		and board.starts() == starts
		and board.goals() == goals
		and board.record() == 4
	)
	return preserved and await _replace_separately()


func _replace_separately() -> bool:
	await _press("Create Relay Call1 Night Call2 Indicator Send Replace")
	var board := _game.state.board
	return board.current == Switchboard.CUSTOM and board.record() == 3
