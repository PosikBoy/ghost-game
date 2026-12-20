extends MarginContainer

signal action(kind: String, room: String)

const Model := preload("res://tests/playtests/both_model.gd")
const Studio := preload("res://tests/playtests/both_workshop.gd")
const Guard := preload("res://tests/playtests/both_guard.gd")

@export var variant_b := false
var prefix := "user://r65"
var time_source := Callable()
var state: GameState
var options: Preferences
var deck := ReelDeck.new()
var session := Profile.new()
var _locale := ""
var _main := VBoxContainer.new()
var _header := RoomHeader.new()
var _channel := Label.new()
var _mail := MailButton.new()
var _room := Control.new()
var _kitchen := Kitchen.new()
var _workshop := Studio.new()
var _total := Label.new()
var _room_controls := HBoxContainer.new()
var _letter := Journal.new()
var _settings := CenterContainer.new()
var _menu := VBoxContainer.new()
var _question := Label.new()
var _resume: ActionButton
var _new: ActionButton
var _confirm := HBoxContainer.new()
var _guard := Guard.new()


func _ready() -> void:
	_locale = TranslationServer.get_locale()
	theme = theme.duplicate()
	SafeArea.apply(self)
	resized.connect(SafeArea.apply.bind(self))
	var path := prefix + ("_b" if variant_b else "_a") if prefix else ""
	state = Model.initial()
	session.start(path + ".json" if path else "", state, _now())
	options = Preferences.new(path + ".cfg" if path else "")
	if not path or not FileAccess.file_exists(path + ".cfg"):
		options.large = true
	var args := OS.get_cmdline_user_args()
	if not args.is_empty() and args[0] in ["ru", "en"]:
		options.language = args[0]
	options.apply()
	_build_stage()
	_build_deck()
	_build_settings()
	_build_menu()
	add_child(_guard)
	_present()
	deck._lock_until = int(state.snapshot().get("r65_lock", 0))
	_save()


func _build_stage() -> void:
	add_child(_main)
	var row := HBoxContainer.new()
	row.add_child(_header)
	var rate := Label.new()
	rate.name = "Rate"
	row.add_child(rate)
	rate.hide()
	_main.add_child(row)
	_header.setup(Callable(), _show_settings.bind(true)).hide()
	row.add_child(_mail)
	_mail.confirmed.connect(_read)
	_room.clip_contents = true
	_room.size_flags_vertical = SIZE_EXPAND_FILL
	_main.add_child(_room)
	for scene in [_kitchen, _workshop, deck.art]:
		_room.add_child(scene)
		scene.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		scene.mouse_filter = MOUSE_FILTER_IGNORE
	_channel.name = "Channel"
	_channel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_channel.theme_type_variation = "Title"
	_channel.add_theme_color_override("font_color", Palette.GOLD)
	_main.add_child(_channel)
	add_child(_letter)
	_letter.read_letter.connect(_mark_read)
	_letter.closed.connect(_back_from_letter)


func _build_deck() -> void:
	deck.show_wait = false
	_main.add_child(deck)
	deck.changed.connect(_on_channel)
	deck.closed.connect(_show_shelf.bind(false))
	_total.name = "BothTotal"
	_total.mouse_filter = MOUSE_FILTER_IGNORE
	_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_total.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_total.add_theme_color_override("font_color", Palette.GOLD)
	_total.add_theme_font_size_override("font_size", 19)
	_total.custom_minimum_size.y = 25
	deck.add_child(_total)
	deck.move_child(_total, deck._offers["workshop"].get_parent().get_index())
	var nav := HBoxContainer.new()
	deck.add_child(nav)
	var room := deck.get_node("CloseReels") as ActionButton
	room.reparent(nav)
	room.text = "both.room"
	ShopTheme.button(Palette.action(nav, "LeaveShelf", "both.leave", _finish))
	_main.add_child(_room_controls)
	ShopTheme.button(Palette.action(_room_controls, "Shelf", "reel.title", _show_shelf.bind(true)))
	ShopTheme.button(Palette.action(_room_controls, "LeaveRoom", "both.leave", _finish))
	_room_controls.hide()


func _build_settings() -> void:
	add_child(_settings)
	var panel := SettingsPanel.new()
	_settings.add_child(panel)
	panel.setup(options)
	panel.changed.connect(_options_changed)
	panel.closed.connect(_show_settings.bind(false))
	panel.find_child("ExtrasTab", true, false).get_parent().hide()
	if OS.is_debug_build():
		panel.find_child("Debug", true, false).hide()
	_settings.hide()


func _build_menu() -> void:
	add_child(_menu)
	_menu.alignment = BoxContainer.ALIGNMENT_CENTER
	_question.theme_type_variation = "Title"
	_question.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(_question)
	_resume = Palette.action(_menu, "Resume", "route.resume", _return_to_trial, Palette.MINT)
	_new = Palette.action(_menu, "NewTrial", "route.new", _show_menu.bind(true))
	_menu.add_child(_confirm)
	Palette.action(_confirm, "CancelReset", "route.back", _show_menu)
	Palette.action(_confirm, "Reset", "route.reset", _reset, Palette.GOLD)
	_menu.hide()


func _on_channel() -> void:
	var kind := "listen" if deck._last_purchase.is_empty() else "buy"
	action.emit(kind, state.reels.selected)
	if "--observe" in OS.get_cmdline_user_args():
		print(
			"R65 ",
			kind,
			" ",
			state.reels.selected,
			" level=",
			state.reels.level(state.reels.selected)
		)
	_present()
	_save()


func _present() -> void:
	theme.default_font_size = 19 if options.large else 16
	_header.present(state, options.large, false)
	_mail.present(state, options.large)
	_kitchen.visible = state.room == "kitchen"
	_workshop.visible = state.room == "workshop"
	_kitchen.present(state.stage, true, true, state.letter, options.reduced)
	_kitchen.upgrades(true, true, true)
	_workshop.present(state.stage, true, true, false, options.reduced)
	_channel.text = (
		tr("both.echo")
		if state.reels.selected.is_empty()
		else tr("both.channel." + state.reels.selected)
	)
	deck.present(state)
	deck.render(state, options.reduced)
	_show_total()


func _show_total() -> void:
	_total.visible = state.reels.level("kitchen") == 4 and state.reels.level("workshop") == 4
	_total.text = tr("both.total") if variant_b and Model.affordable_pair(state) else ""


func _show_shelf(open: bool) -> void:
	_guard.cancel_buttons()
	_header.visible = open
	_room_controls.visible = not open
	deck.visible = open
	deck.clear_confirmation()
	_present()


func _read() -> void:
	_guard.cancel_buttons()
	_main.hide()
	_letter.show()
	_letter.open_book(state, "kitchen", options.reduced)
	_letter._contents.hide()


func _mark_read(_room_id: String) -> void:
	state.letter_read = true
	_save()


func _back_from_letter() -> void:
	_letter.hide()
	_main.show()
	_present()


func _show_settings(open: bool) -> void:
	_guard.cancel_buttons()
	_settings.visible = open
	_main.visible = not open
	_present()


func _options_changed() -> void:
	_guard.cancel_buttons()
	options.store()
	_present()


func _finish() -> void:
	_guard.cancel_buttons()
	deck._sound.stop()
	session.clock.pause(_now())
	_save()
	_show_menu()


func _show_menu(confirm := false) -> void:
	_main.hide()
	_settings.hide()
	_letter.hide()
	_menu.show()
	var failed := session.blocked or session.status == Profile.Status.WRITE_FAILED
	_resume.visible = not confirm and not failed
	_new.visible = not confirm and not failed
	_confirm.visible = confirm
	_question.visible = confirm or failed
	_question.text = tr("route.error" if failed else "route.confirm")


func _return_to_trial() -> void:
	state.advance(session.clock.resume(_now()))
	_menu.hide()
	_main.show()
	_present()
	_save()


func _reset() -> void:
	state = Model.initial()
	session.clock = GameClock.new()
	_show_shelf(true)
	_return_to_trial()


func _save() -> void:
	state._extra_fields["r65_lock"] = deck._lock_until
	session.save(state, _now())
	if session.blocked or session.status == Profile.Status.WRITE_FAILED:
		_show_menu()


func _now() -> int:
	if time_source.is_valid():
		return time_source.call()
	return int(Time.get_unix_time_from_system() * 1000)


func _process(delta: float) -> void:
	advance(session.clock.tick(delta))


func advance(ms: int) -> void:
	if ms <= 0 or _menu.visible:
		return
	var before := Model.affordable_pair(state)
	var wallet := floori(state.fear)
	state.advance(ms)
	session.advance(state, ms, _now())
	if floori(state.fear) != wallet:
		_header.present(state, options.large, false)
	if before != Model.affordable_pair(state):
		_show_total()
	deck.render(state, options.reduced)


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	_guard.cancel_buttons()
	if _settings.visible:
		_show_settings(false)
	elif _letter.visible:
		_back_from_letter()
	elif _menu.visible:
		_show_menu()
	elif deck.visible:
		_finish()
	else:
		_show_shelf(true)


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED:
			_guard.reset()
			session.clock.pause(_now())
			_save()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED:
			if not _menu.visible and session.clock.paused_at_ms >= 0:
				_return_from_background()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_save()


func _return_from_background() -> void:
	state.advance(session.clock.resume(_now()))
	_present()
	_save()


func _exit_tree() -> void:
	_save()
	TranslationServer.set_locale(_locale)
