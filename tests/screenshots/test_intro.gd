extends "res://tests/functional/episode_case.gd"


func test_pauses_in_kitchen(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _wait)


func _wait() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	_game.replay_input = true
	_game.advance(5000)
	var ok := await _pair("lamp_nudge")
	await _tap("Flash")
	await _tap("Flash")
	_game.advance(5000)
	ok = await _pair("hold_nudge") and ok
	_game.state.add_fear(10)
	_game.refresh()
	await _tap("BuyLamp")
	await _tap("Flash")
	return await _pair("extra") and ok


func _pair(prefix: String) -> bool:
	for locale in ["ru", "en"]:
		_game.set_language(locale)
		await _game.get_tree().process_frame
		await _game.get_tree().process_frame
		if not await Snapshot.check(_viewport, prefix + "_" + locale):
			return false
	return true
