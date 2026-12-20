extends RefCounted


func _workshop() -> GameState:
	var state := GameState.new()
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	state.spoon = true
	state.radio = true
	state.assign_echo("workshop")
	state.open_room("workshop")
	return state


func test_only_a_workbench_press_advances_the_chosen_tool(_tree: SceneTree) -> bool:
	var state := _workshop()
	state.assign_echo("")
	state.radio_solved = false
	if state.press_hand("whisk") or state.install_hand("whisk"):
		return false
	state.radio_solved = true
	state.answering = true
	if state.press_hand("whisk"):
		return false
	state.answering = false
	state.open_room("kitchen")
	if state.press_hand("whisk") or state.fear != 0:
		return false
	state.press()
	state.advance(6000)
	state.open_room("workshop")
	state.advance(6000)
	if state.press_hand("") or state.press_hand("fork") or state.install_hand("tongs"):
		return false
	if state.hand.steps("whisk") != 0 or state.hand.steps("tongs") != 0:
		return false
	return (
		state.press_hand("whisk")
		and not state.press_hand("tongs")
		and not state.press()
		and state.hand.steps("whisk") == 1
		and state.hand.steps("tongs") == 0
	)


func test_hand_repeat_pays_only_twelve_impulses_and_keeps_passive_income(_tree: SceneTree) -> bool:
	var state := _workshop()
	var amounts: Array[float] = []
	state.manual_earned.connect(func(amount: float) -> void: amounts.append(amount))
	if state.income() != 9 or not state.press_hand("whisk") or state.fear != 2.25:
		return false
	state.advance(6000)
	if state.fear != 81 or amounts != [2.25, 24.75] or state.hand.installed != "whisk":
		return false
	if state.press_hand("whisk") or state.install_hand("whisk"):
		return false
	state.advance(24000)
	var batched := _workshop()
	batched.press_hand("whisk")
	batched.advance(30000)
	return (
		state.fear == 297
		and state.hand.steps("whisk") == 12
		and state.hand.steps("tongs") == 0
		and state.snapshot() == batched.snapshot()
		and amounts == [2.25, 24.75]
		and state.press_hand("tongs")
		and state.hand.steps("tongs") == 1
	)


func test_separate_parts_survive_restart_on_step_eleven(_tree: SceneTree) -> bool:
	var state := _workshop()
	state.press_hand("whisk")
	state.advance(2000)
	state.release()
	state.press_hand("tongs")
	state.advance(2500)
	state.release()
	if state.hand.steps("whisk") != 4 or state.hand.steps("tongs") != 5:
		return false
	state.press_hand("whisk")
	state.advance(2000)
	if state.hand.steps("whisk") != 8 or not state.hand.installed.is_empty():
		return false
	state.advance(1500)
	var path := "user://hand_%s_%s.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var restored := GameState.new()
	var ok := (
		state.hand.steps("whisk") == 11
		and SaveGame.new(path).save(state, 1000)
		and SaveGame.new(path).load_into(restored, 61000)
		and restored.fear == state.fear + 540
		and restored.hand.steps("whisk") == 11
		and restored.hand.steps("tongs") == 5
		and restored.press_hand("whisk")
		and restored.hand.installed == "whisk"
		and restored.hand.steps("whisk") == 12
		and restored.fear == state.fear + 542.25
	)
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	return ok


func test_first_tool_auto_installs_second_requires_explicit_choice(_tree: SceneTree) -> bool:
	var state := _workshop()
	state.press_hand("tongs")
	state.advance(5500)
	if state.hand.steps("tongs") != 11 or state.install_hand("tongs"):
		return false
	state.advance(1)
	if state.hand.installed != "tongs" or state.install_hand("whisk"):
		return false
	state.press_hand("whisk")
	state.advance(900000)
	if state.hand.installed != "tongs" or not state.radio_letter or state.radio_letter_read:
		return false
	state.open_room("kitchen")
	if state.install_hand("whisk") or state.press_hand("tongs"):
		return false
	state.open_room("workshop")
	var expected := state.snapshot()
	expected.hand.installed = "whisk"
	if not state.install_hand("whisk") or state.snapshot() != expected:
		return false
	var copy := GameState.new()
	return (
		copy.restore(JSON.parse_string(JSON.stringify(state.snapshot())))
		and copy.hand.installed == "whisk"
		and copy.install_hand("tongs")
		and copy.hand.installed == "tongs"
		and copy.income() == 9
		and copy.echo == "workshop"
		and copy.radio_letter
		and not copy.radio_letter_read
	)


func test_old_profile_resets_both_tools_without_losing_the_second_clue(_tree: SceneTree) -> bool:
	var state := _workshop()
	var legacy := state.snapshot()
	legacy.erase("hand")
	state.press_hand("whisk")
	state.advance(6000)
	state.press_hand("tongs")
	return (
		state.restore(legacy)
		and state.radio_solved
		and state.hand.installed.is_empty()
		and state.hand.steps("whisk") == 0
		and state.hand.steps("tongs") == 0
		and state.press_hand("tongs")
		and state.hand.steps("tongs") == 1
	)


func test_invalid_hand_progress_is_rejected_atomically(_tree: SceneTree) -> bool:
	var state := _workshop()
	state.press_hand("whisk")
	state.release()
	var before := state.snapshot()
	var bad := _workshop().snapshot()
	for invalid: Variant in [
		null,
		{"whisk": 0, "tongs": 0, "installed": "", "selected": "fork"},
		{},
		{"whisk": 1, "installed": ""},
		{"whisk": true, "tongs": 0, "installed": ""},
		{"whisk": -1, "tongs": 0, "installed": ""},
		{"whisk": 0, "tongs": 13, "installed": ""},
		{"whisk": 2.5, "tongs": 0, "installed": ""},
		{"whisk": 0, "tongs": INF, "installed": ""},
		{"whisk": 12, "tongs": 0, "installed": ""},
		{"whisk": 12, "tongs": 0, "installed": "tongs"},
		{"whisk": 12, "tongs": 12, "installed": "fork"},
		{"whisk": 0, "tongs": 0, "installed": 1}
	]:
		bad.hand = invalid
		if state.restore(bad) or state.snapshot() != before:
			return false
	bad.hand = before.hand
	bad.radio_solved = false
	bad.echo = ""
	return not state.restore(bad) and state.snapshot() == before
