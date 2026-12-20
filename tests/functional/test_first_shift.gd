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
	if not _line("game.extra_line") or _game.state.fear != 1:
		return false
	await _tap("Reply")
	await _tap("Light")
	_game.advance(4000)
	return _line("knock.request") and _game.state.nina.draft == PackedStringArray(["light"])


func test_extra_blink_and_immediate_reply(tree: SceneTree) -> bool:
	var muted := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var ok := true
	for language in ["ru", "en"]:
		ok = await _at_all_sizes(tree, _active_time.bind(language)) and ok
		ok = await _at_all_sizes(tree, _quick_reply.bind(language)) and ok
	AudioServer.set_bus_mute(0, muted)
	return ok


func _line(key: String) -> bool:
	return _game.line.is_visible_in_tree() and _game.line.text == _game.tr(key)


func _first_extra(language: String) -> bool:
	_game.options.large = true
	_game.options.reduced = true
	_game.state.add_fear(12)
	_game.set_language(language)
	await _viewport.get_tree().process_frame
	await _tap("BuyLamp")
	if _game.state.fear != 0 or _game.state.income() != 1 or not _line("game.auto_line"):
		return false
	await _tap("Flash")
	return _game.state.fear == 1 and _line("game.extra_line")


func _active_time(language: String) -> bool:
	if not await _first_extra(language):
		return false
	_game.advance(1000)
	await _tap("Flash")
	await _tap("Settings")
	_game.advance(5000)
	await _tap("English" if language == "ru" else "Russian")
	await _tap("Back")
	if _game.options.language == language or not _line("game.extra_line"):
		return false
	await _tap("Shop")
	_game.advance(5000)
	await _tap("Done")
	_game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_game.advance(5000)
	_game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_game.time_source = func() -> int: return 100000
	_game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_game.time_source = func() -> int: return 105000
	_game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	if _game.state.fear != 23 or not _line("game.extra_line"):
		return false
	# Three seconds of holding add six manual flashes and three passive points.
	var lamp := _lamp()
	_touch(lamp, true)
	_game.advance(2999)
	var before := _line("game.extra_line") and _game.state.fear == 31.999
	_game.advance(1)
	_touch(lamp, false)
	await _viewport.get_tree().process_frame
	if not before or not _line("game.auto_line") or _game.state.fear != 32:
		return false
	await _tap("Flash")
	return _line("game.auto_line") and _game.state.fear == 33 and _game.state.income() == 1


func _quick_reply(language: String) -> bool:
	if not await _first_extra(language):
		return false
	await _tap("Reply")
	if not _game.state.answering or not _line("knock.request") or not _empty_slots():
		return false
	for id in ["Light", "Knock", "Send"]:
		await _tap(id)
	if not _game.state.solved or not _line("game.solved_line") or _game.state.fear != 1:
		return false
	await _tap("Inspect")
	_game.advance(4000)
	if not _line("knock.clue"):
		return false
	await _tap("Inspect")
	return _line("game.solved_line") and _game.state.fear == 5
