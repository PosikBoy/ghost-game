extends "res://tests/functional/episode_case.gd"


func test_lamp_hold_and_cancel(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _hold_and_cancel)


func test_buy_after_language_change_and_swipe(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _buy_after_language_change)


func _hold_and_cancel() -> bool:
	await _language("Russian")
	var lamp := _lamp()
	_touch(lamp, true)
	_game.advance(501)
	if _game.state.fear != 2 or not _label("Line").contains("Вера"):
		printerr("Expected Nina to recognise Vera after two impulses: ", _label("Line"))
		return false
	var other := _button("Flash").get_global_rect().get_center()
	_touch(other, true, false, 1)
	_touch(other, false, false, 1)
	_game.advance(5499)
	_touch(lamp, false)
	_game.advance(1000)
	if _game.state.fear != 12:
		printerr("Expected 12 after a six-second hold, got ", _game.state.fear)
		return false

	var flash := _button("Flash").get_global_rect().get_center()
	_touch(flash, true)
	_touch(flash, false, true)
	_game.advance(2000)
	return _game.state.fear == 13


func _buy_after_language_change() -> bool:
	await _language("Russian")
	var lamp := _lamp()
	_touch(lamp, true)
	_touch(lamp, false)
	var first_line := _label("Line")
	_game.advance(150)
	await _tap("Flash")
	if _label("Line") == first_line or _game.state.fear != 2:
		printerr("Expected Nina to react to the second quick tap")
		return false
	lamp = _lamp()
	_touch(lamp, true)
	_game.advance(4500)
	_touch(lamp, false)
	await _tap("BuyLamp")
	if _game.state.fear != 11 or _game.state.income() != 0:
		printerr("Automation should be unavailable at 11")
		return false

	return await _purchase_in_english()


func _purchase_in_english() -> bool:
	var russian_line := _label("Line")
	var russian_price := _button("BuyLamp").text
	await _language("English")
	var price := _button("BuyLamp").text
	if (
		_game.state.fear != 11
		or _label("Line") == russian_line
		or not russian_line.contains("чашку")
		or not _label("Line").contains("cup")
		or price == russian_price
		or not price.contains("12")
		or not russian_price.contains("12")
	):
		printerr("Language switch at 11 failed: ", _label("Line"), " / ", price)
		return false

	await _tap("Flash")
	var buy := _button("BuyLamp").get_global_rect().get_center()
	_touch(buy, true)
	var offset := Vector2(0, -80)
	_drag(buy + offset, offset)
	_drag(buy, -offset)
	_touch(buy, false)
	if _game.state.fear != 12 or _game.state.income() != 0:
		printerr("A drag back to the price must not buy the lamp")
		return false

	await _tap("BuyLamp")
	if _game.state.fear != 0 or not _label("Rate").contains("+1/s"):
		printerr("Missing purchase feedback: ", _label("Rate"))
		return false
	_game.advance(12000)
	_touch(buy, true)
	_touch(buy, false)
	return _game.state.fear == 12 and _game.state.income() == 1


func test_read_and_preview_without_losing_progress(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _read_and_preview)


func _read_and_preview() -> bool:
	var target := _lamp()
	await _tap("Lamp")
	_game.advance(6500)
	if _game.speech.visible:
		return false
	await _tap("Read")
	_game.advance(7000)
	if not _game.speech.visible or _label("Line") != _game.tr("game.first_line"):
		return false
	await _tap("Read")
	await _tap("Flash")
	if _game.state.fear != 2 or not _game.speech.visible or _lamp() != target:
		return false
	_touch(target, true)
	_game.advance(7500)
	_touch(target, false)
	await _game.get_tree().process_frame
	for language in ["ru", "en"]:
		_game.set_language(language)
		var point := _button("BuyLamp").get_global_rect().get_center()
		_touch(point, true)
		_game.advance(1000)
		var preview := _game.tr("game.buy_preview") % [5, 1]
		if not _button("BuyLamp").text.contains(preview) or _game.state.fear != 17:
			return false
		_drag(point + Vector2(18, 0), Vector2(18, 0))
		_touch(point, false)
		if _button("BuyLamp").text.contains(preview) or _game.state.income() != 0:
			return false
	await _tap("BuyLamp")
	return _game.state.fear == 5 and _game.state.income() == 1
