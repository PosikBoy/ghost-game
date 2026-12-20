extends "res://tests/functional/episode_case.gd"


func test_two_orders_and_alarm_evidence(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _frames, true)


func _frames() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	var ok := true
	for locale in ["ru", "en"]:
		_game.state = GameState.new()
		var state := _game.state
		state.stage = 3
		state.solved = true
		state.workshop_unlocked = true
		state.radio_solved = true
		for i in 3:
			state.tea.reveal()
			state.tea.submit()
		_game.set_language(locale)
		await _viewport.get_tree().process_frame
		await _tap("Journal")
		await _tap("Bells")
		ok = await _frame("bells_start_" + locale) and ok
		await _tap("BellRelay")
		await _tap("BellSpoon")
		ok = await _frame("bells_first_" + locale) and ok
		await _tap("Ring")
		ok = await _frame("bells_slippers_" + locale) and ok
		await _tap("SwitchOrder")
		await _tap("BellPhoto")
		await _tap("BellSpoon")
		await _tap("BellIndicator")
		await _tap("BellRelay")
		ok = await _frame("bells_other_" + locale) and ok
		await _tap("Ring")
		ok = await _frame("bells_lawyer_" + locale) and ok
		await _tap("SwitchOrder")
		ok = await _frame("bells_replay_" + locale) and ok
		await _tap("CasesBack")
		await _tap("Alarm")
		for id: String in ["relay", "indicator", "spoon"]:
			await _tap("Alarm" + id.capitalize())
			ok = await _frame("alarm_" + id + "_" + locale) and ok
		if not state.doors.seen("lawyer") or not state.alarm.solved:
			return false
		await _tap("AlarmClose")
		await _tap("JournalBack")
	return ok


func _frame(label: String) -> bool:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame
	if _game.size != Vector2(_viewport.size):
		printerr("Overflow ", label, " ", _game.size)
		return false
	var rects: Array[Rect2] = []
	for button: Button in _game.find_child("JournalView", true, false).find_children(
		"*", "Button", true, false
	):
		if not button.is_visible_in_tree():
			continue
		var area := button.get_global_rect()
		if area.size.x < 48 or area.size.y < 48:
			printerr("Small target ", label, " ", button.name, " ", area)
			return false
		for prior in rects:
			if prior.grow(8).intersects(area):
				printerr("Gap ", label, " ", button.name, " ", prior, " ", area)
				return false
		rects.append(area)
	return await Snapshot.check(_viewport, label, true)
