class_name SettingsPanel
extends PanelContainer

signal changed
signal closed
signal debug

var _options: Preferences
var _items: Dictionary[String, ActionButton] = {}


func setup(options: Preferences) -> void:
	_options = options
	add_theme_stylebox_override("panel", Palette.box(Palette.SURFACE, 20, 16))
	var column := VBoxContainer.new()
	add_child(column)
	var title := Label.new()
	title.text = "game.options"
	title.theme_type_variation = "Title"
	column.add_child(title)
	_add(column, "System", "game.system", "system")
	_add(column, "Russian", "Русский", "ru")
	_add(column, "English", "English", "en")
	_add(column, "Large", "game.large_text", "large")
	_add(column, "Reduced", "game.reduced", "reduced")
	if OS.is_debug_build():
		Palette.action(column, "Debug", "game.debug", debug.emit)
	Palette.action(column, "Back", "game.option_close", closed.emit, Palette.GOLD)
	_refresh()


func _add(column: VBoxContainer, id: String, title: String, key: String) -> void:
	_items[key] = Palette.action(column, id, title, _select.bind(key))


func _select(key: String) -> void:
	match key:
		"large":
			_options.large = not _options.large
		"reduced":
			_options.reduced = not _options.reduced
		_:
			_options.language = key
	changed.emit()
	_refresh()


func _refresh() -> void:
	for key in _items:
		var selected := key == _options.language
		if key == "large":
			selected = _options.large
		if key == "reduced":
			selected = _options.reduced
		Palette.button(
			_items[key],
			Palette.MINT if selected else Palette.PLUM,
			Palette.NIGHT if selected else Palette.LIGHT
		)
