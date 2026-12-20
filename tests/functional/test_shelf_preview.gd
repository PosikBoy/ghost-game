extends "res://tests/functional/episode_case.gd"


func test_unaffordable_tap_and_price_crossing(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _shortfall)


func _start(language: String, fear: float) -> void:
	_game.state = GameState.new()
	_game.state.stage = GameState.AUTOMATED
	_game.state.fear = fear
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language(language)
	await _game.get_tree().process_frame


func _offers(spoon: String, bulb: String, gain := 2.0, goal := "") -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	for id: String in ["spoon", "bulb"]:
		var item := _button("Quick" + id.capitalize())
		var price := spoon if id == "spoon" else bulb
		var expected: String = "%s %s %s" % [_game.tr("upgrade." + id), price, GameText.rate(gain)]
		if id == goal:
			expected = _game.tr("shelf.goal") + " · " + expected
		var area := item.get_global_rect()
		if (
			not item.is_visible_in_tree()
			or not bounds.encloses(area)
			or area.size.x < 48
			or area.size.y < 48
			or item.disabled != (price == "✓")
			or item.accessibility_name != expected
		):
			printerr("Shelf at ", area, ": expected ", expected, ", got ", item.accessibility_name)
			return false
	return not _button("QuickSpoon").get_global_rect().grow(8).intersects(
		_button("QuickBulb").get_global_rect()
	)


func _shortfall() -> bool:
	for language in ["ru", "en"]:
		await _start(language, 0)
		if not _offers("0/36 ·", "0/60 ·"):
			return false
		_game.advance(32250)
		await _viewport.get_tree().process_frame
		var state := _game.state
		var previous := _game.line.text
		var point := _button("QuickBulb").get_global_rect().get_center()
		_touch(point, true)
		var shown := _game.line.text == _game.tr("shelf.bulb")
		_touch(point, false)
		_game.advance(2999)
		if not shown or _game.line.text != _game.tr("shelf.bulb") or state.bulb:
			return false
		_game.advance(1)
		if _game.line.text != previous or state.fear != 35.25:
			return false
		state.fear = 35
		_game.refresh()
		await _game.get_tree().process_frame
		if not await _cross_price():
			return false
		await _tap("QuickSpoon")
		if (
			not state.spoon
			or state.fear != 0
			or state.income() != 3
			or _game.line.text != previous
			or not _offers("✓", "0/60 ·")
		):
			return false
	return true


func _cross_price() -> bool:
	var spoon := _button("QuickSpoon")
	var area := spoon.get_global_rect()
	_touch(area.get_center(), true)
	if _game.line.text != _game.tr("shelf.spoon"):
		return false
	_game.advance(1000)
	await _viewport.get_tree().process_frame
	var stable := area == spoon.get_global_rect()
	_touch(area.get_center(), false)
	return (
		stable
		and not _game.state.spoon
		and _game.state.fear == 36
		and _offers(_game.tr("game.ready") + " 36", "36/60 ·", 2, "spoon")
	)


func test_preview_cancellation_and_confirmed_price(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _preview)


func _preview() -> bool:
	for language in ["ru", "en"]:
		await _start(language, 60)
		var ready := _game.tr("game.ready")
		if not _offers(ready + " 36", ready + " 60"):
			return false
		var state := _game.state
		state.fear = 100.75
		state.solved = true
		state.assign_echo("kitchen")
		_game.refresh()
		await _game.get_tree().process_frame
		if not _offers(ready + " 36", ready + " 60", 3):
			return false
		var previous := _game.line.text
		for reason in ["swipe", "focus", "settings"]:
			if not await _cancel_preview(reason, previous):
				return false
		await _tap("QuickSpoon")
		if (
			not state.spoon
			or state.fear != 64.75
			or _game.line.text != previous
			or not _offers("✓", ready + " 60", 3)
		):
			return false
		if not await _buy_bulb(previous):
			return false
	return await _restore_owned()


func _buy_bulb(previous: String) -> bool:
	var bulb := _button("QuickBulb")
	var area := bulb.get_global_rect()
	_touch(area.get_center(), true)
	await _viewport.get_tree().process_frame
	var shown: bool = _game.line.text == _game.tr("shelf.preview") % [4, GameText.rate(7.5)]
	var stable := bulb.get_global_rect() == area
	_touch(area.get_center(), false)
	var state := _game.state
	return (
		shown
		and stable
		and state.bulb
		and state.fear == 4.75
		and state.income() == 7.5
		and _game.line.text == previous
		and _offers("✓", "✓", 3)
	)


func _restore_owned() -> bool:
	var path := "user://shelf_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if not SaveGame.new(path + ".json").save(_game.state, 100000):
		return false
	_game.free()
	_game = MAIN.instantiate() as Main
	_game.profile = path
	_game.time_source = func() -> int: return 100000
	_viewport.add_child(_game)
	_game.set_process(false)
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language("ru")
	await _viewport.get_tree().process_frame
	var state := _game.state
	var ok := (
		state.spoon
		and state.bulb
		and state.echo == "kitchen"
		and state.fear == 4.75
		and state.income() == 7.5
		and _offers("✓", "✓", 3)
	)
	_game.free()
	for suffix in [".json", ".json.bak", ".cfg"]:
		if FileAccess.file_exists(path + suffix) and DirAccess.remove_absolute(path + suffix) != OK:
			return false
	return ok


func _cancel_preview(reason: String, previous: String) -> bool:
	var point := _button("QuickSpoon").get_global_rect().get_center()
	_touch(point, true)
	if _game.line.text != _game.tr("shelf.preview") % [64, GameText.rate(4.5)]:
		return false
	match reason:
		"swipe":
			_drag(point + Vector2(18, 0), Vector2(18, 0))
		"focus":
			_game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			_game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		"settings":
			var settings := _button("Settings").get_global_rect().get_center()
			_touch(settings, true, false, 1)
			_touch(settings, false, false, 1)
			await _game.get_tree().process_frame
			if not _button("Back").is_visible_in_tree():
				return false
			_touch(point, false)
			await _tap("Back")
	if reason != "settings":
		_touch(point, false)
	await _game.get_tree().process_frame
	return _game.line.text == previous and _game.state.fear == 100.75 and not _game.state.spoon


func test_switch_goal_then_answer_without_payment(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _switch_goal)


func _switch_goal() -> bool:
	await _start("ru", 8)
	await _tap("QuickSpoon")
	if not _offers("8/36 ·", "8/60 ·", 2, "spoon"):
		return false
	await _tap("QuickBulb")
	await _language("English")
	if TranslationServer.get_locale() != "en" or not _offers("8/36 ·", "8/60 ·", 2, "bulb"):
		return false
	await _tap("Flash")
	await _tap("Reply")
	if _game.state.fear != 9 or not _button("Light").is_visible_in_tree():
		return false
	await _tap("Leave")
	await _start("en", 100)
	if _button("QuickBulb").accessibility_name.begins_with(_game.tr("shelf.goal")):
		return false
	var spoon := _button("QuickSpoon").get_global_rect().get_center()
	var bulb := _button("QuickBulb").get_global_rect().get_center()
	_touch(spoon, true)
	_touch(bulb, true, false, 1)
	_touch(spoon, false)
	_touch(bulb, false, false, 1)
	return _game.state.spoon and not _game.state.bulb and _game.state.fear == 64
