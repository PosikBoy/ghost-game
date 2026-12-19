class_name GameMain
extends Control

const WORKSHOP := preload("res://rooms/workshop/workshop.tscn")
const SCENARIOS := [
	"new_game", "lamp_automated", "first_request_solved", "workshop_unlocked", "letter_delivered"
]

var manual := false
var state := GameState.new()
var prefs: Preferences
var _clock := GameClock.new()
var _saves := SaveGame.new()
var _can_save := false
var _original: GameState
var _settings := SettingsPanel.new()
var _debug: DebugPanel
var _workshop: Control
var _holding: ActionButton
var _status := ""
var _auto_save := 0
var _lit_until := -1
var _speech_until := -1

@onready var _flash: ActionButton = %Controls/Flash
@onready var _buy: ActionButton = %Controls/Buy
@onready var _lamp: ActionButton = %Lamp
@onready var _header: RoomHeader = %Header
@onready var _line: Label = %Dialogue/Text/Line


func _ready() -> void:
	var local := not manual and DisplayServer.get_name() != "headless"
	prefs = Preferences.new("user://settings.cfg" if local else "")
	if not local and not manual:
		var locale := OS.get_cmdline_user_args()
		if not locale.is_empty() and locale[0] in ["ru", "en"]:
			prefs.language = locale[0]
			prefs.apply()
	if local:
		_can_save = _saves.load_into(state, _now())
		_clock.credited_through_ms = _saves.saved_at_ms
		if not _can_save:
			_status = "game.save_problem"
		elif _saves.recovered:
			_status = "game.restored"
	_setup_controls()
	get_viewport().size_changed.connect(_layout)
	%Kitchen.resized.connect(_position_lamp)
	_layout()
	render_state()
	if get_tree().current_scene == self:
		print("Ghost Game ready: ", state.room, " / ", tr("game.kitchen"))


func _setup_controls() -> void:
	%Dialogue.add_theme_stylebox_override("panel", Palette.box(Palette.PAPER, 15, 15))
	Palette.button(_flash, Palette.LILAC, Palette.NIGHT)
	Palette.button(_buy, Palette.GOLD, Palette.NIGHT)
	for key in ["normal", "hover", "pressed", "focus", "disabled"]:
		_lamp.add_theme_stylebox_override(key, StyleBoxEmpty.new())
		%Settings.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	for action: ActionButton in [_flash, _lamp]:
		action.started.connect(_start.bind(action))
		action.ended.connect(_end.bind(action))
	_buy.confirmed.connect(_purchase)
	%Settings.pressed.connect(_show_settings)
	_settings.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	%Modal.add_child(_settings)
	_settings.setup(prefs, _show_debug)
	_settings.changed.connect(_change_settings)
	_settings.closed.connect(_close)


func _layout() -> void:
	if not manual and OS.get_name() in ["iOS", "Android"]:
		var area := DisplayServer.get_display_safe_area()
		var scale_factor := size / Vector2(DisplayServer.screen_get_size())
		var start := Vector2(area.position) * scale_factor
		var end := size - Vector2(area.end) * scale_factor
		$Safe.add_theme_constant_override("margin_top", ceili(start.y))
		$Safe.add_theme_constant_override("margin_bottom", ceili(end.y))
		$Safe.add_theme_constant_override("margin_left", ceili(start.x))
		$Safe.add_theme_constant_override("margin_right", ceili(end.x))
	_position_lamp()


func _position_lamp() -> void:
	_lamp.position = %Kitchen.lamp_center() - _lamp.size / 2


func _process(delta: float) -> void:
	if not manual:
		advance(_clock.tick(delta))


func advance(ms: int) -> void:
	if ms <= 0:
		return
	var before := floori(state.fear)
	var stage := state.stage
	var lit := _lit()
	var letter := state.letter
	var talking := state.elapsed_ms < _speech_until
	state.advance(ms)
	if _original != null:
		_original.advance(ms)
	if _holding and before != floori(state.fear):
		_lit_until = state.elapsed_ms + 220
	if (
		before != floori(state.fear)
		or stage != state.stage
		or lit != _lit()
		or letter != state.letter
		or talking != (state.elapsed_ms < _speech_until)
	):
		render_state()
	_auto_save += ms
	if _auto_save >= 10000:
		_save()


func _lit() -> bool:
	return (
		state.elapsed_ms < _lit_until
		or (state.stage == 3 and not prefs.reduced and state.elapsed_ms % 1000 < 350)
	)


func _start(action: ActionButton) -> void:
	if _holding or %Overlay.visible:
		return
	_holding = action
	if state.press():
		_lit_until = state.elapsed_ms + 230
		if state.stage == 1:
			_speech_until = state.elapsed_ms + 2500
		elif state.stage == 2:
			_speech_until = -1
	render_state()


func _end(action: ActionButton) -> void:
	if action == _holding:
		_holding = null
		state.release()


func cancel_input() -> void:
	_lamp.cancel()
	_flash.cancel()
	_buy.cancel()
	state.release()


func _purchase() -> void:
	if _holding or %Overlay.visible or not state.buy_lamp():
		return
	_lit_until = state.elapsed_ms + 350
	_save()
	render_state()


func _dialogue() -> String:
	if state.room == "workshop":
		return "game.radio_line"
	if state.letter:
		return "game.letter_line"
	if state.solved:
		return "game.solved_line"
	if state.stage == 2 and state.elapsed_ms < _speech_until:
		return "game.first_line"
	return ["game.idle_line", "game.first_line", "game.second_line", "game.auto_line"][state.stage]


func render_state() -> void:
	var kitchen := state.room == "kitchen"
	var automated := state.stage == GameState.AUTOMATED
	if not kitchen and _workshop == null:
		_workshop = WORKSHOP.instantiate()
		%Stage.add_child(_workshop)
	if _workshop:
		_workshop.visible = not kitchen
	%Kitchen.visible = kitchen
	%Kitchen.present(state.stage, _lit(), state.solved, state.letter, prefs.reduced)
	if not kitchen:
		_workshop.call("present", state.stage, false, state.solved, state.letter, prefs.reduced)
	_lamp.visible = kitchen
	_header.points = floori(state.fear)
	_header.rate = state.income()
	_header.room = state.room
	_header.large = prefs.large
	_header.queue_redraw()
	%Dialogue/Text/Name.text = tr("game.nina" if kitchen else "game.semyon")
	_line.text = tr(_dialogue())
	_line.add_theme_font_size_override("font_size", 20 if prefs.large else 17)
	%Hint.add_theme_font_size_override("font_size", 17 if prefs.large else 14)
	var hint := "game.auto_hint" if automated else "game.hold_hint"
	if _original:
		hint = "game.debug_mode"
	if _status != "":
		hint = _status
	%Hint.text = tr(hint)
	%Controls.visible = kitchen
	_flash.add_theme_font_size_override("font_size", 18 if prefs.large else 16)
	_buy.add_theme_font_size_override("font_size", 17 if prefs.large else 15)
	_buy.disabled = automated or state.fear < state.lamp_cost()
	_buy.text = (
		tr("game.purchased")
		if automated
		else "%s\n%d · %s" % [tr("game.buy_lamp"), state.lamp_cost(), tr("game.fear")]
	)
	if _debug and _debug.is_visible_in_tree():
		_debug.refresh(state, _original != null)


func set_language(language: String) -> void:
	prefs.language = language
	_change_settings()


func _change_settings() -> void:
	cancel_input()
	if not prefs.store():
		_status = "game.save_problem"
	render_state()


func _show_settings() -> void:
	cancel_input()
	if _debug:
		_debug.hide()
	_settings.show()
	%Overlay.show()


func _close() -> void:
	cancel_input()
	%Overlay.hide()


func _show_debug() -> void:
	if not OS.is_debug_build():
		return
	cancel_input()
	if not _debug:
		_debug = DebugPanel.new()
		%Modal.add_child(_debug)
		_debug.command.connect(debug_command)
	_settings.hide()
	_debug.show()
	%Overlay.show()
	_debug.refresh(state, _original != null)


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and %Overlay.visible:
		_close()
	elif (
		OS.is_debug_build()
		and event is InputEventKey
		and event.keycode == KEY_F3
		and event.pressed
		and not event.echo
	):
		if _debug and _debug.is_visible_in_tree():
			_close()
		else:
			_show_debug()


func debug_command(action: String, value: String) -> void:
	if not OS.is_debug_build():
		return
	cancel_input()
	if action == "close":
		_close()
		return
	if action == "exit":
		if _original:
			state = _original
			_original = null
		_close()
	else:
		if not _original:
			_original = state
			state = GameState.new()
			state.restore(_original.snapshot())
		match action:
			"state", "reset":
				var key := "new_game" if action == "reset" else value
				if key in SCENARIOS:
					state = _scenario(key)
			"room":
				if not state.open_room(value) and value == "workshop":
					state.stage = GameState.AUTOMATED
					state.solved = true
					state.workshop_unlocked = true
					state.open_room(value)
			"fear":
				state.add_fear(value.to_int())
			"time":
				state.advance(value.to_int())
	_lit_until = -1
	_speech_until = -1
	render_state()


func _scenario(key: String) -> GameState:
	var source := load("res://tests/fixtures/states/%s.tres" % key) as GameState
	return source.duplicate(true) as GameState


func _now() -> int:
	return int(Time.get_unix_time_from_system() * 1000)


func _save() -> void:
	_auto_save = 0
	if _can_save:
		if not _saves.save(_original if _original else state, _now()):
			_status = "game.save_problem"
		_clock.credited_through_ms = maxi(_clock.credited_through_ms, _saves.saved_at_ms)


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			cancel_input()
		NOTIFICATION_APPLICATION_PAUSED:
			cancel_input()
			_clock.pause(_now())
			_save()
		NOTIFICATION_APPLICATION_RESUMED:
			advance(_clock.resume(_now()))
			_save()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_save()


func _exit_tree() -> void:
	if _clock.paused_at_ms == -1:
		_save()
