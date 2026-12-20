extends "res://tests/functional/episode_case.gd"

const COSTS: Dictionary[String, int] = {"QuickSpoon": 36, "QuickBulb": 60}


func test_quick_prices_and_cancelled_previews(tree: SceneTree) -> bool:
	var muted := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var passed := await _at_all_sizes(tree, _both, true)
	AudioServer.set_bus_mute(0, muted)
	return passed


func _both() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	var passed := true
	for language in ["ru", "en"]:
		for balance in [36, 60]:
			passed = await _prices(language, balance) and passed
	return passed


func _prices(language: String, balance: int) -> bool:
	var state := GameState.new()
	_game.state = state
	state.stage = GameState.AUTOMATED
	state.add_fear(balance)
	if balance == 60:
		state.solved = true
		state.assign_echo("kitchen")
	_game.set_language(language)
	await _settle()
	if balance == 36:
		await _tap("QuickBulb")
		await _settle()
	var name := "quick_%d_%s" % [balance, language]
	var passed := await Snapshot.check(_viewport, name, true)
	if state.fear != balance or not _fits():
		printerr("Incorrect quick purchase layout ", name, " at ", _viewport.size)
		return false
	var gain := GameText.rate(3 if balance == 60 else 2)
	for id: String in COSTS:
		var title := _button(id).accessibility_name
		var goal := id == "QuickBulb" and balance == 36
		var price := "36/60" if goal else str(COSTS[id])
		if (
			title.begins_with(_game.tr("shelf.goal")) != goal
			or not title.contains(
				_game.tr("upgrade.spoon" if id == "QuickSpoon" else "upgrade.bulb")
			)
			or not title.contains(price)
			or title.contains(_game.tr("game.ready")) == goal
			or not title.contains(gain)
		):
			printerr("Incorrect price, goal or gain ", name, " ", id, " ", title)
			return false
		var expected := _game.tr("shelf.bulb")
		if not goal:
			var income := GameText.rate(4.5 if balance == 60 else 3.0)
			expected = _game.tr("shelf.preview") % [balance - COSTS[id], income]
		if not await _cancel(id, expected):
			printerr("Unstable quick preview ", name, " ", id, " at ", _viewport.size)
			return false
	return passed


func _settle() -> void:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame


func _areas() -> Array[Rect2]:
	return [_button("QuickSpoon").get_global_rect(), _button("QuickBulb").get_global_rect()]


func _fits() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	var ids := ["QuickSpoon", "QuickBulb", "Flash", "Reply"]
	if _game.state.solved:
		ids.append_array(["Shift", "Inspect"])
	for id in ids:
		var button := _button(id)
		var rect := button.get_global_rect()
		if (
			not button.is_visible_in_tree()
			or button.disabled
			or not bounds.encloses(rect)
			or rect.size.x < 48
			or rect.size.y < 48
			or (id in COSTS and rect.size.y != 62)
		):
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				return false
		areas.append(rect)
	return _game.size == bounds.size


func _cancel(id: String, expected: String) -> bool:
	var before := _game.state.snapshot()
	var areas := _areas()
	var point := _button(id).get_global_rect().get_center()
	_touch(point, true)
	await _settle()
	var valid := _game.line.text == expected and _areas() == areas and _fits()
	var delta := Vector2(0, 24)
	_drag(point + delta, delta)
	await _settle()
	valid = valid and _areas() == areas and _game.line.text != expected
	_touch(point + delta, false)
	await _settle()
	return valid and _areas() == areas and _game.state.snapshot() == before
