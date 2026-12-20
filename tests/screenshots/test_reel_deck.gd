extends "res://tests/functional/episode_case.gd"


func test_ten_reel_changes_and_both_offers(tree: SceneTree) -> bool:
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
		state.workshop_unlocked = true
		state.radio_solved = true
		state.spoon = true
		state.bulb = true
		state.assign_echo("kitchen")
		state.add_fear(160)
		_game.enter("workshop")
		_game.set_language(locale)
		await _viewport.get_tree().process_frame
		await _tap("Reels")
		passed = await _frame("reel_start_" + locale) and passed
		await _tap("ReelWorkshop")
		state.fear = 114000.5
		_game.advance(1000)
		passed = await _frame("reel_prices_" + locale) and passed
		for i in 5:
			for room: String in ["kitchen", "workshop"]:
				await _tap("Reel" + room.capitalize())
				if state.reels.level(room) != i + 1:
					return false
				if _viewport.size.x == 360 and locale == "ru":
					passed = await _frame("reel_%s_%d" % [room, i + 1]) and passed
				_game.advance(2000)
		passed = await _frame("reel_done_" + locale) and passed
		await _tap("CloseReels")
		passed = await _frame("reel_room_" + locale) and passed
	return passed


func _frame(label: String) -> bool:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame
	if _game.size != Vector2(_viewport.size):
		printerr("Overflow ", label, " ", _game.size)
		return false
	return await Snapshot.check(_viewport, label, true)
