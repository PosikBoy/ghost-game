extends RefCounted

const STATES := "res://tests/fixtures/states/"


func test_six_seconds_and_first_two_reactions(_tree: SceneTree) -> bool:
	var state := GameState.new()
	if not state.press() or state.stage != 1 or state.fear != 1.0:
		return false
	state.advance(501)
	if state.stage != 2 or state.fear != 2.0:
		return false
	state.advance(5499)
	state.release()
	state.advance(2000)
	return state.fear == 12.0 and state.stage == 2 and state.elapsed_ms == 8000


func test_taps_do_not_share_the_hold_interval(_tree: SceneTree) -> bool:
	var state := GameState.new()
	for i in range(4):
		if not state.press() or state.press():
			return false
		state.release()
		state.advance(150)
	return state.fear == 4.0


func test_new_hold_starts_its_own_repeat_interval(_tree: SceneTree) -> bool:
	var state := GameState.new()
	state.press()
	state.release()
	state.advance(499)
	state.press()
	state.advance(500)
	var before := state.fear
	state.advance(1)
	state.release()
	state.advance(6000)
	return before == 2.0 and state.fear == 3.0


func test_purchase_boundary_and_repeated_purchase(_tree: SceneTree) -> bool:
	var state := GameState.new()
	state.add_fear(11)
	if state.buy_lamp() or state.fear != 11.0 or state.income() != 0.0:
		return false
	state.add_fear(1)
	if not state.buy_lamp() or state.fear != 0.0 or state.income() != 1.0:
		return false
	state.advance(12000)
	if state.buy_lamp() or state.fear != 12.0:
		return false
	state.press()
	state.release()
	return state.stage == 3 and state.fear == 13.0


func test_fractional_income_matches_batched_time(_tree: SceneTree) -> bool:
	var batched := _load_state("first_request_solved")
	var stepped := _load_state("first_request_solved")
	batched.advance(24000)
	for i in range(1500):
		stepped.advance(16)
	return stepped.fear == 36.0 and stepped.snapshot() == batched.snapshot()


func test_one_letter_and_continuous_income(_tree: SceneTree) -> bool:
	var state := _load_state("first_request_solved")
	state.advance(899999)
	if state.letter:
		return false
	state.advance(1)
	if state.snapshot() != _load_state("letter_delivered").snapshot():
		return false
	state.advance(1000)
	return state.letter and state.echo_ms == 900000 and state.fear == 1351.5


func test_room_access_and_background_income(_tree: SceneTree) -> bool:
	var state := _load_state("new_game")
	if state.open_room("workshop") or state.open_room("missing"):
		return false
	state = _load_state("workshop_unlocked")
	state.advance(1000)
	if state.room != "workshop" or state.press() or state.fear != 1.5:
		return false
	return state.open_room("kitchen") and state.press() and state.open_room("workshop")


func test_round_trip_does_not_resume_a_held_finger(_tree: SceneTree) -> bool:
	var state := _load_state("lamp_automated")
	state.press()
	state.advance(251)
	var restored := GameState.new()
	var saved: Dictionary = JSON.parse_string(JSON.stringify(state.snapshot()))
	if not restored.restore(saved) or restored.snapshot() != state.snapshot():
		return false
	restored.advance(1000)
	return restored.fear == 2.251 and _load_state("lamp_automated").fear == 0.0


func test_broken_save_is_rejected_atomically(_tree: SceneTree) -> bool:
	var state := _load_state("lamp_automated")
	var original := state.snapshot()
	for invalid in [
		{"version": GameState.SAVE_VERSION + 1},
		{"spoon": 1},
		{"bulb": "true"},
		{"stage": 2, "spoon": true},
		{"fear": -1},
		{"stage": 1.5},
		{"room": "workshop"}
	]:
		var data := original.duplicate()
		data.merge(invalid, true)
		if state.restore(data) or state.snapshot() != original:
			return false
	return not state.restore({})


func test_migration_keeps_additional_data_and_requires_upgrade_flags_in_v2(
	_tree: SceneTree
) -> bool:
	var original := _load_state("lamp_automated").snapshot()
	var data := original.duplicate()
	data.erase("spoon")
	var state := GameState.new()
	if state.restore(data):
		return false
	data["version"] = 1
	data["bulb"] = true
	data["draft"] = ["lamp"]
	data["saved_at_ms"] = 5000
	if not state.restore(data) or not state.bulb or state.spoon:
		return false
	var updated := state.snapshot()
	return (
		not updated.has("saved_at_ms")
		and updated["draft"] == ["lamp"]
		and updated["version"] == GameState.SAVE_VERSION
		and data["version"] == 1
		and not data.has("spoon")
		and state.restore(original)
		and state.snapshot() == original
	)


func test_exact_and_excess_prices_do_not_allow_two_charges(_tree: SceneTree) -> bool:
	var prices := {"lamp": 12, "spoon": 36, "bulb": 60}
	for id: String in prices:
		for extra: float in [-1.0, 0.0, 100.125]:
			var state := GameState.new() if id == "lamp" else _load_state("lamp_automated")
			state.fear = prices[id] + extra
			var before := state.snapshot()
			var bought := state.buy_lamp() if id == "lamp" else state.buy(id)
			if extra < 0:
				if bought or state.snapshot() != before:
					return false
				continue
			if not bought or state.fear != extra:
				return false
			var after := state.snapshot()
			var repeated := state.buy_lamp() if id == "lamp" else state.buy(id)
			if repeated or state.snapshot() != after:
				return false
	return true


func test_upgrades_require_automated_kitchen(_tree: SceneTree) -> bool:
	for fixture in ["new_game", "workshop_unlocked"]:
		var state := _load_state(fixture)
		state.add_fear(500)
		var before := state.snapshot()
		if state.buy("spoon") or state.buy("bulb") or state.snapshot() != before:
			return false
	var kitchen := _load_state("lamp_automated")
	kitchen.add_fear(500)
	return not kitchen.buy("missing") and kitchen.fear == 500.0


func test_upgrade_orders_and_echo_rates(_tree: SceneTree) -> bool:
	for echo in [false, true]:
		for first in ["spoon", "bulb"]:
			var state := _load_state("first_request_solved" if echo else "lamp_automated")
			state.add_fear(96)
			if not _check_rate(state, 1.5 if echo else 1.0):
				return false
			if not state.buy(first) or not _check_rate(state, 4.5 if echo else 3.0):
				return false
			var second := "bulb" if first == "spoon" else "spoon"
			if not state.buy(second) or not _check_rate(state, 7.5 if echo else 5.0):
				return false
			var before := state.fear
			var manual := 1.875 if echo else 1.25
			if state.impulse() != manual or not state.press() or state.fear != before + manual:
				return false
	return true


func _check_rate(state: GameState, expected: float) -> bool:
	var before := state.fear
	state.advance(5000)
	return state.income() == expected and state.fear == before + expected * 5


func test_first_minute_idle_and_held_routes(_tree: SceneTree) -> bool:
	for held in [false, true]:
		var state := GameState.new()
		state.press()
		state.advance(6000)
		state.release()
		if not state.buy_lamp():
			return false
		if held:
			state.press()
		state.advance(12000 if held else 36000)
		state.release()
		if state.fear != 36.0 or not state.buy("spoon"):
			return false
		if held:
			state.press()
		state.advance(12000 if held else 20000)
		state.release()
		if state.fear != 60.0 or not state.buy("bulb"):
			return false
		if state.fear != 0.0 or state.elapsed_ms != (30000 if held else 62000):
			return false
	return true


func _load_state(id: String) -> GameState:
	var source := load(STATES + id + ".tres") as GameState
	return source.duplicate(true) as GameState
