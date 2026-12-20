extends "res://tests/functional/episode_case.gd"


func test_flour_on_the_kitchen_floor(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _flour_frames, true)


func _flour_frames() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.flour = true
	_game.options.reduced = true
	_game.options.large = true
	var ok := true
	for locale in ["ru", "en"]:
		_game.state = GameState.new()
		_game.state.stage = GameState.AUTOMATED
		_game.set_language(locale)
		await _game.get_tree().process_frame
		await _game.get_tree().process_frame
		await _tap("Sieve")
		ok = await Snapshot.check(_viewport, "flour_choice_" + locale, true) and ok
		await _tap("FlourBowl")
		_game.advance(3000)
		await _game.get_tree().process_frame
		ok = await Snapshot.check(_viewport, "flour_bowl_" + locale, true) and ok
		await _tap("Sieve")
		await _tap("FlourWall")
		_game.advance(3000)
		await _game.get_tree().process_frame
		ok = await Snapshot.check(_viewport, "flour_wall_" + locale, true) and ok
	return ok
