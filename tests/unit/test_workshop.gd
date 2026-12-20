extends RefCounted


func _kitchen() -> GameState:
	var state := GameState.new()
	state.add_fear(12)
	state.buy_lamp()
	state.nina.reveal()
	state.submit()
	return state


func _both_rooms() -> GameState:
	var state := _kitchen()
	state.add_fear(316)
	state.buy("spoon")
	state.buy("workshop")
	state.open_room("workshop")
	state.semyon.reveal()
	state.submit()
	state.buy("radio")
	state.assign_echo("kitchen")
	return state


func test_unlock_and_radio_purchase_boundaries(_tree: SceneTree) -> bool:
	var state := _kitchen()
	state.add_fear(119)
	if state.buy("workshop") or state.open_room("workshop"):
		return false
	state.add_fear(1)
	if not state.buy("workshop") or state.room != "kitchen" or state.fear != 0.0:
		return false
	state.add_fear(159)
	if state.buy("workshop") or not state.open_room("workshop") or state.buy("radio"):
		return false
	state.add_fear(1)
	if not state.buy("radio") or state.fear != 0.0 or state.income() != 5.0:
		return false
	state.add_fear(160)
	return not state.buy("radio") and not state.buy("spoon") and state.fear == 160.0


func test_semyon_can_answer_without_automation(_tree: SceneTree) -> bool:
	var state := _kitchen()
	state.add_fear(120)
	state.buy("workshop")
	state.open_room("workshop")
	if state.assign_echo("workshop"):
		return false
	state.semyon.choose("knock")
	state.semyon.choose("radio")
	if not state.submit() or not state.radio_solved or not state.assign_echo("workshop"):
		return false
	state.advance(900000)
	state.semyon.reveal()
	return state.submit() and state.radio_letter and not state.letter and state.fear == 900.0


func test_shift_transfer_preserves_last_second_and_both_letters(_tree: SceneTree) -> bool:
	var state := _both_rooms()
	state.advance(899000)
	if state.income() != 8.5 or not state.assign_echo("workshop") or state.income() != 9.0:
		return false
	state.advance(900000)
	if state.letter or not state.radio_letter or state.echo_ms != 899000:
		return false
	state.assign_echo("kitchen")
	state.advance(1000)
	if not state.letter or state.fear != 15750.0:
		return false
	state.assign_echo("workshop")
	state.advance(1000)
	return state.fear == 15759.0 and state.radio_ms == 900000 and state.echo_ms == 900000


func test_extra_bulb_changes_best_echo_room(_tree: SceneTree) -> bool:
	var state := _both_rooms()
	state.open_room("kitchen")
	state.add_fear(60)
	if not state.buy("bulb") or state.income() != 11.5:
		return false
	return state.assign_echo("workshop") and state.income() == 11.0


func test_workshop_save_round_trip_and_old_defaults(_tree: SceneTree) -> bool:
	var state := _both_rooms()
	state.assign_echo("workshop")
	state.advance(901000)
	var saved: Dictionary = JSON.parse_string(JSON.stringify(state.snapshot()))
	var restored := GameState.new()
	if not restored.restore(saved) or restored.snapshot() != state.snapshot():
		return false
	for key in [
		"radio",
		"radio_solved",
		"radio_ms",
		"radio_letter",
		"radio_letter_at_ms",
		"radio_letter_read",
		"semyon_reply"
	]:
		saved.erase(key)
	saved["echo"] = ""
	return (
		restored.restore(saved)
		and restored.workshop_unlocked
		and not restored.radio_solved
		and not restored.radio_letter
		and restored.radio_ms == 0
		and restored.income() == 3.0
	)


func test_invalid_workshop_progress_is_rejected_atomically(_tree: SceneTree) -> bool:
	var state := _kitchen()
	var original := state.snapshot()
	for invalid in [
		{"radio": true},
		{"radio_solved": true},
		{"radio_ms": 1},
		{"radio_ms": 0.1},
		{"radio_ms": "0"},
		{"radio_letter": true},
		{"echo": "workshop"}
	]:
		if state.restore(original.merged(invalid, true)) or state.snapshot() != original:
			return false
	return true
