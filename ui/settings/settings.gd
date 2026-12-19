class_name SettingsPanel
extends PanelContainer

signal changed
signal closed

var _options: Preferences
var _languages := ButtonGroup.new()
var _system: Button
var _motion: Button
var _large: Button


func setup(options: Preferences, debug: Callable) -> void:
	_options = options
	add_theme_stylebox_override("panel", Palette.box(Palette.SURFACE, 20, 16))
	var column := VBoxContainer.new()
	add_child(column)
	var title := Label.new()
	title.text = "game.options"
	title.theme_type_variation = "Title"
	column.add_child(title)
	var languages := VBoxContainer.new()
	column.add_child(languages)
	for language in ["system", "ru", "en"]:
		var label: String = {"system": "game.system", "ru": "Русский", "en": "English"}[language]
		var item := _button(languages, label, _change_language.bind(language))
		item.button_group = _languages
		item.toggle_mode = true
		item.button_pressed = language == options.language
		if language == "system":
			_system = item
	_large = _button(column, "game.large_text", _change_size)
	_large.toggle_mode = true
	_large.button_pressed = options.large
	_motion = _button(column, "game.reduced", _change_motion)
	_motion.toggle_mode = true
	_motion.button_pressed = options.reduced
	if OS.is_debug_build() and debug.is_valid():
		_button(column, "game.debug", debug)
	Palette.button(_button(column, "game.option_close", closed.emit), Palette.GOLD, Palette.NIGHT)
	_refresh()


func _button(container: Container, title: String, action: Callable) -> Button:
	var item := Button.new()
	item.custom_minimum_size.y = 48
	item.text = title
	item.pressed.connect(action)
	container.add_child(item)
	return item


func _change_language(language: String) -> void:
	_options.language = language
	changed.emit()
	_refresh()


func _change_size() -> void:
	_options.large = _large.button_pressed
	changed.emit()
	_refresh()


func _change_motion() -> void:
	_options.reduced = _motion.button_pressed
	changed.emit()
	_refresh()


func _refresh() -> void:
	var buttons := _languages.get_buttons()
	buttons.append(_large)
	buttons.append(_motion)
	for item: Button in buttons:
		if item.button_pressed:
			Palette.button(item, Palette.MINT, Palette.NIGHT)
		else:
			Palette.button(item, Palette.PLUM, Palette.LIGHT)
