extends MarginContainer

signal action(kind: String, room: String)

enum View { SHELF, HOME, ROOM }

const Plan := preload("res://tests/playtests/orchestra_model.gd")
const Shelf := preload("res://tests/playtests/orchestra_deck.gd")
const Studio := preload("res://tests/playtests/both_workshop.gd")
const Guard := preload("res://tests/playtests/both_guard.gd")

@export var variant_b := false
@export_enum("360:360", "25830:25830", "30000:30000") var start := 360
var prefix := "user://r74"
var state: GameState
var options: Preferences
var deck := Shelf.new()
var session := Profile.new()
var view := View.SHELF
var _locale := ""
var _main := VBoxContainer.new()
var _header := RoomHeader.new()
var _channel := Label.new()
var _room := Control.new()
var _kitchen := Kitchen.new()
var _workshop := Studio.new()
var _house := House.new()
var _case := DoorPanel.new()
var _settings := CenterContainer.new()
var _menu := VBoxContainer.new()
var _prompt := Label.new()
var _resume: ActionButton
var _new: ActionButton
var _starts := VBoxContainer.new()
var _guard := Guard.new()
var _home: ActionButton
var _shelf: ActionButton
var _skip: ActionButton
var _clock := GameClock.new()
var _animation_ms := 0


func _ready() -> void:
	_locale = TranslationServer.get_locale()
	theme = theme.duplicate()
	SafeArea.apply(self)
	resized.connect(SafeArea.apply.bind(self))
	var args := OS.get_cmdline_user_args()
	if "late" in args:
		start = 30000
	elif "tie" in args:
		start = 25830
	var path := prefix + ("_b" if variant_b else "_a") if prefix else ""
	options = Preferences.new(path + ".cfg" if path else "")
	if not path or not FileAccess.file_exists(path + ".cfg"):
		options.large = true
	if not args.is_empty() and args[0] in ["ru", "en"]:
		options.language = args[0]
	options.apply()
	_build_stage()
	_build_settings()
	_build_menu()
	add_child(_guard)
	_start(start, false)


func _path() -> String:
	return prefix + ("_b_" if variant_b else "_a_") + str(start) if prefix else ""


func _start(amount: int, fresh := true) -> void:
	start = amount
	var path := _path()
	session = Profile.new()
	state = Plan.initial(start)
	# Both the active and saved clocks stay at zero. Only the explicit break earns.
	session.start(path + ".json" if path else "", state, 0)
	if fresh:
		state = Plan.initial(start)
	_case.pair = DoorPair.new()
	_case._scene = ""
	_case._active = 0
	deck.goal = false
	_animation_ms = 0
	_menu.hide()
	_main.show()
	_show(View.SHELF)
	_save()


func _build_stage() -> void:
	add_child(_main)
	_main.add_theme_constant_override("separation", 8)
	var row := HBoxContainer.new()
	row.add_child(_header)
	var rate := Label.new()
	rate.name = "Rate"
	row.add_child(rate)
	rate.hide()
	_main.add_child(row)
	_header.setup(Callable(), _show_settings.bind(true)).hide()
	var file := Palette.action(row, "Case", "orchestra.case", _show_case.bind(true))
	file.size_flags_horizontal = SIZE_SHRINK_END
	ShopTheme.button(file)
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
	_house.size_flags_vertical = SIZE_EXPAND_FILL
	_main.add_child(_house)
	_house.entered.connect(_visit)
	_main.add_child(deck)
	deck.variant_b = variant_b
	deck.changed.connect(_on_channel)
	deck.marked.connect(_on_mark)
	_build_nav()
	_case.pair = DoorPair.new()
	add_child(_case)
	_case.closed.connect(_show_case.bind(false))
	_case.changed.connect(_case.present)
	_case.find_child("CasesBack", true, false).text = "game.close"
	_case.hide()


func _build_nav() -> void:
	var nav := HBoxContainer.new()
	_main.add_child(nav)
	nav.add_theme_constant_override("separation", 8)
	_skip = Palette.action(nav, "Skip", "orchestra.skip", _take_break)
	_home = Palette.action(nav, "Home", "orchestra.home", _show.bind(View.HOME))
	_shelf = Palette.action(nav, "Shelf", "reel.title", _show.bind(View.SHELF))
	var leave := Palette.action(nav, "Leave", "orchestra.exit", _finish)
	for item in [_skip, _home, _shelf, leave]:
		ShopTheme.button(item, ShopTheme.STEEL, 17)
	ActionButton.limit_panel_to_one_press(nav)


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
	_prompt.theme_type_variation = "Title"
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_menu.add_child(_prompt)
	_resume = Palette.action(_menu, "Resume", "route.resume", _return_to_trial, Palette.MINT)
	_new = Palette.action(_menu, "NewTrial", "route.new", _show_menu.bind(true))
	_menu.add_child(_starts)
	for amount: int in Plan.STARTS:
		var choice := Palette.action(_starts, "Start%d" % amount, "", _start.bind(amount))
		choice.text = GameText.balance(amount)
	Palette.action(_starts, "BackToMenu", "route.back", _show_menu)
	_menu.hide()


func _show(next: View) -> void:
	_guard.cancel_buttons()
	view = next
	_room.visible = view != View.HOME
	_header.visible = view == View.SHELF
	_house.visible = view == View.HOME
	_channel.visible = view != View.HOME
	deck.visible = view == View.SHELF
	_home.visible = view != View.HOME
	_shelf.visible = view != View.SHELF
	deck.clear_confirmation()
	_present()


func _present() -> void:
	theme.default_font_size = 19 if options.large else 16
	_header.present(state, options.large, false)
	_kitchen.visible = state.room == "kitchen"
	_workshop.visible = state.room == "workshop"
	_kitchen.present(state.stage, true, true, false, options.reduced)
	_kitchen.upgrades(true, true, true)
	_workshop.present(state.stage, true, true, false, options.reduced)
	if _house.visible:
		_house.present(state)
	_channel.text = tr(
		(
			"both.echo"
			if view == View.SHELF and state.reels.selected.is_empty()
			else "both.channel." + state.room
		)
	)
	deck.present(state)
	_skip.visible = view == View.SHELF and Plan.remaining(state) > 0
	_render()


func _visit(room: String) -> void:
	if state.open_room(room):
		_show(View.ROOM)
		_save()


func _show_case(open: bool) -> void:
	_guard.cancel_buttons()
	_main.visible = not open
	_case.visible = open
	if open:
		_case.present()
		_record("case")
	else:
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


func _on_mark() -> void:
	_record("mark" if deck.goal else "unmark")
	_present()


func _on_channel() -> void:
	_record("listen" if deck._last_purchase.is_empty() else "buy")
	_present()
	_save()


func _record(kind: String) -> void:
	action.emit(kind, state.room)
	if "--observe" in OS.get_cmdline_user_args():
		print("R74 ", kind, " ", state.room, " level=", state.reels.level(state.room))


func _take_break() -> void:
	if not Plan.skip(state):
		return
	_record("break")
	_show(View.HOME)
	_save()


func _process(delta: float) -> void:
	if _main.visible:
		advance(_clock.tick(delta))


func advance(ms: int) -> void:
	_animation_ms += ms
	deck._lock_until = maxi(0, deck._lock_until - ms)
	deck._highlight_until = maxi(0, deck._highlight_until - ms)
	_render()


func _render() -> void:
	var active := deck._highlight_until > state.elapsed_ms and state.room == state.reels.selected
	deck.art.present(
		state.room, state.reels.level(state.room), _animation_ms, options.reduced, active
	)


func _finish() -> void:
	_record("leave")
	_guard.cancel_buttons()
	deck._sound.stop()
	deck.goal = false
	_save()
	_show_menu()


func _show_menu(choose := false) -> void:
	_main.hide()
	_settings.hide()
	_case.hide()
	_menu.show()
	var failed := session.blocked or session.status == Profile.Status.WRITE_FAILED
	_resume.visible = not choose and not failed
	_new.visible = not choose and not failed
	_starts.visible = choose
	for amount: int in Plan.STARTS:
		var button := _starts.get_node("Start%d" % amount) as ActionButton
		button.text = GameText.balance(amount)
	_prompt.visible = choose or failed
	_prompt.text = tr("route.error" if failed else "route.confirm")


func _return_to_trial() -> void:
	_menu.hide()
	_main.show()
	_show(view)


func _save() -> void:
	session.save(state, 0)
	if session.blocked or session.status == Profile.Status.WRITE_FAILED:
		_show_menu()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	_guard.cancel_buttons()
	if _settings.visible:
		_show_settings(false)
	elif _case.visible:
		_show_case(false)
	elif _menu.visible:
		_show_menu()
	elif view == View.ROOM:
		_show(View.HOME)
	else:
		_finish()


func _notification(what: int) -> void:
	if (
		is_node_ready()
		and what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]
	):
		_guard.reset()


func _exit_tree() -> void:
	TranslationServer.set_locale(_locale)
