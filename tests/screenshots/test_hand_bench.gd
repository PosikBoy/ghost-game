extends "res://tests/functional/episode_case.gd"


func test_workbench_and_ninas_attachments(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _both, true)


func _both() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	_game.options.hand = true
	for locale in ["ru", "en"]:
		var state := GameState.new()
		_game.state = state
		state.stage = GameState.AUTOMATED
		state.solved = true
		state.workshop_unlocked = true
		state.radio_solved = true
		state.open_room("workshop")
		_game.set_language(locale)
		if not await _frame("bench_entry_" + locale):
			return false
		await _tap("Workbench")
		await _tap("Whisk")
		if not await _frame("bench_plan_" + locale):
			return false
		for steps in [4, 8, 12]:
			var point := _button("Assemble").get_global_rect().get_center()
			_touch(point, true)
			_game.advance(2000)
			_touch(point, false)
			if not await _frame("bench_%d_%s" % [steps, locale]):
				return false
		state.assign_echo("kitchen")
		_game.advance(900000)
		await _tap("VisitNina")
		if not state.letter or not await _frame("tea_swirl_" + locale):
			return false
		if not await _tongs(locale):
			return false
	return true


func _tongs(locale: String) -> bool:
	var state := _game.state
	for id in ["House", "WorkshopDoor", "Workbench", "Tongs"]:
		await _tap(id)
	for count in 12:
		await _tap("Assemble")
	if not await _frame("bench_swap_" + locale):
		return false
	await _tap("InstallTool")
	await _tap("VisitNina")
	if state.room != "kitchen" or state.hand.installed != "tongs":
		printerr("Bench route failed ", state.snapshot())
		return false
	if not await _frame("sugar_steps_" + locale):
		return false
	return true


func _frame(label: String) -> bool:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame
	if _game.size != Vector2(_viewport.size):
		printerr("Overflow ", label, " ", _game.size)
		return false
	return await Snapshot.check(_viewport, label, true)
