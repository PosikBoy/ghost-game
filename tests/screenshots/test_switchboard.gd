extends "res://tests/functional/episode_case.gd"


func test_three_calls_and_local_record(tree: SceneTree) -> bool:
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
		await _tap("Switchboard")
		var actions := {
			"calls": "Call1 Photo",
			"bowl": "Photo Relay Mic Call0 Night Call2 Photo Send",
			"left": "Next Relay Call1 Photo Spoon Call2 Mic Send",
			"whiskers": "Next Spoon Call1 Indicator Relay Call2 Night Send",
			"editor": "Create Photo Spoon Call1 Mic Call2 Indicator",
			"own": "Send",
			"minimum": "Relay Call1 Mic Call2 Indicator Send",
		}
		for scene: String in actions:
			for id in actions[scene].split(" "):
				await _tap("Switch" + id)
			ok = await _frame("switch_" + scene + "_" + locale) and ok
		if not state.board.won or state.board.record() != 3:
			return false
		await _tap("SwitchClose")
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
