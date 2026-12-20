extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/upstairs.gd")


func test_upstairs_trial(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _frames, true)


func _frames() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for language in ["ru", "en"]:
		Trial.start(_game, false, language)
		_game.advance(20000)
		if not await _frame("r41_control_" + language, "ShopGoal", 120):
			return false

		if not await _visit_floor(language):
			return false

		Trial.start(_game, true, language)
		_game.advance(840000)
		if not _game.state.letter or _game.state.letter_read:
			return false
		if not await _frame("r41_letter_" + language, "ViewFloor", 1350):
			return false
	return true


func _visit_floor(language: String) -> bool:
	Trial.start(_game, true, language)
	_game.advance(20000)
	if not await _frame("r41_floor_" + language, "ViewFloor", 120):
		return false
	await _tap("ViewFloor")
	if not _game.house.is_visible_in_tree() or _game.state.workshop_unlocked:
		return false
	return await _frame("r41_house_" + language, "Unlock", 120)


func _frame(id: String, target: String, balance: int) -> bool:
	for i in 3:
		await _game.get_tree().process_frame
	var control := _game.find_child(target, true, false) as Control
	if not control or not control.is_visible_in_tree() or _game.state.fear != balance:
		printerr(id, ": expected ", target, " at ", balance, ", got ", _game.state.fear)
		return false
	var screen := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var rect := control.get_global_rect()
	if _game.size != screen.size or not screen.encloses(rect):
		printerr(id, ": overflow ", _game.size, " / ", target, " ", rect, " on ", screen)
		return false
	if control is Button and (rect.size.x < 48 or rect.size.y < 48):
		printerr(id, ": undersized target ", target, " ", rect)
		return false
	return await Snapshot.check(_viewport, id, true)
