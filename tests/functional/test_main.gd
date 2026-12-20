extends RefCounted

const MAIN := preload("res://main/main.tscn")

var _game: GameMain
var _viewport: SubViewport
var _lamp: ActionButton
var _flash: ActionButton
var _buy: ActionButton
var _line: Label


func test_lamp_hold_and_passive_income(tree: SceneTree) -> bool:
	return await _run(tree, _hold_and_automate)


func test_purchase_boundary_language_and_swipe(tree: SceneTree) -> bool:
	return await _run(tree, _purchase_boundary)


func test_purchase_preview_and_cancellation(tree: SceneTree) -> bool:
	return await _run(tree, _preview)


func _preview() -> bool:
	_touch(_flash.get_global_rect().get_center(), true)
	_game.advance(8500)
	_touch(_flash.get_global_rect().get_center(), false)
	var hint := _game.get_node("%Hint") as Label
	var point := _buy.get_global_rect().get_center()
	for language in ["ru", "en"]:
		_game.set_language(language)
		_touch(point, true)
		_game.advance(1000)
		if hint.text != hint.tr("game.buy_preview") % [5, 1] or _game.state.fear != 17.0:
			return false
		_drag(point + Vector2(18, 0))
		_touch(point, false)
		if hint.text != hint.tr("game.buy_hint") % 1 or _game.state.income() != 0.0:
			return false
	_game._status = "game.restored"
	_touch(point, true)
	if hint.text != hint.tr("game.buy_preview") % [5, 1]:
		return false
	_game.set_language("ru")
	_touch(point, false)
	if _game.state.fear != 17.0 or not _buy.visible or hint.text != hint.tr("game.restored"):
		return false
	_tap(_buy)
	return _game.state.fear == 5.0 and _game.state.income() == 1.0 and not _buy.visible


func test_interrupted_holds(tree: SceneTree) -> bool:
	return await _run(tree, _interrupted_holds)


func test_second_tap_advances_dialogue_immediately(tree: SceneTree) -> bool:
	return await _run(tree, _two_taps)


func test_translate_open_dialogue_and_price(tree: SceneTree) -> bool:
	return await _run(tree, _translate_first_line)


func _translate_first_line() -> bool:
	_tap(_lamp)
	for language in ["ru", "en", "ru"]:
		_game.set_language(language)
		await _viewport.get_tree().process_frame
		var name := "Вера" if language == "ru" else "Vera"
		var offer := "Мигать самой" if language == "ru" else "Auto blink"
		if (
			not _line.tr(_line.text).contains(name)
			or not _buy.accessibility_name.begins_with(offer)
		):
			return false
		if (
			not _buy.accessibility_name.contains("12")
			or _game.state.fear != 1.0
			or _game.state.stage != 1
		):
			return false
	return true


func test_reading_does_not_move_lamp_or_advance_dialogue(tree: SceneTree) -> bool:
	return await _run(tree, _reading)


func _reading() -> bool:
	var target := _lamp.get_global_rect()
	var toggle := _game.get_node("%Dialogue/Text/Toggle") as ActionButton
	_tap(_lamp)
	_game.advance(6500)
	await _viewport.get_tree().process_frame
	if _line.is_visible_in_tree() or target != _lamp.get_global_rect():
		return false
	_tap(toggle)
	_game.advance(7000)
	await _viewport.get_tree().process_frame
	if not _shows("game.first_line") or _game.state.fear != 1.0:
		return false
	_tap(toggle)
	await _viewport.get_tree().process_frame
	_tap(_flash)
	return _shows("game.second_line") and target == _lamp.get_global_rect()


func test_debug_session_is_isolated(tree: SceneTree) -> bool:
	return await _run(tree, _debug_session)


func test_options_and_debug_controls(tree: SceneTree) -> bool:
	return await _run(tree, _options)


func _options() -> bool:
	var settings := _game.get_node("%Settings") as Button
	_mouse_click(settings)
	await _viewport.get_tree().process_frame
	var modal := _game.get_node("%Modal") as Control
	if not modal.is_visible_in_tree():
		return false
	var languages := modal.find_children("*", "Button", true, false)
	for item: Button in languages:
		if item.text == "English":
			_mouse_click(item)
	if _game.prefs.language != "en":
		return false
	for item: Button in languages:
		if item.tr(item.text) == "Debug":
			_mouse_click(item)
	await _viewport.get_tree().process_frame
	var fear_button := modal.find_child("Fear100", true, false) as Button
	if not fear_button or not fear_button.is_visible_in_tree():
		return false
	_mouse_click(fear_button)
	return _game.state.fear == 100.0


func _mouse_click(button: Button) -> void:
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.position = button.get_global_rect().get_center()
		click.pressed = down
		_viewport.push_input(click, true)


func _run(tree: SceneTree, scenario: Callable) -> bool:
	var locale := TranslationServer.get_locale()
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(360, 800)
	tree.root.add_child(_viewport)
	_game = MAIN.instantiate() as GameMain
	_game.manual = true
	_viewport.add_child(_game)
	_game.set_language("ru")
	await tree.process_frame
	await tree.process_frame
	_lamp = _game.get_node("%Lamp") as ActionButton
	_flash = _game.get_node("%Controls/Flash") as ActionButton
	_buy = _game.get_node("%Controls/Buy") as ActionButton
	_line = _game.get_node("%Dialogue/Text/Line") as Label
	var passed: Variant = await scenario.call()
	if passed != true:
		printerr("State: ", _game.state.snapshot(), " Dialogue: ", _line.text)
	_viewport.free()
	TranslationServer.set_locale(locale)
	return passed == true


func _hold_and_automate() -> bool:
	var center := _lamp.get_global_rect().get_center()
	_touch(center, true)
	if not _line.tr(_line.text).contains("Вера") or _game.state.fear != 1.0:
		return false
	_game.advance(501)
	if _game.state.stage != 2 or not _shows("game.first_line"):
		return false
	_game.advance(1998)
	var still_reading := _shows("game.first_line")
	_game.advance(1)
	if not still_reading or not _shows("game.second_line"):
		return false
	_game.advance(3500)
	_touch(center, false)
	if _game.state.fear != 12.0 or not _shows("game.second_line"):
		return false
	await _viewport.get_tree().process_frame
	_tap(_buy)
	if _game.state.fear != 0.0 or _game.state.income() != 1.0 or not _shows("game.auto_line"):
		return false
	_game.advance(12000)
	_tap(_buy)
	return _game.state.fear == 12.0 and _game.state.stage == 3


func _purchase_boundary() -> bool:
	var center := _flash.get_global_rect().get_center()
	_touch(center, true)
	_game.advance(5500)
	_touch(center, false)
	_tap(_buy)
	if _game.state.fear != 11.0 or _game.state.stage != 2:
		return false
	_game.set_language("en")
	await _viewport.get_tree().process_frame
	if not _line.tr(_line.text).contains("cup") or _game.state.fear != 11.0:
		return false
	_tap(_flash)
	await _viewport.get_tree().process_frame
	var buy_point := _buy.get_global_rect().get_center()
	_touch(buy_point, true)
	_drag(buy_point + Vector2(18, 0))
	_touch(buy_point, false)
	_touch(buy_point, true)
	_touch(buy_point, false, true)
	if _game.state.fear != 12.0 or _game.state.stage != 2:
		return false
	_tap(_buy)
	return _game.state.fear == 0.0 and _game.state.stage == 3 and _shows("game.auto_line")


func _interrupted_holds() -> bool:
	var center := _lamp.get_global_rect().get_center()
	_touch(center, true)
	_drag(_lamp.get_global_rect().end + Vector2(15, 15))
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
	_game.cancel_input()
	_game.advance(1500)
	_touch(center, false)
	return _game.state.fear == 3.0


func _two_taps() -> bool:
	_tap(_lamp)
	_game.advance(500)
	_tap(_flash)
	return _game.state.fear == 2.0 and _shows("game.second_line")


func _debug_session() -> bool:
	_tap(_lamp)
	var original := _game.state.snapshot()
	_game.debug_command("fear", "1000")
	_game.debug_command("room", "workshop")
	if _game.state.fear != 1001.0 or _game.state.room != "workshop":
		return false
	_game.debug_command("state", "workshop_unlocked")
	if _game.state.room != "workshop" or not _shows("game.radio_line"):
		return false
	_game.debug_command("room", "kitchen")
	_game.debug_command("time", "900000")
	if _game.state.room != "kitchen" or not _game.state.letter or not _shows("game.letter_line"):
		return false
	_game.debug_command("reset", "")
	if _game.state.stage != 0 or _game.state.fear != 0 or _game.state.letter:
		return false
	_game.debug_command("exit", "")
	return _game.state.snapshot() == original


func _shows(key: String) -> bool:
	return _line.is_visible_in_tree() and _line.tr(_line.text) == _line.tr(key)


func _tap(button: ActionButton) -> void:
	var point := button.get_global_rect().get_center()
	_touch(point, true)
	_touch(point, false)


func _touch(point: Vector2, down: bool, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.pressed = down
	event.canceled = canceled
	_viewport.push_input(event, true)


func _drag(point: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = point
	_viewport.push_input(event, true)
