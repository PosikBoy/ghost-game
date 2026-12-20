extends "res://tests/functional/episode_case.gd"


func test_unaffordable_tap_and_price_crossing(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _shortfall)


func _start(language: String, fear: float) -> void:
	_game.state = GameState.new()
	_game.state.stage = GameState.AUTOMATED
	_game.state.fear = fear
	_game.options.large = true
	_game.set_language(language)
	await _game.get_tree().process_frame


func _shortfall() -> bool:
	for language in ["ru", "en"]:
		await _start(language, 32.25)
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
		point = _button("QuickSpoon").get_global_rect().get_center()
		_touch(point, true)
		if _game.line.text != _game.tr("shelf.spoon"):
			return false
		_game.advance(1000)
		_touch(point, false)
		if state.spoon or state.fear != 36:
			return false
		await _tap("QuickSpoon")
		if not state.spoon or state.fear != 0 or state.income() != 3 or _game.line.text != previous:
			return false
	return true


func test_preview_cancellation_and_confirmed_price(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _preview)


func _preview() -> bool:
	for language in ["ru", "en"]:
		await _start(language, 100.75)
		var state := _game.state
		state.solved = true
		state.assign_echo("kitchen")
		_game.refresh()
		await _game.get_tree().process_frame
		var previous := _game.line.text
		for reason in ["swipe", "focus", "settings"]:
			if not await _cancel_preview(reason, previous):
				return false
		await _tap("QuickSpoon")
		if not state.spoon or state.fear != 64.75 or _game.line.text != previous:
			return false
		var point := _button("QuickBulb").get_global_rect().get_center()
		_touch(point, true)
		if _game.line.text != _game.tr("shelf.preview") % [4, GameText.rate(7.5)]:
			return false
		_touch(point, false)
		if (
			not state.bulb
			or state.fear != 4.75
			or state.income() != 7.5
			or _game.line.text != previous
		):
			return false
	return true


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
	await _tap("QuickBulb")
	await _language("English")
	var goal := _game.tr("shelf.goal")
	if not _button("QuickBulb").accessibility_name.begins_with(goal):
		return false
	if _button("QuickSpoon").accessibility_name.begins_with(goal):
		return false
	await _tap("Flash")
	await _tap("Reply")
	if _game.state.fear != 9 or not _button("Light").is_visible_in_tree():
		return false
	await _tap("Leave")
	await _start("en", 100)
	if _button("QuickBulb").accessibility_name.begins_with(goal):
		return false
	var spoon := _button("QuickSpoon").get_global_rect().get_center()
	var bulb := _button("QuickBulb").get_global_rect().get_center()
	_touch(spoon, true)
	_touch(bulb, true, false, 1)
	_touch(spoon, false)
	_touch(bulb, false, false, 1)
	return _game.state.spoon and not _game.state.bulb and _game.state.fear == 64
