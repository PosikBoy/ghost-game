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
var _original_shift: FirstShift
var _shift := FirstShift.new()
var _focused := true
var _from_switch := false
var _auto_elapsed := 0
var _reply_ms := -1
var _lamp_purchase_ms := -1000
var _upgrade: ActionButton
@onready var _spoon: ActionButton = %Controls/Upgrades/Spoon
@onready var _bulb: ActionButton = %Controls/Upgrades/Bulb
@onready var _manual_gain: GainLabel = %ManualGain
@onready var _auto_gain: GainLabel = %AutoGain

@onready var _flash: ActionButton = %Controls/Flash
@onready var _buy: ActionButton = %Controls/Buy
@onready var _lamp: ActionButton = %Lamp
@onready var _header: RoomHeader = %Header
@onready var _bubble: DialogueBubble = %Dialogue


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
	for key in ["normal", "hover", "pressed", "focus", "disabled"]:
		_lamp.add_theme_stylebox_override(key, StyleBoxEmpty.new())
		%Settings.add_theme_stylebox_override(key, StyleBoxEmpty.new())
	for action: ActionButton in [_flash, _lamp]:
		action.started.connect(_start.bind(action))
		action.ended.connect(_end.bind(action))
	_buy.started.connect(_preview_purchase)
	_buy.ended.connect(_refresh_hint)
	_buy.confirmed.connect(_purchase)
	for item: ActionButton in [_spoon, _bulb]:
		item.started.connect(_begin_upgrade.bind(item))
		item.ended.connect(_end_upgrade.bind(item))
		item.confirmed.connect(_purchase_upgrade.bind(item))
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
	var area: Rect2 = %Kitchen.lamp_area()
	_lamp.size = area.size
	_lamp.position = area.position


func _process(delta: float) -> void:
	if not manual:
		advance(_clock.tick(delta))


func advance(ms: int, offline := false) -> void:
	if ms <= 0:
		return
	var before := floori(state.fear)
	var stage := state.stage
	var lit := _lit()
	var manual_lit := state.elapsed_ms < _lit_until
	var letter := state.letter
	var talking := _shift.speech_left_ms > 0
	var nudge := _shift.nudge
	var replying := _reply_ms >= 0
	var pulses := state.advance(ms)
	_manual_gain.advance(ms, prefs.reduced)
	_auto_gain.advance(ms, prefs.reduced)
	if _original != null:
		_original.advance(ms)
	if _focused and not offline and not %Overlay.visible:
		if replying:
			_reply_ms += ms
			if _reply_ms >= 2500:
				_reply_ms = -1
		if _shift.nudge != "game.lamp_nudge":
			_bubble.advance(ms)
		_shift.advance(ms, state, _holding != null)
		if state.room == "kitchen" and state.income() > 0:
			_auto_elapsed += ms
			if _auto_elapsed >= 1000:
				_auto_elapsed %= 1000
				var point := _lamp.global_position + Vector2(_lamp.size.x + 38, 10)
				_auto_gain.show_gain(state.income(), point, true)
	if state.spoon or state.bulb:
		%Kitchen.upgrades(state.spoon, state.bulb, _reply_ms, state.elapsed_ms)
	if pulses > 0 and _holding:
		_manual_feedback(pulses, true)
	if (
		before != floori(state.fear)
		or replying != (_reply_ms >= 0)
		or stage != state.stage
		or lit != _lit()
		or manual_lit != (state.elapsed_ms < _lit_until)
		or letter != state.letter
		or talking != (_shift.speech_left_ms > 0)
		or nudge != _shift.nudge
	):
		render_state()
	_auto_save += ms
	if _auto_save >= 10000:
		_save()


func _lit() -> bool:
	return (
		state.elapsed_ms < _lit_until
		or (state.stage == GameState.AUTOMATED and _auto_elapsed < 350)
	)


func _start(action: ActionButton) -> void:
	if _holding or _upgrade or _buy.is_held() or %Overlay.visible:
		return
	_holding = action
	if state.press():
		_dismiss_recovery()
		_manual_feedback(1, false)
	render_state()


func _manual_feedback(count: int, repeated: bool) -> void:
	_lit_until = state.elapsed_ms + 230
	_shift.on_flash(state, repeated)
	_from_switch = _holding == _flash
	var point := _holding.contact() - Vector2(0, 40)
	if _from_switch:
		point.y = _flash.global_position.y + 46
		point.x = _flash.get_global_rect().get_center().x
	else:
		if state.stage == GameState.AUTOMATED:
			point.x = minf(point.x, _lamp.get_global_rect().get_center().x - 8)
		point.y = maxf(point.y, _header.get_global_rect().end.y + 42)
	_manual_gain.show_gain(state.impulse() * count, point, false)


func _end(action: ActionButton) -> void:
	if action == _holding:
		_holding = null
		state.release()


func cancel_input() -> void:
	_lamp.cancel()
	_flash.cancel()
	_buy.cancel()
	_spoon.cancel()
	_bulb.cancel()
	_settings.cancel_input()
	%Dialogue/Text/Toggle.cancel()
	_clear_gains()
	state.release()


func _clear_gains() -> void:
	_lit_until = -1
	_auto_elapsed = 0
	_auto_gain.clear()
	_manual_gain.clear()


func _preview_purchase() -> void:
	if _holding or %Overlay.visible:
		_buy.cancel()
		return
	_refresh_hint()


func _dismiss_recovery() -> void:
	if _status == "game.restored":
		_status = ""


func _refresh_hint() -> void:
	%Hint.text = %Controls.purchase_hint(state) if _buy.is_held() else _hint()


func _purchase() -> void:
	if _holding or %Overlay.visible or not state.buy_lamp():
		return
	_clear_gains()
	_lit_until = state.elapsed_ms + 350
	_dismiss_recovery()
	_lamp_purchase_ms = state.elapsed_ms
	_shift.on_purchase()
	_save()
	render_state()


func _begin_upgrade(item: ActionButton) -> void:
	# A double tap on the retiring lamp offer must not buy the item beneath it.
	var repeated := (
		state.elapsed_ms - _lamp_purchase_ms < 400
		and item.contact().distance_to(_buy.contact()) < 24
	)
	if _holding or _upgrade or %Overlay.visible or repeated:
		item.cancel()
		return
	_upgrade = item


func _end_upgrade(item: ActionButton) -> void:
	if _upgrade == item:
		_upgrade = null


func _purchase_upgrade(item: ActionButton) -> void:
	var id := "spoon" if item == _spoon else "bulb"
	if _holding or %Overlay.visible or not state.buy(id):
		return
	_clear_gains()
	if item == _spoon:
		_reply_ms = 0
	_dismiss_recovery()
	_save()
	render_state()


func _dialogue() -> String:
	if state.room == "workshop":
		return "game.radio_line"
	if state.letter:
		return "game.letter_line"
	if state.solved:
		return "game.solved_line"
	if state.spoon and _reply_ms < 0:
		return "game.morse"
	return _shift.dialogue(state.stage)


func _hint() -> String:
	if not _status.is_empty():
		return tr(_status)
	if state.room == "workshop":
		return tr("game.workshop_hint")
	if state.stage == GameState.AUTOMATED:
		return _upgrade_hint()
	if state.fear >= state.lamp_cost():
		return %Controls.purchase_hint(state)
	return tr("game.hold_hint" if _shift.nudge == "game.hold_hint" else "game.flash_gain")


func _upgrade_hint() -> String:
	if state.spoon and state.bulb:
		return tr("game.complete")
	if state.spoon or state.bulb:
		return (
			tr("game.bulb" if state.spoon else "game.spoon")
			+ " · "
			+ str(state.balance.bulb_cost if state.spoon else state.balance.spoon_cost)
		)
	return tr("game.auto_hint")


func render_state() -> void:
	var kitchen := state.room == "kitchen"
	var automated := state.stage == GameState.AUTOMATED
	if not kitchen and _workshop == null:
		_workshop = WORKSHOP.instantiate()
		%Stage.add_child(_workshop)
		%Stage.move_child(_workshop, 0)
	if _workshop:
		_workshop.visible = not kitchen
	%Kitchen.visible = kitchen
	%Kitchen.present(state.stage, _lit(), state.solved, state.letter, prefs.reduced)
	%Kitchen.upgrades(state.spoon, state.bulb, _reply_ms, state.elapsed_ms)
	var manual_lit := _manual_gain.visible and state.elapsed_ms < _lit_until
	%Kitchen.feedback(
		manual_lit,
		not automated and state.fear >= state.lamp_cost(),
		mini(4, int(_manual_gain.amount)) if manual_lit else 0,
		_from_switch
	)
	if not kitchen:
		_workshop.call("present", state.stage, false, state.solved, state.letter, prefs.reduced)
	_lamp.visible = kitchen
	_header.points = floori(state.fear)
	_header.rate = state.income()
	_header.room = state.room
	_header.test_profile = _original != null
	_header.large = prefs.large
	_header.queue_redraw()
	_bubble.present(_dialogue(), "game.nina" if kitchen else "game.semyon", prefs.large)
	%Hint.add_theme_font_size_override("font_size", 17 if prefs.large else 14)
	_refresh_hint()
	%Controls.visible = kitchen
	%Controls.present(state, prefs.large)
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
			_shift = _original_shift
			_original_shift = null
		_close()
	else:
		if not _original:
			_original = state
			_original_shift = _shift
			_shift = FirstShift.new()
			state = GameState.new()
			state.restore(_original.snapshot())
		match action:
			"state", "reset":
				var key := "new_game" if action == "reset" else value
				if key in SCENARIOS:
					state = _scenario(key)
					_shift = FirstShift.new()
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
	_lamp_purchase_ms = -1000
	_reply_ms = -1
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


func set_application_focus(focused: bool) -> void:
	_focused = focused
	if not focused:
		cancel_input()


func _notification(what: int) -> void:
	# Manual sessions supply their own elapsed time and focus changes.
	if (
		not is_node_ready()
		or (
			manual
			and what not in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_RESUMED]
		)
	):
		return
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			set_application_focus(false)
		NOTIFICATION_APPLICATION_FOCUS_IN:
			set_application_focus(true)
		NOTIFICATION_APPLICATION_PAUSED:
			cancel_input()
			_clock.pause(_now())
			_save()
		NOTIFICATION_APPLICATION_RESUMED:
			advance(_clock.resume(_now()), true)
			_save()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_save()


func _exit_tree() -> void:
	if _clock.paused_at_ms == -1:
		_save()
