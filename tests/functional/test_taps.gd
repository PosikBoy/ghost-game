extends RefCounted

const MAIN := preload("res://main/main.tscn")
const Snapshot := preload("res://tests/screenshots/snapshot.gd")

var _game: GameMain
var _viewport: SubViewport
var _lamp: ActionButton
var _flash: ActionButton
var _manual: Label
var _auto: Label
var _trace: Array[String] = []


func test_four_fast_taps_without_duplicates(tree: SceneTree) -> bool:
	for pattern in ["lamp", "switch", "mixed"]:
		if not await _run(tree, pattern, _burst.bind(pattern)):
			return false
	return true


func test_hold_release_then_five_seconds_idle(tree: SceneTree) -> bool:
	return await _run(tree, "hold", _hold_and_buy)


func test_fractional_gain_near_header_and_automation(tree: SceneTree) -> bool:
	return await _run(tree, "fraction", _fractional)


func _fractional() -> bool:
	_game.state.balance = _game.state.balance.duplicate()
	_game.state.balance.lamp_per_second = 5
	_game.state.stage = GameState.AUTOMATED
	_game.render_state()
	_game.advance(1000)
	var rect := _lamp.get_global_rect()
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = Vector2(rect.end.x - 1, rect.position.y + 1)
		event.pressed = down
		_viewport.push_input(event, true)
	await _viewport.get_tree().process_frame
	var header := _game.get_node("%Header") as Control
	var amount := "+1,25" if _game.prefs.language == "ru" else "+1.25"
	return (
		_game.state.fear == 6.25
		and _manual.text == amount
		and _auto.text == "+5"
		and not _manual.get_global_rect().intersects(header.get_global_rect())
		and not _auto.get_global_rect().intersects(_manual.get_global_rect())
	)


func test_focus_pause_and_settings_stop_repeats(tree: SceneTree) -> bool:
	return await _run(tree, "interruptions", _interruptions)


func _run(tree: SceneTree, description: String, scenario: Callable) -> bool:
	var original := TranslationServer.get_locale()
	for size in Snapshot.SIZES:
		for language in ["ru", "en"]:
			_viewport = SubViewport.new()
			_viewport.size = size
			tree.root.add_child(_viewport)
			_game = MAIN.instantiate() as GameMain
			_game.manual = true
			_viewport.add_child(_game)
			_game.prefs.large = true
			_game.prefs.reduced = size.x != 360
			_game.set_language(language)
			await tree.process_frame
			await tree.process_frame
			_lamp = _game.get_node("%Lamp")
			_flash = _game.get_node("%Controls/Flash")
			_manual = _game.get_node("%ManualGain")
			_auto = _game.get_node("%AutoGain")
			_trace.clear()
			var passed: bool = await scenario.call()
			if not passed:
				printerr(
					description,
					" ",
					size,
					" ",
					language,
					" ",
					_trace,
					" ",
					_game.state.snapshot(),
					" ",
					_manual.text,
					" ",
					_auto.text
				)
			elif size.x == 360 and not _trace.is_empty():
				print("P02 ", description, " ", language, " ms/fear ", " ".join(_trace))
			_viewport.free()
			TranslationServer.set_locale(original)
			if not passed:
				return false
	return true


func _burst(pattern: String) -> bool:
	_click(_lamp, InputEvent.DEVICE_ID_EMULATION)
	if _game.state.fear != 0 or _manual.visible:
		return false
	for i in range(4):
		if i > 0:
			_game.advance(150)
		var upper := pattern == "lamp" or (pattern == "mixed" and i % 2 == 0)
		var target := _lamp if upper else _flash
		var other := _flash if upper else _lamp
		_touch(target, true)
		if i == 3:
			_touch(other, true, 1)
		await _viewport.get_tree().process_frame
		_touch(target, false)
		if i == 3:
			_touch(other, false, 1)
		_mark()
		if not _manual.is_visible_in_tree() or _manual.text != "+%d" % (i + 1):
			return false
		if _game.state.fear != i + 1 or _auto.visible:
			return false
	_game.advance(1500)
	return _game.state.fear == 4 and not _manual.visible


func _hold_and_buy() -> bool:
	_touch(_flash, true)
	_mark()
	if _game.state.fear != 1 or not _manual.is_visible_in_tree() or _manual.text != "+1":
		return false
	# Each repeat is credited on the first frame past its 500 ms boundary.
	_game.advance(1)
	for expected in range(2, 13):
		_game.advance(500)
		if _game.state.fear != expected or not _manual.is_visible_in_tree():
			return false
		if expected in [2, 12]:
			_mark()
	_game.advance(499)
	_touch(_flash, false)
	_mark()
	var buy := _game.get_node("%Controls/Buy") as ActionButton
	if _game.state.fear != 12 or buy.disabled:
		return false
	_touch(buy, true)
	_touch(buy, false)
	return _idle_income()


func _idle_income() -> bool:
	_mark()
	if _game.state.fear != 0 or _auto.visible:
		return false
	_game.advance(999)
	if _auto.visible or _manual.visible:
		return false
	_game.advance(1)
	_mark()
	if _game.state.fear != 1 or not _auto.is_visible_in_tree() or _auto.text != "+1":
		return false
	_game.advance(4000)
	_mark()
	return _game.state.fear == 5 and not _manual.visible


func _interruptions() -> bool:
	_touch(_lamp, true)
	_game.set_application_focus(false)
	_game.advance(1500)
	_touch(_lamp, false)
	if _game.state.fear != 1 or _manual.visible:
		return false
	_game.set_application_focus(true)
	_touch(_flash, true)
	_game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_game.advance(1500)
	_touch(_flash, false)
	if _game.state.fear != 2 or _manual.visible:
		return false
	_touch(_lamp, true)
	_click(_game.get_node("%Settings"))
	_game.advance(1500)
	_touch(_lamp, false)
	var modal := _game.get_node("%Modal") as Control
	if not modal.is_visible_in_tree() or _game.state.fear != 3:
		return false
	await _viewport.get_tree().process_frame
	for button: Button in modal.find_children("*", "Button", true, false):
		if button.tr(button.text) == button.tr("game.option_close"):
			_click(button)
	_game.advance(1500)
	if modal.is_visible_in_tree() or _manual.visible or _game.state.fear != 3:
		return false
	_touch(_flash, true)
	_touch(_flash, false)
	return _game.state.fear == 4 and _manual.text == "+1"


func _mark() -> void:
	_trace.append("%d/%d" % [_game.state.elapsed_ms, _game.state.fear])


func _touch(button: ActionButton, down: bool, index := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = button.get_global_rect().get_center()
	event.index = index
	event.pressed = down
	_viewport.push_input(event, true)


func _click(button: Button, device := 0) -> void:
	for down in [true, false]:
		var click := InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.device = device
		click.position = button.get_global_rect().get_center()
		click.pressed = down
		_viewport.push_input(click, true)
