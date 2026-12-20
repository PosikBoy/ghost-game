extends RefCounted


func test_case_history_requires_a_tea_address_and_restores_atomically(_tree: SceneTree) -> bool:
	var state := GameState.new()
	var old := state.snapshot()
	old.erase("doors")
	old.erase("alarm")
	if not state.restore(old):
		return false
	var bells := DoorPair.new()
	bells.add(0, "relay")
	bells.add(1, "spoon")
	bells.submit()
	var alarm := AlarmCase.new()
	alarm.try_version("spoon")
	var before := state.snapshot()
	var bad := old.duplicate(true)
	bad["alarm"] = alarm.snapshot()
	if state.restore(bad):
		return false
	bad.erase("alarm")
	bad["doors"] = bells.snapshot()
	if state.restore(bad) or before != state.snapshot():
		return false
	state.stage = 3
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	for i in 3:
		state.tea.reveal()
		state.tea.submit()
	state.doors = bells
	state.alarm = alarm
	bells.add(0, "photo")
	bells.add(0, "spoon")
	bells.add(1, "indicator")
	bells.add(1, "relay")
	bells.submit()
	var restored := GameState.new()
	return (
		restored.restore(JSON.parse_string(JSON.stringify(state.snapshot())))
		and restored.doors.first == "slippers"
		and restored.doors.seen("lawyer")
		and restored.alarm.scene_id() == "weekend"
		and restored.restore(old)
		and restored.doors.first.is_empty()
		and not restored.alarm.solved
	)
