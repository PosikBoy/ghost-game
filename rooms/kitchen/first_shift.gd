class_name FirstShift
extends RefCounted

const NUDGE_DELAY_MS := 5000
const EXTRA_LINE_MS := 4000

var nudge: String = ""
var extra_blink: bool = false
var speech_left_ms := 0
var _idle_ms := 0
var _last_nudged_stage := -1


func dialogue(stage: int) -> String:
	if stage == 0 and not nudge.is_empty():
		return nudge
	if stage == 2 and speech_left_ms > 0:
		return "game.first_line"
	if stage == GameState.AUTOMATED and extra_blink and speech_left_ms > 0:
		return "game.extra_line"
	return ["game.idle_line", "game.first_line", "game.second_line", "game.auto_line"][stage]


func advance(ms: int, state: GameState, holding := false) -> void:
	speech_left_ms = maxi(0, speech_left_ms - ms)
	if holding:
		return
	if state.stage not in [0, 2] or state.fear >= state.lamp_cost():
		_clear_nudge()
		return
	if state.stage == _last_nudged_stage or ms <= 0:
		return
	_idle_ms += ms
	if _idle_ms >= NUDGE_DELAY_MS:
		_last_nudged_stage = state.stage
		nudge = "game.lamp_nudge" if state.stage == 0 else "game.hold_hint"


func on_flash(state: GameState, repeated := false) -> void:
	_clear_nudge()
	if state.stage == GameState.AUTOMATED:
		if not extra_blink and state.room == "kitchen" and not state.solved:
			extra_blink = true
			speech_left_ms = EXTRA_LINE_MS
	elif not repeated:
		speech_left_ms = 2500 if state.stage == 1 else 0


func on_purchase() -> void:
	_clear_nudge()


func _clear_nudge() -> void:
	_idle_ms = 0
	nudge = ""
