extends "res://tests/functional/episode_case.gd"


func test_door_reading(tree: SceneTree) -> bool:
	for language: String in ["ru", "en"]:
		for keep: bool in [false, true]:
			if not await _at_all_sizes(tree, _knock.bind(language, keep), true):
				printerr("Door reading failed in ", language, ", keep reply = ", keep)
				return false
	return true


func _knock(language: String, keep: bool) -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	_game.house.keep_reply_on_door = keep
	var state := _game.state
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.add_fear(120)
	_game.set_language(language)
	await _game.get_tree().process_frame
	await _tap("House")
	if (
		not _game.house.visible
		or state.fear != 120
		or state.income() != 1.0
		or not state.echo.is_empty()
	):
		return false
	await _tap("WorkshopDoor")
	_game.advance(2999)
	if _label("DoorNotice") != _game.tr("house.reply"):
		return false
	if keep and not await _frame("reading_reply_" + language):
		return false
	_game.advance(1)
	var action := "house.reply" if keep else "house.knock"
	var door := _button("WorkshopDoor")
	if (
		not door.is_visible_in_tree()
		or not door.text.begins_with(_game.tr("game.workshop") + "\n")
		or door.text.replace("\n", " ") != _game.tr("game.workshop") + " " + _game.tr(action)
		or _label("DoorNotice") != _game.tr("shift.none")
		or not _button("Unlock").is_visible_in_tree()
		or _button("Unlock").disabled
		or state.workshop_unlocked
		or state.room != "kitchen"
		or state.fear != 123
	):
		return false
	return await _frame(("reading_b_" if keep else "reading_a_") + language)


func _frame(label: String) -> bool:
	await _game.get_tree().process_frame
	await _game.get_tree().process_frame
	if _game.size != Vector2(_viewport.size):
		printerr("Overflow ", label, " ", _game.size)
		return false
	return await Snapshot.check(_viewport, label, true)
