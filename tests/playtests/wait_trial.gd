extends Node

const MAIN := preload("res://main/main.tscn")
const START_MS := 880000

@export var show_difference := false
var prefix := "user://r58"
var time_source := Callable()
var game: Main
var note := Label.new()
var _slot := MarginContainer.new()
var _running := false
var _locale := ""
var _muted := false
var _touches: Dictionary[int, bool] = {}


func _ready() -> void:
	_locale = TranslationServer.get_locale()
	_muted = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	game = MAIN.instantiate() as Main
	game.time_source = time_source
	game.profile = prefix + ("_b" if show_difference else "_a") if prefix else ""
	var args := OS.get_cmdline_user_args()
	if game.profile and args.size() > 1 and args[1].is_valid_int():
		game.profile += "_" + str(int(args[1]))
	# Profile.start replaces this seed on a subsequent visit, including offline earnings.
	_seed(game.state)
	add_child(game)
	game.set_process(false)
	game.options.large = true
	game.options.reduced = true
	var language := Preferences.resolve(game.options.language, OS.get_locale_language())
	if not args.is_empty() and args[0] in ["ru", "en"]:
		language = args[0]
	game.set_language(language)
	_running = game.state.bulb or game.state.elapsed_ms > START_MS
	_setup_note()
	game.shift(true, true)
	game._shift._echo.confirmed.connect(_save_address)
	game._shift._other.confirmed.connect(_save_address)


func _seed(state: GameState) -> void:
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.spoon = true
	state.workshop_unlocked = true
	state.radio_solved = true
	state.radio = true
	state.radio_ms = START_MS
	state.elapsed_ms = START_MS
	state.assign_echo("workshop")
	state.add_fear(state.balance.bulb_cost)


func _setup_note() -> void:
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	note.add_theme_stylebox_override("normal", Palette.box(ShopTheme.INK, 8, 3))
	note.add_theme_color_override("font_color", Palette.PAPER)
	note.add_theme_font_size_override("font_size", 18)
	_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.custom_minimum_size.y = 82
	_slot.add_child(note)
	_slot.hide()
	game._shift._goods.get_parent().add_child(_slot)
	game._shift.presented.connect(_present)


func _save_address() -> void:
	game.session.save(game.state, game._now())


func _present(state: GameState, page: ShiftPanel.Page) -> void:
	_running = _running or state.bulb or page != ShiftPanel.Page.GOODS
	note.visible = (
		show_difference
		and state.bulb
		and not state.radio_letter
		and state.echo == "workshop"
		and page != ShiftPanel.Page.INCOME
		and state.room == "kitchen"
		and state.kitchen_base() > state.workshop_base()
	)
	_layout(page)
	if not note.visible:
		return
	_update_note(state)


func _update_note(state: GameState) -> void:
	var left := state.balance.letter_delay_ms - state.radio_ms
	var advantage := game._shift._total("kitchen") - game._shift._total("workshop")
	var difference := snappedf(left * advantage / 1000.0, 0.0001)
	note.text = tr("wait.letter") % [ceili(left / 1000.0), GameText.number(difference)]


func _layout(page: ShiftPanel.Page) -> void:
	var shelf := game._shift
	var compact := get_viewport().get_visible_rect().size.y < 700
	# Keep the buttons still as the countdown changes and at delivery.
	_slot.visible = note.visible or (_slot.visible and not _touches.is_empty())
	if not compact or not _slot.visible:
		return
	if page == ShiftPanel.Page.GOODS:
		shelf._rows["lamp"].hide()
	else:
		shelf._goal.hide()
		shelf._compare.add_theme_font_size_override("font_size", 16)
		shelf._detail.add_theme_font_size_override("font_size", 17)
		shelf._detail.add_theme_constant_override("line_spacing", 1)
		shelf._detail.custom_minimum_size.y = 80


func _process(delta: float) -> void:
	advance(game._clock.tick(delta))


func advance(ms: int) -> void:
	# Freeze the opening price until the first decision, including the no-purchase path.
	_running = _running or not game._shift.visible
	if _running:
		game.advance(ms)
		if note.is_visible_in_tree():
			_update_note(game.state)
		elif _slot.is_visible_in_tree() and _touches.is_empty():
			game.refresh()


func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	if event.canceled or not event.pressed:
		_touches.erase(event.index)
		return
	_touches[event.index] = true
	if _touches.size() > 1:
		game.cancel_input()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_touches.clear()


func _exit_tree() -> void:
	AudioServer.set_bus_mute(0, _muted)
	TranslationServer.set_locale(_locale)
