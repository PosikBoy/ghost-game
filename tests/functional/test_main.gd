extends "res://tests/functional/episode_case.gd"


func test_lamp_hold_and_passive_income(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _hold_and_automate)


func test_purchase_boundary_language_and_swipe(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _purchase_boundary)


func test_held_lamp_purchase_ignores_second_flash(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _purchase_first)


func test_held_flash_rejects_second_lamp_purchase(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _flash_first)


func test_interrupted_holds(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _interrupted_holds)


func test_second_tap_advances_dialogue_immediately(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _two_taps)


func test_translate_open_dialogue_and_price(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _translate_first_line)


func test_debug_session_is_isolated(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _debug_session)


func test_options_and_debug_controls(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _options)


func _options() -> bool:
	_game.set_language("ru")
	await _mouse_click("Settings")
	if not (_game.find_child("SettingsView", true, false) as Control).is_visible_in_tree():
		return false
	await _mouse_click("English")
	if _game.options.language != "en":
		return false
	await _mouse_click("Debug")
	if not _button("Fear100").is_visible_in_tree():
		return false
	await _mouse_click("Fear100")
	return _game.state.fear == 100.0


func _mouse_click(id: String) -> void:
	var point := _button(id).get_global_rect().get_center()
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = point
		click.pressed = down
		_viewport.push_input(click, true)
	await _viewport.get_tree().process_frame


func _translate_first_line() -> bool:
	_game.set_language("ru")
	await _tap("Lamp")
	for language in ["ru", "en", "ru"]:
		_game.set_language(language)
		await _viewport.get_tree().process_frame
		var resident := "Вера" if language == "ru" else "Vera"
		var offer := "Мигать самой" if language == "ru" else "Auto blink"
		var price := _button("BuyLamp").text
		if not _label("Line").contains(resident) or not price.contains(offer):
			return false
		if not price.contains("12") or _game.state.fear != 1.0 or _game.state.stage != 1:
			return false
	return true


func _hold_and_automate() -> bool:
	_game.set_language("ru")
	await _viewport.get_tree().process_frame
	var center := _lamp()
	_touch(center, true)
	if not _shows("game.first_line") or _game.state.fear != 1.0:
		return false
	for interval in [501, 1998]:
		_game.advance(interval)
		await _viewport.get_tree().process_frame
		if _game.state.stage != 2 or not _shows("game.first_line") or _lamp() != center:
			printerr("Dialogue or lamp moved at ", _game.state.elapsed_ms, " ms")
			return false
	_game.advance(3501)
	_touch(center, false)
	await _viewport.get_tree().process_frame
	if _game.state.fear != 12.0 or not _shows("game.second_line") or _lamp() != center:
		return false
	var buy := _button("BuyLamp").get_global_rect().get_center()
	await _tap("BuyLamp")
	if _game.state.fear != 0.0 or _game.state.income() != 1.0 or not _shows("game.auto_line"):
		return false
	if _button("BuyLamp").is_visible_in_tree() or not _button("Reply").is_visible_in_tree():
		return false
	_game.advance(12000)
	_touch(buy, true)
	_touch(buy, false)
	return _game.state.fear == 12.0 and _game.state.stage == 3


func _purchase_boundary() -> bool:
	_game.set_language("ru")
	await _viewport.get_tree().process_frame
	if not _initial_offer():
		printerr(
			"Incorrect initial rate or offer: ", _label("Rate"), " / ", _button("BuyLamp").text
		)
		return false
	var center := _button("Flash").get_global_rect().get_center()
	_touch(center, true)
	_game.advance(3500)
	if _game.state.fear != 7 or not _button("BuyLamp").text.contains("7/12"):
		return false
	_game.advance(2000)
	_touch(center, false)
	await _tap("BuyLamp")
	if _game.state.fear != 11 or not _button("BuyLamp").text.contains("11/12"):
		return false
	_game.set_language("en")
	await _viewport.get_tree().process_frame
	if not _label("Line").contains("cup") or _game.state.fear != 11.0:
		return false
	await _tap("Flash")
	if _button("BuyLamp").disabled or not _button("BuyLamp").text.contains("12/12"):
		return false
	return await _buy_after_canceled_actions()


func _buy_after_canceled_actions() -> bool:
	var point := _button("BuyLamp").get_global_rect().get_center()
	_touch(point, true)
	_drag(point + Vector2(18, 0), Vector2(18, 0))
	_touch(point, false)
	_touch(point, true)
	_touch(point, false, true)
	if _game.state.fear != 12.0 or _game.state.stage != 2:
		return false
	await _tap("BuyLamp")
	return _game.state.fear == 0.0 and _game.state.stage == 3 and _shows("game.auto_line")


func _earn_seventeen() -> bool:
	var point := _lamp()
	_touch(point, true)
	_game.advance(8500)
	_touch(point, false)
	await _viewport.get_tree().process_frame
	return _game.state.fear == 17 and not _button("BuyLamp").disabled


func _purchase_first() -> bool:
	if not await _earn_seventeen():
		return false
	var buy := _button("BuyLamp")
	var point := buy.get_global_rect().get_center()
	var flash := _button("Flash").get_global_rect().get_center()
	_touch(point, true)
	var preview := buy.tr("game.buy_preview") % [5, 1]
	if not buy.text.contains(preview):
		return false
	_touch(flash, true, false, 1)
	_touch(flash, false, false, 1)
	if _game.state.fear != 17 or not buy.text.contains(preview):
		printerr("Second finger changed purchase preview: ", _game.state.fear, " / ", buy.text)
		return false
	_touch(point, false)
	return _game.state.fear == 5 and _game.state.income() == 1


func _flash_first() -> bool:
	if not await _earn_seventeen():
		return false
	var flash := _button("Flash").get_global_rect().get_center()
	var buy := _button("BuyLamp").get_global_rect().get_center()
	_touch(flash, true)
	_touch(buy, true, false, 1)
	_touch(flash, false)
	_touch(buy, false, false, 1)
	if _game.state.fear != 18 or _game.state.income() != 0:
		printerr("Second finger bought lamp: ", _game.state.fear, " / ", _game.state.income())
		return false
	await _tap("BuyLamp")
	return _game.state.fear == 6 and _game.state.income() == 1


func _initial_offer() -> bool:
	var offer := _button("BuyLamp")
	return (
		_game.state.fear == 0
		and _label("Rate").contains("+0/с")
		and offer.is_visible_in_tree()
		and offer.disabled
		and offer.text.contains("Мигать самой")
		and offer.text.contains("12")
		and offer.text.contains("+1/с")
	)


func _interrupted_holds() -> bool:
	_game.set_language("ru")
	var center := _lamp()
	var outside := _button("Lamp").get_global_rect().end + Vector2(15, 15)
	_touch(center, true)
	_drag(outside, outside - center)
	_game.advance(1500)
	_touch(center, false)
	if _game.state.fear != 1.0:
		return false
	_touch(center, true)
	_touch(center, false, true)
	_game.advance(1500)
	if _game.state.fear != 2.0:
		return false
	_touch(center, true)
	_game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_game.advance(1500)
	_touch(center, false)
	return _game.state.fear == 3.0


func _two_taps() -> bool:
	_game.set_language("ru")
	await _tap("Lamp")
	_game.advance(500)
	await _tap("Flash")
	return _game.state.fear == 2.0 and _shows("game.second_line")


func _debug_session() -> bool:
	_game.set_language("ru")
	await _tap("Lamp")
	var original := _game.state.snapshot()
	_game.debug_command("fear", "1000")
	_game.debug_command("room", "workshop")
	if _game.state.fear != 1001.0 or _game.state.room != "workshop":
		return false
	_game.debug_command("state", "workshop_unlocked")
	if _game.state.room != "workshop" or not _shows("radio.request"):
		return false
	_game.debug_command("room", "kitchen")
	_game.debug_command("time", "900000")
	if (
		_game.state.room != "kitchen"
		or not _game.state.letter
		or _shows("game.letter_line")
		or _game.state.letter_read
		or not _button("Journal").visible
	):
		return false
	_game.debug_command("reset", "")
	if _game.state.stage != 0 or _game.state.fear != 0 or _game.state.letter:
		return false
	_game.debug_command("exit", "")
	return _game.state.snapshot() == original


func _shows(key: String) -> bool:
	var line := _game.find_child("Line", true, false) as Label
	return line.is_visible_in_tree() and line.text == line.tr(key)
