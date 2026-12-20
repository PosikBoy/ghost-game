extends RefCounted

const MAIN := preload("res://main/main.tscn")
const Snapshot := preload("res://tests/screenshots/snapshot.gd")

var _game: GameMain
var _viewport: SubViewport
var _lamp: ActionButton
var _line: Label
var _hint: Label


func test_nudges_wait_for_idle_and_stay_in_place(tree: SceneTree) -> bool:
	for size in Snapshot.SIZES:
		for language in ["ru", "en"]:
			if not await _run(tree, size, language, _nudges):
				return false
	return true


func test_buy_blink_and_return(tree: SceneTree) -> bool:
	return await _run(tree, Vector2i(360, 800), "ru", _purchase)


func test_fresh_tap_right_after_purchase(tree: SceneTree) -> bool:
	return await _run(tree, Vector2i(320, 640), "en", _fresh_blink)


func _fresh_blink() -> bool:
	_touch(_lamp, true)
	_game.advance(5600)
	_touch(_lamp, false)
	await _layout()
	var buy := _game.get_node("%Controls/Buy") as ActionButton
	_touch(buy, true)
	_touch(buy, false)
	_touch(_lamp, true)
	if not _shows("game.extra_line", "game.auto_hint"):
		return false
	_game.advance(401)
	_touch(_lamp, false)
	return _game.state.fear == 1.401 and _shows("game.extra_line", "game.auto_hint")


func _run(tree: SceneTree, size: Vector2i, language: String, scenario: Callable) -> bool:
	var original := TranslationServer.get_locale()
	_viewport = SubViewport.new()
	_viewport.size = size
	tree.root.add_child(_viewport)
	_open({}, language)
	await _layout()
	var passed: bool = await scenario.call()
	if not passed:
		printerr(size, " ", language, " ", _game.state.snapshot(), " ", _line.text, " ", _hint.text)
	_viewport.free()
	TranslationServer.set_locale(original)
	return passed


func _open(saved: Dictionary, language: String) -> void:
	_game = MAIN.instantiate() as GameMain
	_game.manual = true
	if not saved.is_empty():
		_game.state.restore(saved)
	_viewport.add_child(_game)
	_game.prefs.large = true
	_game.prefs.reduced = true
	_game.set_language(language)
	_lamp = _game.get_node("%Lamp")
	_line = _game.get_node("%Dialogue/Text/Line")
	_hint = _game.get_node("%Hint")


func _layout() -> void:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame


func _wait_in_settings() -> bool:
	var target := _lamp.get_global_rect()
	_game.advance(4999)
	_game.set_application_focus(false)
	_game.advance(5000)
	_game.set_application_focus(true)
	_game.advance(900000, true)
	(_game.get_node("%Settings") as Button).pressed.emit()
	var menu := _game.get_node("%Modal").get_child(0) as SettingsPanel
	if not menu.is_visible_in_tree():
		return false
	_game.advance(6000)
	menu.closed.emit()
	if not _shows("game.idle_line", "game.flash_gain"):
		return false
	_game.advance(1)
	await _layout()
	_game.advance(6500)
	return _shows("game.lamp_nudge", "game.flash_gain") and target == _lamp.get_global_rect()


func _nudges() -> bool:
	if not await _wait_in_settings():
		return false
	_touch(_lamp, true)
	_touch(_lamp, false)
	if not _shows("game.first_line", "game.flash_gain"):
		return false
	_game.advance(500)
	_touch(_lamp, true)
	_touch(_lamp, false)
	# Losing the test runner window must not pause a manual scenario.
	_game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_game.advance(4999)
	await _layout()
	if not _shows("game.second_line", "game.flash_gain"):
		return false
	var target := _lamp.get_global_rect()
	_game.advance(1)
	await _layout()
	if not _shows("game.second_line", "game.hold_hint") or target != _lamp.get_global_rect():
		return false
	var previous := _hint.tr(_hint.text)
	_game.set_language("en" if _game.prefs.language == "ru" else "ru")
	await _layout()
	if not _shows("game.second_line", "game.hold_hint") or previous == _hint.tr(_hint.text):
		return false
	_touch(_lamp, true)
	_touch(_lamp, false)
	var dismissed := _game.state.fear == 3.0 and _shows("game.second_line", "game.flash_gain")
	_game.advance(6000)
	return (
		dismissed and _hint.text == _hint.tr("game.flash_gain") and not _line.is_visible_in_tree()
	)


func _purchase() -> bool:
	_touch(_lamp, true)
	_game.advance(2499)
	if not _shows("game.first_line", "game.flash_gain"):
		return false
	_game.advance(1)
	if not _shows("game.second_line", "game.flash_gain"):
		return false
	_game.advance(2500)
	var no_advice := _shows("game.second_line", "game.flash_gain")
	_game.advance(1000)
	_touch(_lamp, false)
	if not no_advice or not _shows("game.second_line", "game.buy_hint"):
		return false
	await _layout()
	var buy := _game.get_node("%Controls/Buy") as ActionButton
	_touch(buy, true)
	_touch(buy, false)
	if not _shows("game.auto_line", "game.auto_hint"):
		return false
	await _layout()
	_touch(_lamp, true)
	_touch(_lamp, false)
	if _game.state.fear != 1.0 or not _shows("game.extra_line", "game.auto_hint"):
		return false
	var saved := _game.state.snapshot()
	_game.free()
	_open(saved, "en")
	_game.advance(6000)
	return _game.state.fear == 7.0 and _shows("game.auto_line", "game.auto_hint")


func _shows(line: String, hint: String) -> bool:
	var expected := _hint.tr(hint)
	if hint == "game.buy_hint":
		expected = expected % _game.state.balance.lamp_per_second
	return (
		_line.is_visible_in_tree()
		and _line.tr(_line.text) == _line.tr(line)
		and _hint.is_visible_in_tree()
		and _hint.tr(_hint.text) == expected
	)


func _touch(button: ActionButton, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = button.get_global_rect().get_center()
	event.pressed = down
	_viewport.push_input(event, true)
