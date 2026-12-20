extends RefCounted

const MAIN := preload("res://main/main.tscn")
const AUTOMATED := preload("res://tests/fixtures/states/lamp_automated.tres")
const Snapshot := preload("res://tests/screenshots/snapshot.gd")

var _game: GameMain
var _viewport: SubViewport
var _menu: Control


func test_settings_layout_and_input(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	for size in Snapshot.SIZES:
		_viewport = SubViewport.new()
		_viewport.size = size
		tree.root.add_child(_viewport)
		_game = MAIN.instantiate() as GameMain
		_game.manual = true
		_game.state = AUTOMATED.duplicate(true) as GameState
		_viewport.add_child(_game)
		_menu = _game.get_node("%Modal")
		await _layout()
		var passed := await _exercise_settings()
		_viewport.free()
		TranslationServer.set_locale(original)
		if not passed:
			printerr("Settings interaction failed at ", size)
			return false
	return true


func _exercise_settings() -> bool:
	var settings := _game.get_node("%Settings") as Button
	await _click(settings)
	if not _menu.is_visible_in_tree() or not _check_targets():
		return false
	var device := Preferences.resolve("system", OS.get_locale_language())
	if not _button("System").text.contains("Русский" if device == "ru" else "English"):
		return false
	var large := _button("LargeText")
	var motion := _button("ReducedMotion")
	var font_size := large.get_theme_font_size("font_size")
	_swipe(motion)
	var point := motion.get_global_rect().get_center()
	_mouse(point, true)
	_game.set_application_focus(false)
	_game.set_application_focus(true)
	_mouse(point, false)
	if _game.prefs.reduced:
		return false
	await _click(large)
	if not _game.prefs.large or large.get_theme_font_size("font_size") <= font_size:
		return false
	await _click(motion)
	await _click(large)
	if not _game.prefs.reduced or _game.prefs.large:
		return false
	await _click(large)
	return await _switch_languages(settings)


func _switch_languages(settings: Button) -> bool:
	var line := _game.get_node("%Dialogue/Text/Line") as Label
	for language in ["ru", "en"]:
		await _click(_button("Russian" if language == "ru" else "English"))
		if _game.prefs.language != language or TranslationServer.get_locale() != language:
			return false
		if not _check_targets():
			return false
		_game.advance(1000)
		await _click(_button("Done"))
		if _menu.is_visible_in_tree() or line.text != line.tr("game.auto_line"):
			return false
		await _click(settings)
		if not _menu.is_visible_in_tree() or not _game.prefs.large or not _game.prefs.reduced:
			return false
	# A touch at the position of the underlying manual control must not earn any fear.
	var flash := _game.get_node("%Controls/Flash") as Button
	for down in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = flash.get_global_rect().get_center()
		touch.pressed = down
		_viewport.push_input(touch, true)
	return _game.state.fear == 2.0


func _check_targets() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var targets: Array[Rect2] = []
	for item: Button in _menu.find_children("*", "Button", true, false):
		if not item.is_visible_in_tree():
			continue
		var rect := item.get_global_rect()
		if not bounds.encloses(rect) or rect.size.x < 48 or rect.size.y < 48:
			printerr(item.name, " has invalid bounds ", rect)
			return false
		for previous in targets:
			if rect.grow(8).intersects(previous):
				printerr(item.name, " too close to another target ", rect, previous)
				return false
		targets.append(rect)
	return not targets.is_empty()


func _button(id: String) -> Button:
	return _menu.find_child(id, true, false) as Button


func _layout() -> void:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame


func _click(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	_mouse(point, true)
	_mouse(point, false)
	await _layout()


func _swipe(button: Button) -> void:
	var point := button.get_global_rect().get_center()
	_mouse(point, true)
	var drag := InputEventMouseMotion.new()
	drag.relative = Vector2(18, 0)
	drag.position = point + drag.relative
	drag.button_mask = MOUSE_BUTTON_MASK_LEFT
	_viewport.push_input(drag, true)
	_mouse(drag.position, false)


func _mouse(point: Vector2, down: bool) -> void:
	var event := InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.position = point
	event.pressed = down
	_viewport.push_input(event, true)
