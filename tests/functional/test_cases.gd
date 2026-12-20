extends "res://tests/functional/episode_case.gd"


func test_door_draft_across_alarm_and_restart(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _restart_case)


func test_both_endings_before_alarm_and_mail(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _bells_first)


func test_back_before_ring_keeps_both_routes(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _both_languages.bind(_back_before_ring))


func test_first_alarm_version_wins_over_second_touch(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _both_languages.bind(_relay_before_spoon))


func _both_languages(scenario: Callable) -> bool:
	for locale in ["ru", "en"]:
		_game.state = GameState.new()
		_game.set_language(locale)
		await _after_tea(true)
		if not await scenario.call():
			printerr(scenario.get_method(), " ", locale, " ", _game.state.snapshot())
			return false
		await _tap("JournalBack")
	return true


func _competing_taps(first: String, second: String, release_first := false) -> void:
	var held := _button(first).get_global_rect().get_center()
	var other := _button(second).get_global_rect().get_center()
	_touch(held, true)
	_touch(other, true, false, 1)
	if release_first:
		_touch(held, false)
		_touch(other, false, false, 1)
	else:
		_touch(other, false, false, 1)
		_touch(held, false)
	await _viewport.get_tree().process_frame


func _back_before_ring() -> bool:
	var pair := _game.state.doors
	for id in ["Bells", "BellRelay", "BellSpoon"]:
		await _tap(id)
	if pair.preview() != "slippers" or _button("Ring").disabled:
		return false
	var draft := pair.snapshot()
	await _competing_taps("CasesBack", "Ring")
	if not _button("Bells").is_visible_in_tree() or pair.snapshot() != draft:
		return false
	await _tap("Bells")
	await _tap("Ring")
	if pair.first != "slippers" or _label("DoorPreview") != tr("bells.end.slippers"):
		return false
	await _tap("CasesBack")
	return true


func _relay_before_spoon() -> bool:
	var alarm := _game.state.alarm
	await _tap("Alarm")
	await _competing_taps("AlarmRelay", "AlarmSpoon")
	if alarm.solved or alarm.version != "relay" or alarm.mistakes != 1:
		return false
	await _competing_taps("AlarmIndicator", "AlarmSpoon", true)
	if alarm.solved or alarm.version != "indicator" or alarm.mistakes != 2:
		return false
	await _tap("AlarmSpoon")
	await _tap("AlarmClose")
	return alarm.scene_id() == "weekend" and _button("Alarm").is_visible_in_tree()


func _after_tea(kitchen: bool) -> void:
	var state := _game.state
	state.stage = 3
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	for i in 2:
		state.tea.reveal()
		state.tea.submit()
	if kitchen:
		state.tea.choose("photo")
		state.tea.choose("spoon")
	else:
		state.tea.choose("relay")
	state.tea.submit()
	_game.options.large = true
	_game.options.reduced = true
	_game.enter(state.tea.destination)
	await _viewport.get_tree().process_frame
	await _tap("Journal")


func _restart_case() -> bool:
	var path := "user://cases_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_game.time_source = func() -> int: return 100000
	_game.session.start(path + ".json", _game.state, 100000)
	await _after_tea(false)
	var ok := await _round_trip(path)
	_game.free()
	for suffix in [".json", ".json.bak", ".cfg"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	return ok


func _round_trip(path: String) -> bool:
	await _tap("Bells")
	await _tap("BellPhoto")
	if not _button("Ring").disabled or not _button("BellRelay").disabled:
		return false
	await _tap("CasesBack")
	if not await _solve_alarm():
		return false
	var copy := GameState.new()
	if (
		not SaveGame.new(path + ".json").load_into(copy, 100000)
		or copy.snapshot() != _game.state.snapshot()
	):
		return false
	_game.free()
	_game = MAIN.instantiate() as Main
	_game.profile = path
	_game.time_source = func() -> int: return 100000
	_viewport.add_child(_game)
	_game.set_process(false)
	await _viewport.get_tree().process_frame
	await _tap("Journal")
	await _tap("Bells")
	var state := _game.state
	if state.doors.row(0) != PackedStringArray(["photo"]) or state.alarm.scene_id() != "weekend":
		return false
	await _tap("BellSpoon")
	await _tap("BellIndicator")
	await _tap("BellRelay")
	if _label("DoorPreview") != tr("bells.order.lawyer"):
		return false
	await _tap("Ring")
	return state.doors.first == "lawyer" and state.tea.destination == "workshop" and state.fear == 0


func _solve_alarm() -> bool:
	await _tap("Alarm")
	var alarm := _game.state.alarm
	await _tap("AlarmRelay")
	var first := _label("AlarmFeedback")
	if alarm.solved or alarm.version != "relay" or first.is_empty():
		return false
	await _tap("AlarmIndicator")
	if alarm.solved or alarm.version != "indicator" or _label("AlarmFeedback") == first:
		return false
	await _tap("AlarmHint")
	if not alarm.hinted or alarm.solved:
		return false
	await _tap("AlarmSpoon")
	var inscription := _game.find_child("AlarmInscription", true, false) as Label
	if not alarm.solved or not inscription.is_visible_in_tree() or inscription.text.is_empty():
		return false
	await _language("English")
	await _tap("AlarmRelay")
	await _tap("AlarmClose")
	return alarm.scene_id() == "weekend"


func _bells_first() -> bool:
	_game.state.solved = true
	_game.state.stage = 3
	_game.refresh()
	await _viewport.get_tree().process_frame
	await _tap("Journal")
	if _button("Bells").is_visible_in_tree() or _button("Alarm").is_visible_in_tree():
		return false
	await _tap("JournalBack")
	await _after_tea(true)
	var state := _game.state
	state.assign_echo("kitchen")
	state.advance(899000)
	await _tap("Bells")
	await _tap("BellRelay")
	if not _button("BellIndicator").disabled or _button("BellSpoon").disabled:
		return false
	await _tap("BellSpoon")
	await _tap("Undo0")
	await _tap("Undo1")
	await _tap("Call0")
	if _button("BellPhoto").disabled or not _button("Ring").disabled:
		return false
	await _tap("BellRelay")
	await _tap("BellSpoon")
	_game.advance(1000)
	if not state.letter or state.letter_read or not _button("Ring").is_visible_in_tree():
		return false
	if _label("DoorPreview") != tr("bells.order.slippers"):
		return false
	return await _both_scenes()


func _both_scenes() -> bool:
	var state := _game.state
	var money := state.fear
	await _tap("Ring")
	await _tap("CasesBack")
	await _tap("Bells")
	await _tap("Call1")
	await _tap("BellIndicator")
	await _tap("BellRelay")
	await _tap("BellPhoto")
	await _language("Russian")
	await _tap("BellSpoon")
	await _tap("Ring")
	if state.doors.first != "slippers" or not state.doors.seen("lawyer"):
		return false
	await _tap("WatchSlippers")
	if _label("DoorPreview") != tr("bells.end.slippers"):
		return false
	await _tap("WatchLawyer")
	if _label("DoorPreview") != tr("bells.end.lawyer"):
		return false
	await _tap("CasesBack")
	return (
		await _solve_alarm()
		and state.tea.destination == "kitchen"
		and state.letter
		and not state.letter_read
		and state.fear == money
		and state.doors.first == "slippers"
	)
