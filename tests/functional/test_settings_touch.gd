extends RefCounted

const Snapshot := preload("res://tests/screenshots/snapshot.gd")
const MAIN := preload("res://main/main.tscn")

var _game: GameMain
var _viewport: SubViewport
var _menu: SettingsPanel


func test_settings_touch_and_relaunch(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	for size in Snapshot.SIZES:
		for language in ["ru", "en"]:
			var path := "user://test_menu_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
			if FileAccess.file_exists(path):
				return false
			_viewport = SubViewport.new()
			_viewport.size = size
			tree.root.add_child(_viewport)
			var passed := await _session(path, language)
			if not passed:
				printerr("Settings failure ", size, " ", language, " ", _game.state.snapshot())
			_viewport.free()
			TranslationServer.set_locale(original)
			if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
				return false
			if not passed:
				return false
	return true


func _open(path: String) -> void:
	_game = MAIN.instantiate() as GameMain
	_game.manual = true
	_viewport.add_child(_game)
	_game.prefs.load_from(path)
	_game.render_state()
	_menu = _game.get_node("%Modal").get_child(0) as SettingsPanel
	await _layout()


func _session(path: String, language: String) -> bool:
	await _open(path)
	_game.prefs.device_language = "fr_FR"
	_game.prefs.apply()
	await _show_menu()
	var system := _menu.find_children("*", "Button", true, false).front() as Button
	if not system.text.contains("English") or TranslationServer.get_locale() != "en":
		return false
	_tap(_button("game.option_close"))
	_game.set_language("ru" if language == "en" else "en")
	_tap(_game.get_node("%Lamp"))
	var line := _game.get_node("%Dialogue/Text/Line") as Label
	var previous := line.tr(line.text)
	if not await _change_options(language):
		return false
	_tap(_button("game.option_close"))
	await _layout()
	if (
		_menu.is_visible_in_tree()
		or not line.is_visible_in_tree()
		or line.tr(line.text) == previous
	):
		return false
	await _show_menu()
	if not _selected(language) or _game.state.fear != 1.0:
		return false
	_game.free()
	await _open(path)
	await _show_menu()
	if not _selected(language):
		return false
	_tap(_button("game.option_close"))
	_game.state = load("res://tests/fixtures/states/lamp_automated.tres").duplicate(true)
	_game.render_state()
	var before := _game.state.fear
	await _show_menu()
	_game.advance(5000)
	return _menu.is_visible_in_tree() and _game.state.fear == before + 5.0


func _change_options(language: String) -> bool:
	await _show_menu()
	var size_button := _button("game.large_text")
	var normal := size_button.get_theme_font_size("font_size")
	_swipe(size_button)
	if _game.prefs.large or not _geometry():
		return false
	_tap(_button("English" if language == "en" else "Русский"))
	_tap(size_button)
	await _layout()
	if size_button.get_theme_font_size("font_size") <= normal or not _geometry():
		return false
	_tap(_button("game.reduced"))
	await _layout()
	return _selected(language)


func _selected(language: String) -> bool:
	return (
		_game.prefs.large
		and _game.prefs.reduced
		and _game.prefs.language == language
		and TranslationServer.get_locale() == language
	)


func _geometry() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	for button: Button in _menu.find_children("*", "Button", true, false):
		var rect := button.get_global_rect()
		if not bounds.encloses(rect) or rect.size.x < 48 or rect.size.y < 48:
			printerr(button.text, " out of bounds ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr(button.text, " too close ", rect, " ", other)
				return false
		areas.append(rect)
	return true


func _button(key: String) -> Button:
	for button: Button in _menu.find_children("*", "Button", true, false):
		if button.text == key:
			return button
	return null


func _show_menu() -> void:
	(_game.get_node("%Settings") as Button).pressed.emit()
	await _layout()


func _layout() -> void:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame


func _tap(button: Button) -> void:
	var position := button.get_global_rect().get_center()
	_touch(position, true)
	_touch(position, false)


func _swipe(button: Button) -> void:
	var center := button.get_global_rect().get_center()
	_touch(center, true)
	var drag := InputEventScreenDrag.new()
	drag.position = center + Vector2(30, 0)
	_viewport.push_input(drag, true)
	_touch(center, false)


func _touch(position: Vector2, down: bool) -> void:
	var touch := InputEventScreenTouch.new()
	touch.position = position
	touch.pressed = down
	_viewport.push_input(touch, true)
