extends "res://tests/functional/episode_case.gd"


func test_tea_choices_and_meetings(tree: SceneTree) -> bool:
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
		_game.set_language(locale)
		_game.enter("workshop")
		await _viewport.get_tree().process_frame
		await _viewport.get_tree().process_frame
		await _tap("Tea")
		ok = await _frame("tea_call_" + locale) and ok
		await _tap("TeaReveal")
		await _tap("TeaSend")
		await _tap("TeaRelay")
		await _tap("TeaMic")
		state.fear = 360
		_game.refresh()
		ok = await _frame("tea_cat_" + locale) and ok
		await _tap("TeaReveal")
		await _tap("TeaSend")
		for room: String in ["kitchen", "workshop"]:
			var invite := state.snapshot()
			if room == "workshop":
				await _tap("TeaRelay")
			else:
				await _tap("TeaPhoto")
				await _tap("TeaSpoon")
			ok = await _frame("tea_invite_" + room + "_" + locale) and ok
			await _tap("TeaSend")
			await _tap("TeaVisit")
			if state.tea.destination != room or state.room != room:
				return false
			ok = await _frame("tea_meet_" + room + "_" + locale) and ok
			await _tap("Journal")
			ok = await _frame("tea_address_" + room + "_" + locale) and ok
			await _tap("JournalBack")
			if room == "kitchen":
				if not state.restore(invite):
					return false
				_game.refresh()
				await _viewport.get_tree().process_frame
				await _tap("Tea")
	return ok


func _frame(label: String) -> bool:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame
	if _game.size != Vector2(_viewport.size):
		printerr("Overflow ", label, " ", _game.size)
		return false
	return await Snapshot.check(_viewport, label, true)
