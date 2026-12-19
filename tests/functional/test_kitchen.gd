extends RefCounted

const MAIN := preload("res://main/main.tscn")
const Snapshot := preload("res://tests/screenshots/snapshot.gd")

var _game: Main
var _viewport: SubViewport


func test_lamp_hold_and_cancel(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _hold_and_cancel)


func test_buy_after_language_change_and_swipe(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _buy_after_language_change)


func _at_all_sizes(tree: SceneTree, scenario: Callable) -> bool:
	var original := TranslationServer.get_locale()
	for size in Snapshot.SIZES:
		_viewport = SubViewport.new()
		_viewport.size = size
		tree.root.add_child(_viewport)
		_game = MAIN.instantiate() as Main
		_game.profile = ""
		_viewport.add_child(_game)
		_game.set_process(false)
		await tree.process_frame
		var ok: bool = await scenario.call()
		_viewport.free()
		TranslationServer.set_locale(original)
		if not ok:
			printerr("Kitchen input failed at ", size, " in ", scenario.get_method())
			return false
	return true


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
	await _tap("Flash")
	if _game.state.fear != 1:
		printerr("Lamp and Flash must share a cooldown")
		return false
	_game.advance(500)
	lamp = _lamp()
	_touch(lamp, true)
	if _label("Line") == first_line or _game.state.fear != 2:
		printerr("Expected Nina to react to the second tap")
		return false
	_game.advance(5000)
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
		or not _label("Line").contains("Vera")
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


func _language(language: String) -> void:
	await _tap("Settings")
	await _tap(language)
	await _tap("Back")


func _lamp() -> Vector2:
	var kitchen := _game.find_child("Kitchen", true, false) as Kitchen
	return kitchen.get_global_transform_with_canvas() * kitchen.lamp_center()


func _button(id: String) -> Button:
	return _game.find_child(id, true, false) as Button


func _label(id: String) -> String:
	return (_game.find_child(id, true, false) as Label).text


func _tap(id: String) -> void:
	var point := _button(id).get_global_rect().get_center()
	_touch(point, true)
	_touch(point, false)
	await _game.get_tree().process_frame


func _touch(point: Vector2, pressed: bool, canceled: bool = false, index: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.pressed = pressed
	event.canceled = canceled
	event.index = index
	_viewport.push_input(event, true)


func _drag(point: Vector2, delta: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = point
	event.relative = delta
	_viewport.push_input(event, true)
