extends Node

const MAIN := preload("res://main/main.tscn")
const Preview := preload("res://features/reels/reel_preview.gd")

@export var show_next := false
var game: Main
var _deck: ReelDeck
var _hint := HBoxContainer.new()
var _art := Preview.new()
var _text := Label.new()
var _room := Label.new()
var _controls := HBoxContainer.new()
var _visit: ActionButton
var _was_muted := false
var _locale := ""
var _clock := GameClock.new()
var _visual_ms := 0


func _ready() -> void:
	_was_muted = AudioServer.is_bus_mute(0)
	_locale = TranslationServer.get_locale()
	AudioServer.set_bus_mute(0, true)
	game = MAIN.instantiate() as Main
	game.profile = ""
	game.time_source = func() -> int: return 0
	add_child(game)
	game.set_process(false)
	game.set_process_unhandled_key_input(false)
	if OS.is_debug_build():
		game._settings_panel.find_child("Debug", true, false).hide()
	game._settings_panel.find_child("ExtrasTab", true, false).get_parent().hide()
	game.options.large = true
	game.state = _initial_state()
	game.set_language(Preferences.resolve(game.options.language, OS.get_locale_language()))
	game.enter("kitchen")
	_deck = game._night._deck
	_deck.show_wait = false
	_build_hint()
	_build_navigation()
	game._night.changed.connect(_night_changed)
	game._settings_panel.changed.connect(_present)
	game._settings_panel.closed.connect(_present)
	game._journal.closed.connect(_present)
	game._mail.confirmed.connect(_present)
	_open()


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
	# The journal already has free cases in both variants.
	for step in 3:
		state.tea.reveal()
		state.tea.submit()
	state.add_fear(4800)
	return state


func _build_hint() -> void:
	_hint.name = "SecondHint"
	_hint.custom_minimum_size.y = 54
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deck.add_child(_hint)
	_deck.move_child(_hint, _deck.get_node("CloseReels").get_index())
	_art.name = "SecondArt"
	_art.custom_minimum_size = Vector2(48, 48)
	_hint.add_child(_art)
	_art.show_item("workshop", 2)
	_text.name = "SecondText"
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_text.add_theme_color_override("font_color", Palette.GOLD)
	_hint.add_child(_text)


func _build_navigation() -> void:
	var header := game.game.get_node("Header")
	header.add_child(_room)
	header.move_child(_room, 0)
	_room.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_room.theme_type_variation = "Title"
	game.game.add_child(_controls)
	var reopen := Palette.action(_controls, "SecondShelf", "reel.title", _open)
	ShopTheme.button(reopen)
	_visit = Palette.action(_controls, "SecondVisit", "", _visit_other)
	ShopTheme.button(_visit, ShopTheme.SEA)
	ActionButton.limit_panel_to_one_press(_controls)
	for button in [_visit, reopen]:
		button.exclude_simultaneous_presses_with(game.find_child("Settings", true, false))
		button.exclude_simultaneous_presses_with(game._mail)
	# The trial is a frozen comparison. Do not show the ordinary earning effects.
	game._earnings.modulate.a = 0.0
	game._night._trace.modulate.a = 0.0


func _input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	game.cancel_input()
	if game._settings_open:
		game._settings_panel.closed.emit()
	elif game._journal.visible:
		game._journal.closed.emit()
	elif game._night.active():
		game._night._back()


func _open() -> void:
	game._night._show_page(NightPanel.Page.DECK)


func _visit_other() -> void:
	game.enter("workshop" if game.state.room == "kitchen" else "kitchen")
	_present()


func _night_changed(_save: bool) -> void:
	_present()


func _present() -> void:
	var state := game.state
	var shelf := game._night.active()
	var journal := game._journal.visible
	if shelf:
		game.game.get_node("Scene").custom_minimum_size.y = 126
	game._shop.hide()
	game._mail.visible = not shelf and not journal
	game._header.visible = shelf
	game.game.get_node("Header/Rate").visible = shelf
	game.game.get_node("Location").hide()
	game.panel.hide()
	game.speech.hide()
	game.hint.hide()
	game._night._shield.show()
	_room.visible = not shelf
	_room.text = tr("game." + state.room)
	_controls.visible = not shelf and not journal
	_visit.text = tr("break.semyon" if state.room == "kitchen" else "break.nina")
	_hint.visible = state.reels.level("workshop") == 0 and state.reels.level("kitchen") == 2
	_art.visible = show_next
	_text.text = tr("second.next") if show_next else ""


func _process(delta: float) -> void:
	if game._focused and not game._settings_open and not game._journal.visible:
		advance(_clock.tick(delta))


func advance(ms: int) -> void:
	# Animate the real props and expire the tap lock without advancing the economy.
	_visual_ms += ms
	_deck._highlight_until = maxi(0, _deck._highlight_until - ms)
	_deck._lock_until = maxi(0, _deck._lock_until - ms)
	var state := game.state
	_deck.art.present(
		state.room,
		state.reels.level(state.room),
		_visual_ms,
		game.options.reduced,
		_deck._highlight_until > state.elapsed_ms and state.room == state.reels.selected
	)
