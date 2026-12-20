class_name SettingsPanel
extends PanelContainer

signal changed
signal closed

const Art := preload("res://ui/settings/settings_art.gd")
const LANGUAGE_NAMES := {"ru": "Русский", "en": "English"}

var _options: Preferences
var _title: Label
var _shift: Label
var _language: Label
var _system: ActionButton
var _languages: Dictionary[String, ActionButton] = {}
var _buttons: Array[ActionButton] = []


func setup(options: Preferences, debug: Callable) -> void:
	_options = options
	var paper := Palette.box(Palette.PAPER, 8, 16)
	paper.border_color = Palette.PLUM
	paper.set_border_width_all(4)
	paper.shadow_color = Palette.NIGHT
	paper.shadow_offset = Vector2(0, 6)
	paper.shadow_size = 1
	add_theme_stylebox_override("panel", paper)
	var column := VBoxContainer.new()
	add_child(column)
	_header(column)
	_divider(column)
	_language = _label(column, "game.language")
	_system = _choice(column, "System", "system")
	var row := HBoxContainer.new()
	column.add_child(row)
	_choice(row, "Russian", "ru")
	_choice(row, "English", "en")
	_divider(column)
	_switch(column, "LargeText", "game.large_text", _change_size)
	_switch(column, "ReducedMotion", "game.reduced", _change_motion)
	_divider(column)
	var footer := HBoxContainer.new()
	column.add_child(footer)
	if OS.is_debug_build() and debug.is_valid():
		_button(footer, "Debug", "game.debug", debug)
	var done := _button(footer, "Done", "game.option_close", closed.emit)
	done.size_flags_stretch_ratio = 1.7
	_style(done, Palette.GOLD, Palette.PLUM, 8, 8)
	visibility_changed.connect(_refresh)
	_refresh()


func _header(column: Container) -> void:
	var header := HBoxContainer.new()
	column.add_child(header)
	var labels := VBoxContainer.new()
	labels.size_flags_horizontal = SIZE_EXPAND_FILL
	labels.size_flags_vertical = SIZE_SHRINK_CENTER
	labels.add_theme_constant_override("separation", 0)
	header.add_child(labels)
	_shift = _label(labels, "game.shift_label")
	_shift.add_theme_color_override("font_color", Color("#883951"))
	_title = _label(labels, "game.options")
	var ghost := Control.new()
	ghost.custom_minimum_size = Vector2(78, 60)
	ghost.mouse_filter = MOUSE_FILTER_IGNORE
	header.add_child(ghost)
	ghost.draw.connect(Art.mascot.bind(ghost))


func _label(parent: Container, key: String) -> Label:
	var label := Label.new()
	label.text = key
	label.theme_type_variation = "Title"
	label.add_theme_color_override("font_color", Palette.PLUM)
	parent.add_child(label)
	return label


func _divider(column: Container) -> void:
	var line := Control.new()
	line.custom_minimum_size.y = 2
	line.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(line)
	line.draw.connect(Art.perforation.bind(line))


func _choice(parent: Container, id: String, locale: String) -> ActionButton:
	var label: String = LANGUAGE_NAMES.get(locale, "game.system")
	var item := _button(parent, id, label, _change_language.bind(locale))
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.draw.connect(_draw_choice.bind(item, locale))
	_languages[locale] = item
	return item


func _draw_choice(item: Button, locale: String) -> void:
	Art.mark(item, _options.language == locale)


func _switch(parent: Container, id: String, label: String, action: Callable) -> void:
	var item := _button(parent, id, label, action)
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_style(item, Color.TRANSPARENT, Color.TRANSPARENT, 2, 60)
	item.draw.connect(_draw_switch.bind(item))


func _draw_switch(item: Button) -> void:
	Art.slider(item, _options.large if item.name == &"LargeText" else _options.reduced)


func _button(parent: Container, id: String, label: String, action: Callable) -> ActionButton:
	var item := ActionButton.new()
	item.name = id
	item.custom_minimum_size.y = 48
	item.size_flags_horizontal = SIZE_EXPAND_FILL
	item.text = label
	item.confirmed.connect(action)
	item.gui_input.connect(_key_input.bind(action))
	item.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	parent.add_child(item)
	_buttons.append(item)
	_style(item, Color.TRANSPARENT, Color.TRANSPARENT, 4, 4)
	return item


func _key_input(event: InputEvent, action: Callable) -> void:
	if event.is_action_pressed("ui_accept") and not event is InputEventMouseButton:
		action.call()


func _style(item: Button, fill: Color, edge: Color, left: int, right: int) -> void:
	for key in ["normal", "hover", "pressed", "hover_pressed"]:
		var color := fill
		if key != "normal":
			color = fill.blend(Color("#b9805528"))
		var style := Palette.box(color, 5, 4)
		style.set_border_width_all(2)
		style.border_color = edge
		style.content_margin_left = left
		style.content_margin_right = right
		item.add_theme_stylebox_override(key, style)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		item.add_theme_color_override(key, Palette.NIGHT)


func _change_language(language: String) -> void:
	_options.language = language
	changed.emit()
	_refresh()


func _change_size() -> void:
	_options.large = not _options.large
	changed.emit()
	_refresh()


func _change_motion() -> void:
	_options.reduced = not _options.reduced
	changed.emit()
	_refresh()


func cancel_input() -> void:
	for item in _buttons:
		item.cancel()


func _refresh() -> void:
	cancel_input()
	var device := Preferences.resolve("system", _options.device_language)
	_system.text = "%s\n%s" % [tr("game.system"), LANGUAGE_NAMES[device]]
	_title.add_theme_font_size_override("font_size", 29 if _options.large else 25)
	_shift.add_theme_font_size_override("font_size", 16 if _options.large else 14)
	_language.add_theme_font_size_override("font_size", 19 if _options.large else 16)
	for item in _buttons:
		item.add_theme_font_size_override("font_size", 19 if _options.large else 16)
		item.queue_redraw()
	for locale in _languages:
		var selected := _options.language == locale
		var fill := Palette.MINT if selected else Palette.LIGHT
		var edge := Palette.PLUM if selected else Art.RULE
		_style(_languages[locale], fill, edge, 36, 4)
