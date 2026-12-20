extends "res://tests/functional/episode_case.gd"


func test_two_channels_on_the_same_shelf(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _buy)


func test_language_change_cancels_reel_purchase(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _change_language)


func test_listening_blocks_second_finger_purchase(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _listen_first)


func test_workshop_entry_matches_radio_price(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _entry_price)


func _entry_price() -> bool:
	for locale in ["ru", "en"]:
		var state := GameState.new()
		state.stage = GameState.AUTOMATED
		state.solved = true
		state.workshop_unlocked = true
		state.radio_solved = true
		state.add_fear(160)
		_game.state = state
		_game.enter("workshop")
		_game.set_language(locale)
		await _viewport.get_tree().process_frame
		var entry := _button("Reels")
		if not entry.is_visible_in_tree() or not entry.text.contains("160"):
			printerr("Unexpected workshop entry price: ", entry.text)
			return false
		await _tap("Reels")
		await _tap("ReelWorkshop")
		await _tap("CloseReels")
		if not state.radio or state.fear != 0 or not entry.text.contains("360"):
			return false
	return true


func _open_deck(locale: String, has_recording := false) -> void:
	var state := GameState.new()
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	state.radio = true
	state.add_fear(360)
	if has_recording:
		state.reels.install("kitchen")
	_game.state = state
	_game.set_language(locale)
	await _viewport.get_tree().process_frame
	await _tap("Reels")


func _change_language() -> bool:
	for locale in ["ru", "en"]:
		await _open_deck(locale)
		var offer := _button("ReelKitchen") as ActionButton
		var point := offer.get_global_rect().get_center()
		_touch(point, true)
		if not offer.is_held():
			return false
		var next := "en" if locale == "ru" else "ru"
		_game.set_language(next)
		_touch(point, false)
		await _viewport.get_tree().process_frame
		if _game.options.language != next or not await _buy_separately("kitchen"):
			return false
	return true


func _listen_first() -> bool:
	for locale in ["ru", "en"]:
		await _open_deck(locale, true)
		var listen := _button("HearKitchen") as ActionButton
		var first := listen.get_global_rect().get_center()
		var second := _button("ReelWorkshop").get_global_rect().get_center()
		_touch(first, true)
		if not listen.is_held():
			return false
		_touch(second, true, false, 1)
		_touch(second, false, false, 1)
		_touch(first, false)
		await _viewport.get_tree().process_frame
		if _game.state.reels.selected != "kitchen" or not await _buy_separately("workshop"):
			return false
	return true


func _buy_separately(room: String) -> bool:
	var state := _game.state
	if state.fear != 360 or state.reels.level(room) != 0:
		return false
	await _tap("Reel" + room.capitalize())
	return state.fear == 0 and state.reels.level(room) == 1 and state.room == room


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
