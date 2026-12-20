extends "res://tests/functional/episode_case.gd"


func test_pipe_invitation_and_window(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _frames, true)


func _frames() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	var passed := true
	for locale in ["ru", "en"]:
		_game.state = GameState.new()
		_game.state.stage = GameState.AUTOMATED
		_game.state.add_fear(36)
		_game.set_language(locale)
		await _viewport.get_tree().process_frame
		await _tap("QuickSpoon")
		await _tap("PipeMarks")
		passed = await _frame("pipe_invite_" + locale) and passed
		await _tap("Help")
		passed = await _frame("reply_hint_" + locale) and passed
		await _tap("Help")
		await _tap("Knock")
		await _tap("Knock")
		await _tap("Slot1")
		passed = await _frame("reply_edit_" + locale) and passed
		await _tap("Light")
		passed = await _frame("reply_ready_" + locale) and passed
		await _tap("Send")
		_game.advance(1200)
		passed = await _frame("pipe_solved_" + locale) and passed
		if not _game.state.solved:
			return false
	return passed


func _frame(label: String) -> bool:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame
	if _game.size != Vector2(_viewport.size):
		printerr("Overflow: ", label, _game.size, _viewport.size)
		return false
	return await Snapshot.check(_viewport, label, true)
