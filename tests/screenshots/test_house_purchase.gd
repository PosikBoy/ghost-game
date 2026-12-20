extends "res://tests/functional/episode_case.gd"


func test_house_purchase(tree: SceneTree) -> bool:
	for language in ["ru", "en"]:
		if not await _at_all_sizes(tree, _frames.bind(language), true):
			return false
	return true


func _frames(language: String) -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	var state := _game.state
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.add_fear(119)
	_game.set_language(language)
	await _game.get_tree().process_frame
	await _tap("House")
	if not _button("Unlock").is_visible_in_tree() or not _button("Unlock").disabled:
		return false
	var waiting := await _frame("house_wait_" + language)
	_game.advance(1000)
	await _game.get_tree().process_frame
	await _tap("Unlock")
	if not state.workshop_unlocked or state.room != "workshop" or state.fear != 0:
		return false
	await _tap("House")
	if (
		_button("Unlock").is_visible_in_tree()
		or not _button("KitchenDoor").is_visible_in_tree()
		or not _button("WorkshopDoor").is_visible_in_tree()
		or _button("KitchenDoor").disabled
		or _button("WorkshopDoor").disabled
	):
		return false
	return await _frame("house_open_" + language) and waiting


func _frame(id: String) -> bool:
	for i in 3:
		await _game.get_tree().process_frame
	if _game.size != Vector2(_viewport.size):
		printerr("Overflow in ", id, " at ", _viewport.size)
		return false
	return await Snapshot.check(_viewport, id, true)
