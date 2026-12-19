class_name Main
extends MarginContainer

var state := GameState.new()
var profile := "user://episode"
var options: Preferences
var _clock := GameClock.new()
var _light_until := 0
var _owner: ActionButton
var _lamp := ActionButton.new()
var _buy: ActionButton
var _reply: ActionButton
var _inspect: ActionButton
var _rail := ActionButton.new()
var _shift := ShiftPanel.new()
var _shift_button: ActionButton
var _knock := KnockPanel.new()
var _inspecting := false
var _sequence := PackedStringArray()
var _signal_start := 0
var _warning := ""

@onready var game: VBoxContainer = $Game
@onready var kitchen: Kitchen = $Game/Scene/Kitchen
@onready var panel: VBoxContainer = $Game/Panel
@onready var line: Label = $Game/Speech/Text/Line
@onready var hint: Label = $Game/Hint


func _ready() -> void:
	options = Preferences.new(profile + ".cfg" if profile != "" else "")
	theme = preload("res://ui/theme/game_theme.tres").duplicate()
	_safe_area()
	resized.connect(_safe_area)
	var settings := SettingsPanel.new()
	$SettingsView.add_child(settings)
	settings.setup(options)
	settings.changed.connect(_change_options)
	settings.closed.connect(_settings.bind(false))
	var gear := Palette.action($Game/Header, "Settings", "⚙", _settings.bind(true))
	gear.size_flags_horizontal = SIZE_SHRINK_END
	gear.tooltip_text = "game.options"
	gear.add_theme_font_size_override("font_size", 23)
	$Game/Speech.add_theme_stylebox_override("panel", Palette.box(Palette.PAPER, 14, 12))
	_lamp.self_modulate.a = 0.0
	_lamp.size = Vector2(94, 70)
	_lamp.focus_mode = FOCUS_NONE
	kitchen.add_child(_lamp)
	kitchen.resized.connect(_position_items)
	_bind_hold(_lamp)
	_rail.self_modulate.a = 0.0
	_rail.size = Vector2(56, 60)
	kitchen.add_child(_rail)
	_rail.confirmed.connect(_choose.bind("knock"))
	_knock.visible = false
	_knock.rules = state.nina
	game.add_child(_knock)
	_knock.selected.connect(_choose)
	_knock.submitted.connect(send_answer)
	_knock.closed.connect(answer.bind(false))
	_knock.changed.connect(refresh)
	_shift.visible = false
	game.add_child(_shift)
	_shift.changed.connect(refresh)
	_shift.closed.connect(shift.bind(false))
	var actions := HBoxContainer.new()
	panel.add_child(actions)
	var flash := Palette.action(actions, "Flash", "game.flash", Callable(), Palette.GOLD)
	_bind_hold(flash)
	_shift_button = Palette.action(actions, "Shift", "shift.start", shift.bind(true), Palette.MINT)
	_shift_button.size_flags_stretch_ratio = 1.3
	_buy = Palette.action(panel, "BuyLamp", "", _purchase, Palette.MINT)
	var row := HBoxContainer.new()
	row.name = "Conversation"
	panel.add_child(row)
	_reply = Palette.action(row, "Reply", "knock.reply", answer.bind(true), Palette.MINT)
	_inspect = Palette.action(row, "Inspect", "knock.inspect", _inspect_clue)
	refresh()


func _position_items() -> void:
	_rail.position = kitchen.radiator_center() - _rail.size / 2
	_lamp.position = kitchen.lamp_center() - _lamp.size / 2


func _bind_hold(button: ActionButton) -> void:
	button.started.connect(_press.bind(button))
	button.ended.connect(_release.bind(button))


func _release(button: ActionButton) -> void:
	if _owner == button:
		state.release()
		_owner = null


func _press(button: ActionButton) -> void:
	if _knock.visible:
		_choose("light")
		return
	if _owner != null:
		return
	_owner = button
	if state.press():
		_light_until = state.elapsed_ms + 300
	refresh()


func answer(open: bool) -> void:
	_cancel()
	_inspecting = false
	_knock.visible = open
	panel.visible = not open
	refresh()


func shift(open: bool) -> void:
	_cancel()
	_shift.visible = open
	panel.visible = not open
	refresh()


func _choose(id: String) -> void:
	if _knock.visible:
		if _knock.rules.choose(id):
			_play(PackedStringArray([id]))
		refresh()
	else:
		_play(PackedStringArray([id]))
		if _owner == null:
			state.press()
			state.release()
			refresh()


func _play(signs: PackedStringArray) -> void:
	_sequence = signs.duplicate()
	_signal_start = state.elapsed_ms
	_render()


func send_answer() -> void:
	if _knock.rules.draft.size() != 2:
		return
	_play(_knock.rules.draft)
	if state.submit():
		answer(false)
	else:
		refresh()


func _inspect_clue() -> void:
	_inspecting = not _inspecting
	refresh()


func _purchase() -> void:
	if state.buy_lamp():
		_light_until = state.elapsed_ms + 400
	refresh()


func _safe_area() -> void:
	var insets := Vector4i(0, 0, 0, 0)
	if OS.has_feature("mobile") and is_inside_tree():
		var safe := DisplayServer.get_display_safe_area()
		var screen := DisplayServer.screen_get_size()
		var scale_factor := size / Vector2(screen)
		insets = Vector4i(
			ceili(safe.position.x * scale_factor.x),
			ceili(safe.position.y * scale_factor.y),
			ceili((screen.x - safe.end.x) * scale_factor.x),
			ceili((screen.y - safe.end.y) * scale_factor.y)
		)
	for i in 4:
		add_theme_constant_override(
			"margin_" + ["left", "top", "right", "bottom"][i], insets[i] + (16 if i == 3 else 10)
		)


func _settings(open: bool) -> void:
	_cancel()
	game.visible = not open
	$SettingsView.visible = open
	refresh()


func _change_options() -> void:
	_warning = "" if options.store() else "game.save_problem"
	refresh()


func _cancel() -> void:
	state.release()
	_owner = null
	for button: Node in find_children("*", "", true, false):
		if button is ActionButton:
			button.cancel()


func _notification(what: int) -> void:
	if (
		what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED]
		and is_node_ready()
	):
		_cancel()


func _process(delta: float) -> void:
	advance(_clock.tick(delta))


func advance(ms: int) -> void:
	var previous := state.fear
	state.advance(ms)
	if state.fear - previous > state.income() * ms / 1000.0 + 0.5:
		_light_until = state.elapsed_ms + 260
	_render()
	if floori(previous) != floori(state.fear) or (_shift.visible and state.elapsed_ms % 1000 < ms):
		refresh()


func _render() -> void:
	var automatic := state.stage == GameState.AUTOMATED
	var lit := state.elapsed_ms < _light_until or (automatic and state.elapsed_ms % 2000 < 550)
	var index := floori((state.elapsed_ms - _signal_start) / 460.0)
	var sign_id := _sequence[index] if index >= 0 and index < _sequence.size() else ""
	kitchen.knock = (
		sign_id == "knock"
		or (state.spoon and not options.reduced and state.elapsed_ms % 2000 > 1500)
	)
	kitchen.upgrades(state.bulb, state.spoon, state.echo == "kitchen")
	if not sign_id.is_empty():
		lit = sign_id == "light"
	kitchen.present(
		state.stage,
		automatic if options.reduced and sign_id == "" else lit,
		state.solved,
		state.letter,
		options.reduced
	)


func refresh() -> void:
	theme.default_font_size = 19 if options.large else 16
	line.custom_minimum_size.y = 75 if options.large else 64
	$Game/Header/Balance.text = "%s  %d" % [tr("game.fear"), floori(state.fear)]
	$Game/Header/Rate.text = GameText.rate(state.income())
	$Game/Location/Title.text = tr("game.kitchen")
	$Game/Speech/Text/Name.text = tr("game.nina")
	line.text = tr(
		["game.idle_line", "game.hint_next", "game.first_line", "game.auto_line"][state.stage]
	)
	var automatic := state.stage == GameState.AUTOMATED
	hint.text = tr("game.auto_hint" if automatic else "game.hold_hint")
	_rail.visible = automatic
	_buy.visible = not automatic
	$Game/Panel/Conversation.visible = automatic
	_reply.text = tr("knock.repeat" if state.solved else "knock.reply")
	_inspect.visible = state.solved
	_inspect.text = tr("knock.leave" if _inspecting else "knock.inspect")
	_shift_button.visible = state.solved
	$Game/Location.visible = not _knock.visible and not _shift.visible
	if _knock.visible:
		var rules := _knock.rules
		line.text = tr(rules.request.prompt if rules.feedback.is_empty() else rules.feedback)
		hint.text = _knock.describe()
	elif state.solved:
		line.text = tr(state.nina.request.clue if _inspecting else "game.solved_line")
		hint.text = tr("knock.stamp")
	if _shift.visible:
		_present_shift()
	if _warning != "":
		hint.text = tr(_warning)
	_buy.disabled = automatic or state.fear < state.lamp_cost()
	_buy.text = (
		tr("game.purchased")
		if automatic
		else (
			"%s  ·  %d   (+%s)"
			% [
				tr("game.buy_lamp"),
				state.lamp_cost(),
				(tr("game.per_second") % state.balance.lamp_per_second).trim_prefix("+")
			]
		)
	)
	_render()


func _present_shift() -> void:
	line.custom_minimum_size.y = 0
	_shift.present(state)
	$Game/Speech/Text/Name.text = tr("shift.none" if state.echo == "" else "shift.start")
	var minutes := ceili((state.balance.letter_delay_ms - state.echo_ms) / 60000.0)
	var status := GameText.minutes(minutes) if minutes > 0 else tr("shift.ready")
	if state.echo == "" and minutes > 0:
		status = tr("shift.paused")
	line.text = tr("shift.nina") + "\n" + status
	var price := state.balance.workshop_cost
	hint.text = tr("shift.goal") % [price, GameText.eta(state, price)]
