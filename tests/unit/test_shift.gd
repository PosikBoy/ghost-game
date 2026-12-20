extends RefCounted


func _start_shift() -> GameState:
	var state := GameState.new()
	state.add_fear(12)
	state.buy_lamp()
	state.nina.reveal()
	state.submit()
	state.assign_echo("kitchen")
	return state


func test_workshop_and_echo_require_connection(_tree: SceneTree) -> bool:
	var state := GameState.new()
	if state.wait_seconds(12) != -1:
		return false
	state.add_fear(132)
	if state.wait_seconds(12) != 0 or not state.buy_lamp():
		return false
	if state.buy("workshop") or state.open_room("workshop") or state.assign_echo("kitchen"):
		return false
	state.nina.reveal()
	state.submit()
	state.advance(900000)
	return state.fear == 1020.0 and state.echo_ms == 0 and not state.letter


func test_spoon_boundary_and_workshop_forecast(_tree: SceneTree) -> bool:
	var state := _start_shift()
	if state.income() != 1.5 or state.wait_seconds(36) != 24:
		return false
	state.advance(23999)
	if state.buy("spoon") or state.wait_seconds(36) != 1:
		return false
	state.advance(1)
	if state.wait_seconds(36) != 0 or not state.buy("spoon") or state.fear != 0.0:
		return false
	return (
		state.kitchen_base() == 3
		and state.income() == 4.5
		and state.balance.workshop_cost == 120
		and state.wait_seconds(120) == 27
	)


func test_upgrades_are_independent_and_paid_once(_tree: SceneTree) -> bool:
	var state := _start_shift()
	state.add_fear(200)
	if not state.buy("bulb") or state.fear != 140.0 or state.buy("bulb"):
		return false
	if not state.buy("spoon") or state.buy("spoon") or state.buy("other"):
		return false
	if state.income() != 7.5 or state.fear != 104.0:
		return false
	state.press()
	state.release()
	return state.fear == 105.875 and state.kitchen_base() == 5


func test_dismissing_echo_preserves_fractional_time(_tree: SceneTree) -> bool:
	var state := _start_shift()
	state.advance(899999)
	if not state.assign_echo("") or state.assign_echo("unknown"):
		return false
	state.advance(60000)
	if state.letter or state.echo_ms != 899999 or state.income() != 1.0:
		return false
	if not state.assign_echo("kitchen") or state.letter:
		return false
	state.advance(1)
	return state.letter and state.fear == 1410.0


func test_shift_snapshot_and_old_or_invalid_upgrades(_tree: SceneTree) -> bool:
	var state := _start_shift()
	state.add_fear(96)
	state.buy("bulb")
	state.buy("spoon")
	state.advance(1)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(state.snapshot()))
	var restored := GameState.new()
	if not restored.restore(saved) or restored.snapshot() != state.snapshot():
		return false
	saved.erase("spoon")
	saved.erase("bulb")
	if restored.restore(saved):
		return false
	saved["version"] = 1
	if not restored.restore(saved) or restored.income() != 1.5:
		return false
	saved["bulb"] = 1
	var locked := GameState.new().snapshot()
	locked["spoon"] = true
	return not restored.restore(saved) and not restored.restore(locked) and restored.solved
