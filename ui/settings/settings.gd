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
var _sample: Label
var _display := VBoxContainer.new()
var _extras := VBoxContainer.new()
var _tabs: Array[ActionButton] = []
var _languages: Dictionary[String, ActionButton] = {}
var _buttons: Array[ActionButton] = []
var _descriptions: Dictionary[ActionButton, Label] = {}


func setup(options: Preferences) -> void:
	_options = options
	var panel := Palette.box(Color("#345579"), 12, 12)
	panel.border_color = ShopTheme.INK
	panel.set_border_width_all(3)
	panel.shadow_color = ShopTheme.INK
	panel.shadow_offset = Vector2(0, 5)
	panel.shadow_size = 1
	add_theme_stylebox_override("panel", panel)
	var column := VBoxContainer.new()
	add_child(column)
	_header(column)
	var tabs := HBoxContainer.new()
	column.add_child(tabs)
	_tabs.append(_button(tabs, "DisplayTab", "settings.display", _show_page.bind(false)))
	_tabs.append(_button(tabs, "ExtrasTab", "settings.extras", _show_page.bind(true)))
	for tab in _tabs:
		tab.draw.connect(_draw_tab.bind(tab))
	for page in [_display, _extras]:
		page.custom_minimum_size.y = 368
		column.add_child(page)
	_setup_display()
	_extra("Flour", "flour.mode", _change_flour)
	_extra("Hand", "hand.mode", _change_hand)
	_extra("Rewire", "rewire.mode", _change_rewire)
	var footer := HBoxContainer.new()
	column.add_child(footer)
	if OS.is_debug_build():
		_button(footer, "Debug", "game.debug", debug.emit)
	var done := _button(footer, "Back", "game.option_close", closed.emit)
	done.size_flags_stretch_ratio = 1.7
	_style(done, ShopTheme.SUN, 8, 8)
	ActionButton.limit_panel_to_one_press(self)
	get_viewport().size_changed.connect(_fit_width)
	get_parent_control().resized.connect(_fit_width)
	visibility_changed.connect(_show_page.bind(false))
	_fit_width()
	_show_page(false)


func _fit_width() -> void:
	# A CenterContainer cannot shrink below its child on a narrow window.
	var available := minf(get_parent_control().size.x, get_viewport_rect().size.x - 20)
	custom_minimum_size.x = clampf(available, 288, 384)


func _setup_display() -> void:
	_language = _label(_display, "game.language")
	_system = _choice(_display, "System", "system")
	var row := HBoxContainer.new()
	_display.add_child(row)
	_choice(row, "Russian", "ru")
	_choice(row, "English", "en")
	_switch(_display, "Large", "game.large_text", _change_size)
	_switch(_display, "Reduced", "game.reduced", _change_motion)
	var bubble := PanelContainer.new()
	_display.add_child(bubble)
	bubble.size_flags_vertical = SIZE_EXPAND_FILL
	bubble.add_theme_stylebox_override("panel", Palette.box(Palette.PAPER, 9, 8))
	bubble.draw.connect(Art.sample.bind(bubble))
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 50)
	bubble.add_child(margin)
	_sample = Label.new()
	_sample.name = "TextSample"
	_sample.text = "settings.sample"
	_sample.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sample.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sample.add_theme_color_override("font_color", Palette.NIGHT)
	margin.add_child(_sample)


func _extra(id: String, key: String, action: Callable) -> void:
	var item := _switch(_extras, id + "Mode", key, action)
	item.custom_minimum_size.y = 116
	item.draw.connect(Art.prop.bind(item, id))
	var help := Label.new()
	help.name = id + "Help"
	help.text = "settings." + id.to_lower() + "_help"
	help.mouse_filter = MOUSE_FILTER_IGNORE
	help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	help.add_theme_color_override("font_color", Color("#f0f7ff"))
	item.add_child(help)
	help.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	help.offset_left = 56
	help.offset_right = -8
	help.offset_top = 39
	help.offset_bottom = -7
	_descriptions[item] = help
	for style in ["normal", "hover", "pressed"]:
		item.get_theme_stylebox(style).content_margin_bottom = 68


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


func _show_page(extras: bool) -> void:
	_display.visible = not extras
	_extras.visible = extras
	_refresh()


func _draw_tab(item: ActionButton) -> void:
	if _tabs[int(_extras.visible)] == item:
		Art.tab(item)


func _choice(parent: Container, id: String, locale: String) -> ActionButton:
	var label: String = LANGUAGE_NAMES.get(locale, "game.system")
	var item := _button(parent, id, label, _change_language.bind(locale))
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	item.draw.connect(_draw_choice.bind(item, locale))
	_languages[locale] = item
	return item


func _draw_choice(item: Button, locale: String) -> void:
	Art.mark(item, _options.language == locale)


func _switch(parent: Container, id: String, label: String, action: Callable) -> ActionButton:
	var item := _button(parent, id, label, action)
	item.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_style(item, Color("#213e64"), 9, 64)
	item.draw.connect(_draw_switch.bind(item))
	return item


func _draw_switch(item: ActionButton) -> void:
	Art.slider(item, _enabled(item), item in _descriptions)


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
	var pt := 19 if _options.large else 16
	_language.add_theme_font_size_override("font_size", pt)
	_sample.add_theme_font_size_override("font_size", pt)
	for item in _buttons:
		item.cancel()
		item.add_theme_font_size_override("font_size", pt)
		if item.name in [&"Large", &"Reduced"] or item in _descriptions:
			item.accessibility_name = (
				tr(item.text) + " · " + tr("game.on" if _enabled(item) else "game.off")
			)
			if item in _descriptions:
				var help := _descriptions[item]
				help.add_theme_font_size_override("font_size", 17 if _options.large else 16)
				item.accessibility_name += " · " + tr(help.text)
		item.queue_redraw()
	for tab in _tabs:
		_select(tab, _tabs[int(_extras.visible)] == tab, 6)
	for locale in _languages:
		_select(_languages[locale], _options.language == locale, 36)


func _select(choice: ActionButton, selected: bool, left: int) -> void:
	choice.accessibility_name = tr(choice.text) + (" · " + tr("game.selected") if selected else "")
	_style(choice, ShopTheme.SEA if selected else ShopTheme.STEEL, left, 4)
