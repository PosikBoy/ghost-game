extends RefCounted


func test_lamp_nudge_waits_for_five_seconds_and_stops_on_flash(_tree: SceneTree) -> bool:
	var state := GameState.new()
	var shift := FirstShift.new()
	shift.advance(4999, state)
	if not shift.nudge.is_empty():
		return false
	shift.advance(1, state)
	if shift.nudge != "game.lamp_nudge":
		return false
	shift.advance(5000, state)
	if shift.nudge != "game.lamp_nudge" or not state.press():
		return false
	shift.on_flash(state)
	state.release()
	shift.advance(5000, state)
	return shift.nudge.is_empty() and not shift.extra_blink


func test_hold_hint_restarts_wait_on_flash_then_appears_once(_tree: SceneTree) -> bool:
	var state := GameState.new()
	var shift := FirstShift.new()
	state.stage = 2
	state.fear = 2
	shift.advance(4900, state)
	if not state.press():
		return false
	shift.on_flash(state)
	state.release()
	state.advance(4999)
	shift.advance(4999, state)
	if not shift.nudge.is_empty():
		return false
	shift.advance(1, state)
	if shift.nudge != "game.hold_hint" or not state.press():
		return false
	shift.on_flash(state)
	state.release()
	shift.advance(10000, state)
	return shift.nudge.is_empty() and state.fear == 4


func test_ready_and_automated_lamp_skip_hints(_tree: SceneTree) -> bool:
	var state := GameState.new()
	var shift := FirstShift.new()
	state.stage = 2
	state.fear = 12
	shift.advance(5000, state)
	if not shift.nudge.is_empty() or not state.buy_lamp():
		return false
	shift.on_purchase()
	shift.advance(5000, state)
	if not shift.nudge.is_empty() or shift.extra_blink or not state.press():
		return false
	shift.on_flash(state)
	state.release()
	shift.advance(5000, state)
	return shift.extra_blink and shift.nudge.is_empty() and not FirstShift.new().extra_blink


func test_extra_line_expires_once_even_while_holding(_tree: SceneTree) -> bool:
	var state := GameState.new()
	var shift := FirstShift.new()
	state.stage = GameState.AUTOMATED
	shift.on_flash(state)
	shift.advance(3999, state, true)
	if shift.dialogue(state.stage) != "game.extra_line":
		return false
	shift.on_flash(state)
	shift.advance(1, state, true)
	if shift.dialogue(state.stage) != "game.auto_line":
		return false
	shift.on_flash(state)
	return shift.dialogue(state.stage) == "game.auto_line"
