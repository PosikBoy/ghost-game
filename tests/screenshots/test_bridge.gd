extends "res://tests/functional/episode_case.gd"


func test_reflection_and_echo_destinations(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _frames, true)


func _frames() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	var passed := true
	for locale in ["ru", "en"]:
		_game.state = GameState.new()
		var state := _game.state
		state.stage = GameState.AUTOMATED
		state.solved = true
		state.add_fear(119)
		_game.set_language(locale)
		await _viewport.get_tree().process_frame
		await _tap("Reflection")
		passed = await _frame("window_price_" + locale) and passed
		_game.advance(1000)
		await _tap("GoUp")
		state.radio_solved = true
		_game.refresh()
		await _viewport.get_tree().process_frame
		await _viewport.get_tree().process_frame
		await _tap("Inspect")
		passed = await _frame("tape_clue_" + locale) and passed
		await _tap("Inspect")
		state.radio = true
		state.spoon = true
		state.assign_echo("kitchen")
		_game.advance(67000)
		_game.refresh()
		await _tap("Shift")
		passed = await _frame("echo_pair_" + locale) and passed
		await _tap("Done")
	return passed


func _frame(label: String) -> bool:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame
	if _game.size != Vector2(_viewport.size):
		printerr("Overflow ", label, " ", _game.size)
		return false
	return await Snapshot.check(_viewport, label, true)
