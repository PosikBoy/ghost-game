extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/radio_trial.gd")


func test_radio_trial(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _compare, true)


func _compare() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for language in ["ru", "en"]:
		for variant in [false, true]:
			Trial.start(_game, variant, language)
			await _game.get_tree().process_frame
			await _game.get_tree().process_frame
			if not variant and not await _frame("r31_ready_" + language):
				return false
			var rect := _button("Bulb").get_global_rect()
			var price := Vector2(rect.end.x - 42, rect.get_center().y)
			_touch(price, true)
			var mode := "r31_b_" if variant else "r31_a_"
			if not await _frame(mode + language):
				return false
			_game.advance(2000)
			if variant and not await _frame("r31_hold_" + language):
				return false
			if rect != _button("Bulb").get_global_rect():
				printerr("Light moved under the pointer")
				return false
			_touch(price, false)
			if not _game.state.bulb or _game.state.fear != 36:
				return false
	return true


func _frame(id: String) -> bool:
	await _game.get_tree().process_frame
	await _game.get_tree().process_frame
	var bounds := Rect2(Vector2.ZERO, _viewport.size)
	for key in ["RadioPrice", "DoorETA", "RadioETA", "RadioHelp", "ShopGoal", "Bulb"]:
		var item := _game.find_child(key, true, false) as Control
		if item.is_visible_in_tree() and not bounds.encloses(item.get_global_rect()):
			printerr("R31 overflow ", id, " ", key)
			return false
	if _game.size != bounds.size:
		printerr("R31 size ", id, " ", _game.size, " ", bounds)
		return false
	return await Snapshot.check(_viewport, id, true)
