extends "res://tests/functional/episode_case.gd"


func test_waiting_around_settings_and_purchase(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _wait)


func _wait() -> bool:
	_game.options.large = true
	_game.set_language("ru")
	await _game.get_tree().process_frame
	var center := _lamp()
	_game.advance(4999)
	_game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_game.advance(7000)
	_game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	await _tap("Settings")
	_game.advance(7000)
	await _tap("Back")
	if _label("Line") != _game.tr("game.idle_line"):
		return false
	_game.advance(1)
	await _language("English")
	if _label("Line") != _game.tr("game.lamp_nudge") or center != _lamp():
		return false
	await _tap("Flash")
	await _tap("Flash")
	_game.advance(5000)
	if _label("Line") != _game.tr("game.hold_hint"):
		return false
	_touch(center, true)
	_game.advance(5000)
	_touch(center, false)
	await _tap("BuyLamp")
	await _tap("Flash")
	return _label("Line") == _game.tr("game.extra_line") and _game.state.fear == 1
