extends "res://tests/functional/episode_case.gd"


func test_two_channels_on_the_same_shelf(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _buy)


func _buy() -> bool:
	var state := _game.state
	_game.options.large = true
	state.stage = 3
	state.solved = true
	state.spoon = true
	state.bulb = true
	state.workshop_unlocked = true
	state.assign_echo("kitchen")
	_game.refresh()
	if _button("Reels").is_visible_in_tree():
		return false
	state.radio_solved = true
	state.add_fear(160)
	_game.refresh()
	await _viewport.get_tree().process_frame
	await _tap("Reels")
	var kitchen := _button("ReelKitchen")
	var workshop := _button("ReelWorkshop")
	if (
		not kitchen.disabled
		or not kitchen.text.contains("360")
		or not workshop.text.contains("160")
	):
		return false
	await _tap("ReelWorkshop")
	if not state.radio or state.fear != 0 or state.income() != 11.5:
		return false
	await _language("English")
	if not kitchen.text.contains("14.5") or not workshop.text.contains("13.5"):
		return false
	return await _touches(kitchen)


func _touches(kitchen: Button) -> bool:
	var state := _game.state
	_game.advance(1000)
	state.fear = 120000.5
	_game.refresh()
	await _viewport.get_tree().process_frame
	var point := kitchen.get_global_rect().get_center()
	_touch(point, true)
	_drag(point + Vector2.UP * 30, Vector2.UP * 30)
	_touch(point, false)
	if state.fear != 120000.5:
		return false
	var mute := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	await _tap("ReelKitchen")
	await _tap("ReelKitchen")
	AudioServer.set_bus_mute(0, mute)
	if state.fear != 119640.5 or state.reels.level("kitchen") != 1 or state.income() != 14.5:
		return false
	return await _complete()


func _complete() -> bool:
	var state := _game.state
	for level in 5:
		for room: String in ["kitchen", "workshop"]:
			if state.reels.level(room) > level:
				continue
			_game.advance(501)
			await _tap("Reel" + room.capitalize())
			if state.reels.level(room) != level + 1 or state.room != room:
				return false
	var before := state.fear
	_game.advance(1000)
	await _tap("ReelKitchen")
	_game.advance(1000)
	if state.income() != 166.5 or state.fear != before + 333 or state.reels.selected != "kitchen":
		return false
	await _tap("CloseReels")
	var art := _game.find_children("*", "ReelArt", true, false).front() as ReelArt
	if not art._highlighted:
		return false
	_game.enter("workshop")
	if art._highlighted:
		return false
	_game.enter("kitchen")
	return await _transfer()


func _transfer() -> bool:
	var state := _game.state
	await _tap("Shift")
	if (
		not _button("AssignOther").text.contains("166")
		or not _button("Assign").text.contains("166.5")
	):
		return false
	await _tap("AssignOther")
	return state.income() == 166 and state.echo == "workshop"
