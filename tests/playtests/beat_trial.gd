extends MarginContainer

const BeatArt := preload("res://tests/playtests/beat_art.gd")
const Studio := preload("res://tests/playtests/both_workshop.gd")
const Guard := preload("res://tests/playtests/both_guard.gd")

@export var variant_b := false
@export var reduced := false
var language := ""
var events: Array[Dictionary] = []
var state := GameState.new()
var deck := ReelDeck.new()
var art := BeatArt.new()
var finished := false
var _screen := VBoxContainer.new()
var _guard := Guard.new()
var _kitchen := Kitchen.new()
var _workshop := Studio.new()
var _switch: ActionButton
var _heading := Label.new()
var _clock := GameClock.new()
var _next_side := -1
var _locale := ""
var _muted := false


func _ready() -> void:
	_locale = TranslationServer.get_locale()
	_muted = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var args := OS.get_cmdline_user_args()
	if language.is_empty():
		language = Preferences.resolve(args[0] if args else "system", OS.get_locale_language())
	reduced = reduced or "reduced" in args
	TranslationServer.set_locale(language)
	theme = theme.duplicate()
	theme.default_font_size = 19
	SafeArea.apply(self)
	resized.connect(SafeArea.apply.bind(self))
	_setup_rooms()
	_build()
	_present()


func _setup_rooms() -> void:
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.spoon = true
	state.bulb = true
	state.workshop_unlocked = true
	state.radio_solved = true
	state.radio = true
	state.open_room("workshop")
	for room in ReelDeck.ROOMS:
		for i in 5:
			state.reels.install(room)


func _build() -> void:
	add_child(_screen)
	var header := HBoxContainer.new()
	_screen.add_child(header)
	_heading.size_flags_horizontal = SIZE_EXPAND_FILL
	_heading.theme_type_variation = "Title"
	_heading.add_theme_color_override("font_color", Palette.GOLD)
	header.add_child(_heading)
	_switch = Palette.action(header, "Language", "", _switch_language)
	_switch.size_flags_horizontal = SIZE_SHRINK_END
	ShopTheme.button(_switch)
	var room := Control.new()
	room.size_flags_vertical = SIZE_EXPAND_FILL
	room.clip_contents = true
	_screen.add_child(room)
	deck.art.free()
	deck.art = art
	for scene in [_kitchen, _workshop, art]:
		room.add_child(scene)
		scene.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		scene.mouse_filter = MOUSE_FILTER_IGNORE
	_screen.add_child(deck)
	deck._title.hide()
	deck.changed.connect(_played)
	deck.closed.connect(_finish)
	add_child(_guard)


func _present() -> void:
	_switch.text = "EN" if language == "ru" else "RU"
	_heading.text = tr("both.channel." + state.room)
	_kitchen.visible = state.room == "kitchen"
	_workshop.visible = state.room == "workshop"
	_kitchen.present(state.stage, true, true, false, reduced)
	_kitchen.upgrades(true, true, false)
	_workshop.present(state.stage, true, true, false, reduced)
	deck.present(state)
	deck.render(state, reduced)
	deck.get_node("CloseReels").text = tr("both.leave")
	for room in ReelDeck.ROOMS:
		var item := deck._offers[room]
		item.get_node("Room").text = tr("beat." + room)
		item.accessibility_name = tr("beat." + room) + " · " + tr("reel.listen")


func _played() -> void:
	var room := state.room
	events.append({"room": room, "ms": state.elapsed_ms})
	if "--observe" in OS.get_cmdline_user_args():
		print("R68 ", room, " ", state.elapsed_ms, " ms")
	if variant_b and room == "workshop":
		art.side = _next_side
		_next_side *= -1
	else:
		art.side = 0
	_present()


func _switch_language() -> void:
	_guard.cancel_buttons()
	language = "ru" if language == "en" else "en"
	TranslationServer.set_locale(language)
	_present()


func _process(delta: float) -> void:
	advance(_clock.tick(delta))


func advance(ms: int) -> void:
	if finished or ms <= 0:
		return
	# The listening trial advances the transport only, without income or deliveries.
	state.elapsed_ms += ms
	deck.render(state, reduced)
	if not art._highlighted:
		art.side = 0


func _finish() -> void:
	if finished:
		return
	_guard.reset()
	finished = true
	_screen.hide()
	set_process(false)
	var end := Label.new()
	end.text = tr("beat.end")
	end.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(end)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_finish()


func _notification(what: int) -> void:
	if (
		is_node_ready()
		and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]
	):
		_guard.reset()


func _exit_tree() -> void:
	TranslationServer.set_locale(_locale)
	AudioServer.set_bus_mute(0, _muted)
