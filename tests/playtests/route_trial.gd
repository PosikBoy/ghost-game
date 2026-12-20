extends MarginContainer

const Model := preload("res://tests/playtests/route_model.gd")
const Shelf := preload("res://tests/playtests/route_shelf.gd")
const KITCHEN := preload("res://rooms/kitchen/kitchen.tscn")
const WORKSHOP := preload("res://rooms/workshop/workshop.tscn")

@export var variant_b := false
var prefix := "user://r62"
var time_source := Callable()
var model: Model
var _locale := ""
var _path := ""
var _muted := false
var _sheet := VBoxContainer.new()
var _shelf := Shelf.new()
var _journal := Journal.new()
var _room := Control.new()
var _kitchen := KITCHEN.instantiate() as Kitchen
var _workshop := WORKSHOP.instantiate() as Workshop
var _balance := Label.new()
var _language: ActionButton
var _menu := VBoxContainer.new()
var _prompt := Label.new()
var _return: ActionButton
var _new: ActionButton
var _confirm := HBoxContainer.new()
var _error := false
var _touches: Dictionary[int, bool] = {}


func _ready() -> void:
	_locale = TranslationServer.get_locale()
	_muted = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	theme = theme.duplicate()
	theme.default_font_size = 19
	SafeArea.apply(self)
	resized.connect(SafeArea.apply.bind(self))
	model = Model.new(variant_b)
	model.language = Preferences.resolve("system", OS.get_locale_language())
	_path = prefix + ("_b.json" if variant_b else "_a.json") if prefix else ""
	if _path and FileAccess.file_exists(_path):
		_error = not model.restore(JSON.parse_string(FileAccess.get_file_as_string(_path)))
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[0] in ["ru", "en"]:
		model.language = args[0]
	TranslationServer.set_locale(model.language)
	_build_sheet()
	_build_menu()
	ActionButton.limit_panel_to_one_press(_menu)
	if _error:
		_show_menu()
	else:
		_resume()


func _build_sheet() -> void:
	add_child(_sheet)
	var header := HBoxContainer.new()
	_sheet.add_child(header)
	var cat := Control.new()
	cat.custom_minimum_size.x = 40
	cat.draw.connect(func(): ShopIcons.draw(cat, "echo", cat.size / 2))
	header.add_child(cat)
	_balance.name = "Wallet"
	_balance.theme_type_variation = "Title"
	_balance.size_flags_horizontal = SIZE_EXPAND_FILL
	header.add_child(_balance)
	_language = Palette.action(header, "Language", "", _switch_language)
	_language.size_flags_horizontal = SIZE_SHRINK_END
	ShopTheme.button(_language)
	_room.size_flags_vertical = SIZE_EXPAND_FILL
	_sheet.add_child(_room)
	_room.add_child(_kitchen)
	_room.add_child(_workshop)
	_sheet.add_child(_shelf)
	ActionButton.limit_panel_to_one_press(_shelf)
	_shelf.closed.connect(_leave)
	_shelf.changed.connect(_manual)
	_shelf.selected.connect(_schedule)
	_sheet.add_child(_journal)
	_journal.closed.connect(_shelf_page)
	_journal.read_letter.connect(_read)
	for item: ActionButton in [_journal._nina, _journal._semyon]:
		item.reparent(_shelf._info)
		item.confirmed.connect(_letter_page)


func _build_menu() -> void:
	add_child(_menu)
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_prompt.theme_type_variation = "Title"
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(_prompt)
	_return = Palette.action(_menu, "Resume", "route.resume", _resume, Palette.MINT)
	_new = Palette.action(_menu, "NewTrial", "route.new", _show_menu.bind(true))
	_menu.add_child(_confirm)
	Palette.action(_confirm, "CancelReset", "route.back", _show_menu)
	Palette.action(_confirm, "Reset", "route.reset", _reset, Palette.GOLD)


func _manual() -> void:
	model.sent_now()
	_present()


func _schedule(_action: String) -> void:
	model.toggle()
	_present()


func _read(room: String) -> void:
	if room == "kitchen":
		model.state.letter_read = true
	else:
		model.state.radio_letter_read = true


func _letter_page() -> void:
	_room.hide()
	_shelf.hide()
	_journal.show()
	_journal._contents.hide()
	_save()


func _shelf_page() -> void:
	_journal.hide()
	_journal.index_page()
	_room.show()
	_shelf.show()
	_present()


func _switch_language() -> void:
	_cancel()
	model.language = "en" if model.language == "ru" else "ru"
	TranslationServer.set_locale(model.language)
	_present()


func _present() -> void:
	var state := model.state
	_language.text = "EN" if model.language == "ru" else "RU"
	_balance.text = (
		"%s %s  ·  %s"
		% [tr("game.fear"), GameText.number(state.fear), GameText.rate(state.income())]
	)
	_fit_balance()
	_kitchen.visible = state.echo == "kitchen"
	_kitchen.present(state.stage, true, true, state.letter, true)
	_kitchen.upgrades(true, true, true)
	_workshop.visible = state.echo == "workshop"
	_workshop.present(state.stage, true, true, state.radio_letter, true)
	_shelf.show_route(model)
	_journal.present(state, true)
	_journal._nina.visible = state.letter
	_journal._semyon.visible = state.radio_letter
	_save()


func _fit_balance() -> void:
	var pt := 20
	var font := _balance.get_theme_font("font")
	while font.get_string_size(_balance.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > size.x - 132:
		if pt <= 17:
			_balance.text = _balance.text.replace("  ·  ", "\n")
			break
		pt -= 1
	_balance.add_theme_font_size_override("font_size", pt)


func _leave() -> void:
	_cancel()
	model.clock.pause(_now())
	_save()
	_show_menu()


func _show_menu(confirm := false) -> void:
	_sheet.hide()
	_menu.show()
	_return.visible = not confirm and not _error
	_new.visible = not confirm
	_confirm.visible = confirm
	_prompt.visible = confirm or _error
	_prompt.text = tr("route.confirm" if confirm else "route.error")


func _reset() -> void:
	var language := model.language
	model = Model.new(variant_b)
	model.language = language
	_error = false
	_resume()


func _resume() -> void:
	model.resume(_now())
	_menu.hide()
	_sheet.show()
	_shelf_page()


func _now() -> int:
	if time_source.is_valid():
		return time_source.call()
	return int(Time.get_unix_time_from_system() * 1000)


func _save() -> void:
	if _path.is_empty() or _error:
		return
	var temp := _path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(model.snapshot(_now())))
		file.flush()
		var ok := file.get_error() == OK
		file.close()
		if ok and DirAccess.rename_absolute(temp, _path) == OK:
			return
	_error = true
	_show_menu()


func _cancel() -> void:
	for item: ActionButton in find_children("*", "ActionButton", true, false):
		item.cancel()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.canceled or not event.pressed:
			_touches.erase(event.index)
		else:
			_touches[event.index] = true
			if _touches.size() > 1:
				_cancel()
				get_viewport().set_input_as_handled()
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_cancel()
		if _confirm.is_visible_in_tree():
			_show_menu()
		elif _journal.visible:
			_shelf_page()
		elif _sheet.visible:
			_leave()


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_touches.clear()
			_cancel()
			model.clock.pause(_now())
			_save()
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			if _sheet.visible and model.clock.paused_at_ms >= 0:
				model.resume(_now())
				_present()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_save()


func _exit_tree() -> void:
	_save()
	TranslationServer.set_locale(_locale)
	AudioServer.set_bus_mute(0, _muted)
