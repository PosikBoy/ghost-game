extends "res://tests/functional/episode_case.gd"


func test_optional_request_mail_and_restored_draft(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _round_trip)


func _round_trip() -> bool:
	var path := "user://rewire_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var ok := await _trial(path)
	_game.free()
	for suffix in [".json", ".json.bak", ".cfg"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	return ok


func _restart(path: String) -> void:
	_game.free()
	_game = MAIN.instantiate() as Main
	_game.profile = path
	_game.time_source = func() -> int: return 100000
	_viewport.add_child(_game)
	_game.set_process(false)
	await _viewport.get_tree().process_frame


func _trial(path: String) -> bool:
	await _restart(path)
	var state := _game.state
	state.stage = 3
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	for i in 3:
		state.tea.reveal()
		state.tea.submit()
	state.assign_echo("kitchen")
	_game.advance(899000)
	await _tap("Settings")
	await _tap("Large")
	await _tap("Reduced")
	await _tap("Russian")
	await _tap("ExtrasTab")
	await _tap("RewireMode")
	await _tap("Back")
	await _tap("Journal")
	if _button("Rewire").is_visible_in_tree():
		return false
	await _tap("Switchboard")
	await _tap("SwitchHint")
	await _tap("SwitchSend")
	var original := state.board.snapshot()
	if original.has("rewire") or not _button("SwitchNext").is_visible_in_tree():
		return false
	await _tap("SwitchHome")
	if _button("SwitchAccept").is_visible_in_tree() or original != state.board.snapshot():
		return false
	await _tap("Journal")
	await _tap("Rewire")
	if state.board.goals() != ["light", "light", "radio"] or state.board.ready():
		return false
	await _tap("SwitchNight")
	var draft := state.board.snapshot()
	if not state.board.row(0).is_empty() or draft.drafts != original.drafts:
		return false
	return await _mail(path, draft)


func _mail(path: String, draft: Dictionary) -> bool:
	_game.advance(1000)
	await _language("English")
	if not _button("SwitchOriginal").is_visible_in_tree() or not _game.state.letter:
		return false
	await _tap("SwitchClose")
	await _tap("NinaLetter")
	await _tap("JournalIndex")
	await _tap("Rewire")
	if _game.state.board.snapshot() != draft or not _game.state.letter_read:
		return false
	var expected := _game.state.snapshot()
	await _restart(path)
	if not _game.options.rewire or _game.state.snapshot() != expected:
		return false
	await _tap("Journal")
	await _tap("Switchboard")
	var board := _game.state.board
	if board.current != Switchboard.REWIRE or not board.row(0).is_empty():
		return false
	for key in ["Mic", "Night", "Call0", "Mic", "Indicator", "Send"]:
		await _tap("Switch" + key)
	if not board.won or board.record() != 5:
		return false
	return await _back_to_first(expected)


func _back_to_first(expected: Dictionary) -> bool:
	var board := _game.state.board
	await _tap("SwitchOriginal")
	if board.current != 0 or not board.won or board.record() != 4:
		return false
	await _tap("SwitchAccept")
	if board.current != Switchboard.REWIRE or not board.won:
		return false
	await _tap("Settings")
	await _tap("ExtrasTab")
	await _tap("RewireMode")
	await _tap("Back")
	if board.current != 0 or not board.won or _button("SwitchAccept").is_visible_in_tree():
		return false
	await _tap("SwitchNext")
	var actual := _game.state.snapshot()
	actual.erase("board")
	expected.erase("board")
	return board.current == 1 and actual == expected


func test_disable_preserves_first_replay_and_editor(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _preserve_underlying)


func _preserve_underlying() -> bool:
	var state := _game.state
	state.stage = 3
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	for i in 3:
		state.tea.reveal()
		state.tea.submit()
	var board := state.board
	board.hint()
	board.submit()
	_game.refresh()
	await _viewport.get_tree().process_frame
	await _tap("Settings")
	await _tap("ExtrasTab")
	await _tap("RewireMode")
	await _tap("Back")
	await _tap("Journal")
	await _tap("Switchboard")
	await _tap("SwitchRetry")
	await _tap("SwitchMic")
	var replay := board.snapshot()
	await _tap("SwitchClose")
	await _tap("Rewire")
	await _tap("Settings")
	await _tap("ExtrasTab")
	await _tap("RewireMode")
	await _tap("Back")
	var after := board.snapshot()
	after.erase("rewire")
	if after != replay or board.row(0) != PackedStringArray(["mic"]):
		return false
	await _tap("Settings")
	await _tap("ExtrasTab")
	await _tap("RewireMode")
	await _tap("Back")
	await _tap("SwitchCreate")
	await _tap("SwitchPhoto")
	var editor := board.snapshot()
	await _tap("SwitchClose")
	await _tap("Rewire")
	if _button("SwitchNext").is_visible_in_tree():
		return false
	await _tap("SwitchOriginal")
	return board.current == Switchboard.EDIT and board.snapshot() == editor
