extends "res://tests/functional/episode_case.gd"


func test_first_echo(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _frames, true)


func _frames() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	for locale in ["ru", "en"]:
		var state := GameState.new()
		_game.state = state
		state.stage = GameState.AUTOMATED
		state.solved = true
		_game.set_language(locale)
		await _game.get_tree().process_frame
		await _tap("Shift")
		if not await _frame("echo_offer_" + locale):
			return false
		await _tap("Assign")
		_game.advance(60000)
		await _tap("Done")
		if not await _frame("echo_here_" + locale):
			return false
		await _tap("Shift")
		await _tap("Assign")
		if not await _frame("echo_pause_" + locale):
			return false
		await _tap("Assign")
		_game.advance(state.balance.letter_delay_ms - state.echo_ms)
		if not await _frame("echo_ready_" + locale):
			return false
		await _tap("Done")
	return true


func _frame(id: String) -> bool:
	for i in 3:
		await _game.get_tree().process_frame
	if _game.size != Vector2(_viewport.size):
		printerr("Overflow in ", id, ": ", _game.size, " vs ", _viewport.size)
		return false
	return await Snapshot.check(_viewport, id, true)
