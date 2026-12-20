extends RefCounted


func test_only_moving_flour_resets_the_trail(_tree: SceneTree) -> bool:
	var trail := FlourTrail.new()
	if trail.blink(1) or not trail.choose("bowl") or trail.prints != 0:
		return false
	if trail.blink(-1) or trail.blink(0) or not trail.blink(2) or trail.prints != 2:
		return false
	if trail.choose("") or trail.choose("table") or trail.choose("bowl"):
		return false
	if trail.place != "bowl" or trail.prints != 2 or not trail.choose("wall"):
		return false
	if trail.place != "wall" or trail.prints != 0:
		return false
	return trail.blink(12) and trail.prints == 3 and not trail.blink(1) and trail.prints == 3


func test_flour_round_trip_and_offline_time(_tree: SceneTree) -> bool:
	for place: String in ["bowl", "wall"]:
		var state := GameState.new()
		state.add_fear(12)
		if not state.buy_lamp() or not state.flour.choose(place) or state.fear != 0:
			return false
		state.flour.blink(2)
		var saved: Dictionary = JSON.parse_string(JSON.stringify(state.snapshot()))
		var restored := GameState.new()
		if not restored.restore(saved) or restored.flour.place != place:
			return false
		restored.advance(28800000)
		restored.press()
		restored.release()
		if restored.flour.prints != 2 or restored.income() != 1:
			return false
		if not restored.flour.blink(1) or restored.flour.prints != 3:
			return false
	return true


func test_old_profile_clears_previous_trail(_tree: SceneTree) -> bool:
	var state := GameState.new()
	state.stage = GameState.AUTOMATED
	var legacy := state.snapshot()
	legacy.erase("flour")
	state.flour.choose("wall")
	state.flour.blink(2)
	return state.restore(legacy) and state.flour.place.is_empty() and state.flour.prints == 0


func test_invalid_flour_does_not_replace_state(_tree: SceneTree) -> bool:
	var state := GameState.new()
	state.stage = GameState.AUTOMATED
	state.flour.choose("bowl")
	state.flour.blink(1)
	var before := state.snapshot()
	var bad := state.snapshot()
	bad["stage"] = 0
	if state.restore(bad):
		return false
	bad["stage"] = GameState.AUTOMATED
	for invalid: Variant in [
		null,
		{},
		{"place": "wall"},
		{"place": "table", "prints": 0},
		{"place": "", "prints": 1},
		{"place": "wall", "prints": -1},
		{"place": "wall", "prints": 4},
		{"place": "bowl", "prints": 1.5},
		{"place": "bowl", "prints": "2"},
	]:
		bad["flour"] = invalid
		if state.restore(bad) or state.snapshot() != before:
			return false
	return true
