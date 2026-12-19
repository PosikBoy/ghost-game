extends "res://tests/functional/episode_case.gd"


func test_upstairs_solution_then_radio(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _upstairs)


func _upstairs() -> bool:
	await _language("English")
	var state := _game.state
	state.stage = 3
	state.solved = true
	state.assign_echo("kitchen")
	state.add_fear(120)
	_game.refresh()
	await _game.get_tree().process_frame
	await _tap("House")
	var start := _button("Unlock").get_global_rect().get_center()
	_touch(start, true)
	_drag(start - Vector2(0, 32), Vector2(0, -32))
	_touch(start, false)
	if state.workshop_unlocked or state.fear != 120:
		return false
	await _tap("Unlock")
	if state.room != "workshop" or state.fear != 0 or not _label("Hint").contains("Radio"):
		return false
	await _tap("Reply")
	await _tap("Radio")
	await _tap("Knock")
	await _tap("Send")
	if state.semyon.mistakes != 1 or state.radio_solved:
		return false
	await _tap("Knock")
	await _tap("Radio")
	await _tap("Send")
	if state.radio or not state.radio_solved or not _label("Line").contains("03:17"):
		return false
	_game.advance(110000)
	await _tap("BuyRadio")
	if state.income() != 5.5 or state.fear != 5:
		return false
	await _tap("Shift")
	await _tap("Assign")
	await _tap("Done")
	_game.advance(500)
	await _tap("House")
	await _tap("KitchenDoor")
	return (
		state.room == "kitchen"
		and state.echo_ms == 110000
		and state.radio_ms == 500
		and state.income() == 7.0
	)
