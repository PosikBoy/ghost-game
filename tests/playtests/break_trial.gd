extends Node

const MAIN := preload("res://main/main.tscn")
const SHORT_MS := 165000
const LONG_MS := 200000

@export var show_payback := false
@export var long_break := false
var game: Main
var returned := false
var first_return: Dictionary = {}
var waiting_ms := 0
var _was_muted := false
var _locale := ""
var _clock := GameClock.new()
var _first_frame := false
var _deferred_ms := 0
var _deck: ReelDeck
var _payback := Label.new()
var _pause: ActionButton
var _room_controls := VBoxContainer.new()
var _room_pause: ActionButton
var _visit: ActionButton


func _ready() -> void:
	_was_muted = AudioServer.is_bus_mute(0)
	_locale = TranslationServer.get_locale()
	AudioServer.set_bus_mute(0, true)
	long_break = long_break or "long" in OS.get_cmdline_user_args()
	game = MAIN.instantiate() as Main
	game.profile = ""
	# A pause is a single explicit action, independent of app focus or real absence.
	game.time_source = func() -> int: return 0
	add_child(game)
	game.set_process(false)
	# The trial owns Back and has no debug shortcuts into the ordinary game.
	game.set_process_unhandled_key_input(false)
	if OS.is_debug_build():
		game._settings_panel.find_child("Debug", true, false).hide()
	game.options.large = true
	game.options.reduced = true
	game.state = _initial_state()
	game.set_language(Preferences.resolve(game.options.language, OS.get_locale_language()))
	game.enter("kitchen")
	_deck = game._night._deck
	_deck.show_wait = false
	_build_controls()
	game._night.changed.connect(_night_changed)
	game._settings_panel.changed.connect(_present)
	game._settings_panel.closed.connect(_present)
	_open()


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if game._settings_open:
		game._settings_panel.closed.emit()
	elif game._night.active():
		game.cancel_input()
		game._night._back()


func _exit_tree() -> void:
	AudioServer.set_bus_mute(0, _was_muted)
	TranslationServer.set_locale(_locale)


func _initial_state() -> GameState:
	var state := GameState.new()
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.spoon = true
	state.bulb = true
	state.workshop_unlocked = true
	state.radio_solved = true
	state.radio = true
	state.assign_echo("kitchen")
	state.reels.install("kitchen")
	state.reels.install("kitchen")
	state.reels.selected = "kitchen"
	state.add_fear(1440)
	return state


func _build_controls() -> void:
	_payback.name = "BreakPayback"
	_payback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_payback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_payback.custom_minimum_size.y = 25
	_payback.add_theme_color_override("font_color", Palette.GOLD)
	_payback.resized.connect(_fit_payback)
	_deck.add_child(_payback)
	var nav := HBoxContainer.new()
	_deck.add_child(nav)
	var close := _deck.get_node("CloseReels") as ActionButton
	close.reparent(nav)
	_pause = Palette.action(nav, "Break", "", _take_break)
	ShopTheme.button(_pause, ShopTheme.SEA, 17)
	for item: ActionButton in _deck.find_children("*", "ActionButton", true, false):
		if item != _pause:
			item.exclude_simultaneous_presses_with(_pause)
	game.game.add_child(_room_controls)
	var row := HBoxContainer.new()
	_room_controls.add_child(row)
	var reopen := Palette.action(row, "BreakShelf", "reel.title", _open)
	ShopTheme.button(reopen)
	_visit = Palette.action(row, "BreakVisit", "", _visit_other)
	ShopTheme.button(_visit)
	_room_pause = Palette.action(_room_controls, "RoomBreak", "", _take_break)
	ShopTheme.button(_room_pause, ShopTheme.SEA)
	ActionButton.limit_panel_to_one_press(_room_controls)
	for button in [_pause, _room_pause, _visit, reopen]:
		button.exclude_simultaneous_presses_with(game.find_child("Settings", true, false))


func _night_changed(_save: bool) -> void:
	_present()


func _open() -> void:
	game._night._show_page(NightPanel.Page.DECK)


func _visit_other() -> void:
	game.enter("workshop" if game.state.room == "kitchen" else "kitchen")
	_present()


func _take_break() -> void:
	if returned:
		return
	returned = true
	game.cancel_input()
	var state := game.state
	state.advance(LONG_MS if long_break else SHORT_MS)
	first_return = state.snapshot()
	var missing := state.reels.price("kitchen") - state.fear
	if missing > 0:
		waiting_ms = ceili(missing * 1000 / state.income())
		if is_processing() and DisplayServer.get_name() != "headless":
			_first_frame = true
			var item := _deck._offers["kitchen"].get_node("Item") as Label
			item.draw.connect(_drawing_return, CONNECT_ONE_SHOT)
	_deck.clear_confirmation()
	_open()


func _drawing_return() -> void:
	RenderingServer.frame_post_draw.connect(_shown, CONNECT_ONE_SHOT)


func _shown() -> void:
	_first_frame = false


func _process(delta: float) -> void:
	# Show the exact return balance once. Count that frame towards the ordinary wait.
	_deferred_ms += _clock.tick(delta)
	if not _first_frame:
		advance(_deferred_ms)
		_deferred_ms = 0


func advance(ms: int) -> void:
	var state := game.state
	# Keep P24's double-tap protection while the comparison balance is frozen.
	if _deck._lock_until > state.elapsed_ms:
		_deck._lock_until = maxi(state.elapsed_ms, _deck._lock_until - ms)
	if waiting_ms <= 0 or ms <= 0:
		return
	var paid := mini(ms, waiting_ms)
	waiting_ms -= paid
	state.advance(paid)
	game.refresh()
	_present()


func _present() -> void:
	var state := game.state
	var shelf := game._night.active()
	game._mail.hide()
	game._shop.hide()
	game._night._shield.show()
	game.game.get_node("Location").hide()
	game.speech.hide()
	game.hint.hide()
	game.panel.hide()
	_room_controls.visible = not shelf
	_room_pause.visible = not returned
	_pause.visible = not returned
	_visit.text = tr("break.semyon" if state.room == "kitchen" else "break.nina")
	_pause.text = tr("break.long" if long_break else "break.short")
	_room_pause.text = _pause.text
	_payback.visible = state.reels.level("workshop") == 0
	_payback.text = tr("break.payback") if show_payback else ""
	_fit_payback()
	if shelf and state.reels.level("kitchen") == 2:
		_present_cup(state)


func _fit_payback() -> void:
	var font := _payback.get_theme_font("font")
	var pt := 19
	while (
		pt > 14
		and (
			font.get_string_size(_payback.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
			> game.size.x - 24
		)
	):
		pt -= 1
	_payback.add_theme_font_size_override("font_size", pt)


func _present_cup(state: GameState) -> void:
	var cup := _deck._offers["kitchen"]
	var missing := state.reels.price("kitchen") - state.fear
	var name_label := cup.get_node("Item") as Label
	var status := tr("break.buy")
	if missing > 0:
		status = tr("break.shortfall") % GameText.number(snappedf(missing, 0.0001))
	name_label.text = tr("reel.kitchen.3") + " · " + status
	cup._fit(name_label, name_label.get_rect(), 20)
	cup.accessibility_name = " · ".join(
		[
			cup.get_node("Room").text,
			name_label.text,
			tr("game.fear") + " " + cup.get_node("Price").text,
			cup._rates
		]
	)
	# Flat, square disabled card versus a raised, rounded purchase button.
	var disabled := cup.get_theme_stylebox("disabled") as StyleBoxFlat
	disabled.set_corner_radius_all(1)
	disabled.shadow_size = 0
	disabled.shadow_offset = Vector2.ZERO
