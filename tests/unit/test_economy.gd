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


func test_independent_taps_each_pay_once(_tree: SceneTree) -> bool:
	var state := GameState.new()
	for i in 4:
		if i > 0:
			state.advance(150)
		if not state.press() or state.press() or state.fear != i + 1:
			return false
		state.release()
	state.advance(5000)
	return state.fear == 4.0 and state.stage == 2


func test_new_hold_starts_its_own_repeat_interval(_tree: SceneTree) -> bool:
	var state := GameState.new()
	state.press()
	state.advance(499)
	state.release()
	if not state.press():
		return false
	state.advance(499)
	if state.fear != 2:
		return false
	state.advance(2)
	state.release()
	state.advance(6000)
	return state.fear == 3.0


func test_manual_signal_excludes_passive_income_and_batches_repeats(_tree: SceneTree) -> bool:
	var state := _load_state("first_request_solved")
	var amounts: Array[float] = []
	state.manual_earned.connect(func(amount: float) -> void: amounts.append(amount))
	state.add_fear(36)
	if not state.buy("spoon") or state.income() != 4.5:
		return false
	state.press()
	state.advance(1500)
	state.release()
	state.advance(1000)
	return amounts == [1.125, 2.25] and state.fear == 14.625


func test_legacy_cooldown_never_blocks_a_new_tap(_tree: SceneTree) -> bool:
	var state := GameState.new()
	var saved := state.snapshot()
	saved["cooldown_ms"] = 499
	return state.restore(saved) and state.press() and state.fear == 1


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
	if state.room != "workshop" or state.fear != 1.5 or not state.press() or state.fear != 2.5:
		return false
	state.release()
	state.advance(500)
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
		{"version": 0},
		{"fear": -1},
		{"stage": 1.5},
		{"room": "workshop"}
	]:
		var data := original.duplicate()
		data.merge(invalid, true)
		if state.restore(data) or state.snapshot() != original:
			return false
	return not state.restore({})


func _load_state(id: String) -> GameState:
	var source := load(STATES + id + ".tres") as GameState
	return source.duplicate(true) as GameState


func test_migration_keeps_additional_data_and_requires_upgrade_flags_in_v2(
	_tree: SceneTree
) -> bool:
	var original := _load_state("lamp_automated").snapshot()
	var data := original.duplicate()
	data.erase("spoon")
	data["version"] = 2
	var state := GameState.new()
	if state.restore(data):
		return false
	data["version"] = 1
	data["bulb"] = true
	data["draft"] = ["lamp"]
	data["saved_at_ms"] = 5000
	if not state.restore(data) or not state.bulb or state.spoon:
		return false
	data["draft"].clear()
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
