extends "res://tests/functional/episode_case.gd"


func test_free_radio_and_empty_request(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _frames, true)


func _frames() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	_game.state.stage = GameState.AUTOMATED
	_game.state.solved = true
	_game.state.add_fear(120)
	_game.state.buy("workshop")
	_game.enter("workshop")
	var passed := true
	for locale in ["ru", "en"]:
		_game.set_language(locale)
		passed = await _frame("receiver_free_" + locale) and passed
		await _tap("Receiver")
		passed = await _frame("receiver_slots_" + locale) and passed
		if not _game.state.semyon.draft.is_empty() or _game.state.fear != 0:
			return false
		await _tap("Help")
		await _tap("Reveal")
		passed = await _frame("radio_answer_" + locale) and passed
		await _tap("Slot2")
		passed = await _frame("radio_edit_" + locale) and passed
		await _tap("Leave")
		_game.state.semyon.undo()
		_game.state.semyon.undo()
	return passed


func _frame(label: String) -> bool:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame
	if _game.size != Vector2(_viewport.size):
		printerr("Overflow: ", label, _game.size, _viewport.size)
		return false
	return await Snapshot.check(_viewport, label, true)
