class_name SettingsPanel
extends PanelContainer

signal changed
signal closed
signal debug

const Art := preload("res://ui/settings/settings_art.gd")
const LANGUAGE_NAMES := {"ru": "Русский", "en": "English"}

var _options: Preferences
var _title: Label
var _language: Label
var _system: ActionButton
var _languages: Dictionary[String, ActionButton] = {}
var _buttons: Array[ActionButton] = []


func setup(options: Preferences) -> void:
	_options = options
	custom_minimum_size.x = 288
	var panel := Palette.box(Color("#46668d"), 12, 12)
	panel.border_color = ShopTheme.INK
	panel.set_border_width_all(3)
	panel.shadow_color = ShopTheme.INK
	panel.shadow_offset = Vector2(0, 5)
	panel.shadow_size = 1
	add_theme_stylebox_override("panel", panel)
	var column := VBoxContainer.new()
	add_child(column)
	_header(column)
	_language = _label(column, "game.language")
	_system = _choice(column, "System", "system")
	var row := HBoxContainer.new()
	column.add_child(row)
	_choice(row, "Russian", "ru")
	_choice(row, "English", "en")
	_divider(column)
	_switch(column, "Large", "game.large_text", _change_size)
	_switch(column, "Reduced", "game.reduced", _change_motion)
	_switch(column, "HandMode", "hand.mode", _change_hand)
	_switch(column, "FlourMode", "flour.mode", _change_flour)
	_switch(column, "RewireMode", "rewire.mode", _change_rewire)
	var footer := HBoxContainer.new()
	column.add_child(footer)
	if OS.is_debug_build():
		_button(footer, "Debug", "game.debug", debug.emit)
	var done := _button(footer, "Back", "game.option_close", closed.emit)
	done.size_flags_stretch_ratio = 1.7
	_style(done, ShopTheme.SUN, 8, 8)
	visibility_changed.connect(_refresh)
	_refresh()


func _header(column: Container) -> void:
	var header := HBoxContainer.new()
	column.add_child(header)
	_title = _label(header, "game.options")
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	_title.size_flags_vertical = SIZE_SHRINK_CENTER
	var ghost := Control.new()
	ghost.custom_minimum_size = Vector2(52, 40)
	ghost.mouse_filter = MOUSE_FILTER_IGNORE
	header.add_child(ghost)
	ghost.draw.connect(Art.mascot.bind(ghost))


func _label(parent: Container, key: String) -> Label:
	var label := Label.new()
	label.text = key
	label.theme_type_variation = "Title"
	label.add_theme_color_override(
		"font_color", Palette.PAPER if key == "game.options" else Color.WHITE
	)
	ShopTheme.outline(label)
	parent.add_child(label)
	return label


func _divider(column: Container) -> void:
	var line := Control.new()
	line.custom_minimum_size.y = 2
	line.mouse_filter = MOUSE_FILTER_IGNORE
	column.add_child(line)
	line.draw.connect(Art.rule.bind(line))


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
	_style(item, Color("#285078"), 9, 64)
	item.draw.connect(_draw_switch.bind(item))


func _draw_switch(item: Button) -> void:
	Art.slider(item, _enabled(item))


func _enabled(item: Button) -> bool:
	match item.name:
		&"Large":
			return _options.large
		&"HandMode":
			return _options.hand
		&"RewireMode":
			return _options.rewire
		&"FlourMode":
			return _options.flour
	return _options.reduced


func _button(parent: Container, id: String, label: String, action: Callable) -> ActionButton:
	var item := ActionButton.new()
	item.name = id
	item.custom_minimum_size.y = 48
	item.size_flags_horizontal = SIZE_EXPAND_FILL
	item.text = label
	item.confirmed.connect(action)
	item.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	parent.add_child(item)
	_buttons.append(item)
	_style(item, ShopTheme.STEEL, 6, 6)
	return item


func _style(item: Button, fill: Color, left: int, right: int) -> void:
	ShopTheme.button(item, fill, 19 if _options.large else 16)
	for key in ["normal", "hover", "pressed"]:
		var style := item.get_theme_stylebox(key)
		style.content_margin_left = left
		style.content_margin_right = right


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


func _change_hand() -> void:
	_options.hand = not _options.hand
	changed.emit()
	_refresh()


func _change_rewire() -> void:
	_options.rewire = not _options.rewire
	changed.emit()
	_refresh()


func _change_flour() -> void:
	_options.flour = not _options.flour
	changed.emit()
	_refresh()


func _refresh() -> void:
	_system.text = tr("game.system")
	if _options.language == "system":
		var language := Preferences.resolve("system", TranslationServer.get_locale())
		_system.text += "\n" + LANGUAGE_NAMES[language]
	_system.custom_minimum_size.y = 62 if _options.large else 56
	_title.add_theme_font_size_override("font_size", 28 if _options.large else 24)
	_language.add_theme_font_size_override("font_size", 19 if _options.large else 16)
	for item in _buttons:
		item.cancel()
		item.add_theme_font_size_override("font_size", 19 if _options.large else 16)
		if item.name in [&"Large", &"Reduced", &"HandMode", &"FlourMode", &"RewireMode"]:
			var enabled := _enabled(item)
			item.accessibility_name = (
				tr(item.text) + " · " + tr("game.on" if enabled else "game.off")
			)
		item.queue_redraw()
	for locale in _languages:
		var selected := _options.language == locale
		var choice := _languages[locale]
		choice.accessibility_name = choice.text + (" · " + tr("game.selected") if selected else "")
		_style(choice, ShopTheme.SEA if selected else ShopTheme.STEEL, 36, 4)
