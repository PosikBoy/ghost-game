extends "res://tests/functional/episode_case.gd"


func test_spoon_and_bilingual_shift_timer(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _spoon_and_timer)


func test_optional_bulb_at_sixty(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _optional_bulb)


func _start_shift(language: String) -> void:
	await _language(language)
	_game.state.stage = GameState.AUTOMATED
	_game.state.solved = true
	_game.refresh()
	await _game.get_tree().process_frame
	await _tap("Shift")
	await _tap("Assign")


func _spoon_and_timer() -> bool:
	await _start_shift("Russian")
	var state := _game.state
	if state.echo != "kitchen" or state.fear != 0 or not _label("Rate").contains("+1,5/с"):
		printerr("Assigning a shift at zero should boost the lamp: ", _label("Rate"))
		return false
	await _tap("GoodsTab")
	_game.advance(23999)
	await _tap("Spoon")
	if state.spoon or state.fear >= 36:
		return false
	_game.advance(1)
	if state.fear != 36:
		return false
	await _tap("Spoon")
	if not state.spoon or state.fear != 0 or not _label("Rate").contains("+4,5/с"):
		printerr("Expected the spoon for 36 and a boosted rate: ", _label("Rate"))
		return false
	_game.advance(36000)
	if not _label("Line").contains("Нин") or not _label("Line").contains("14 минут"):
		printerr("Expected Nina with 14 minutes left: ", _label("Line"))
		return false
	return await _switch_and_resume()


func _switch_and_resume() -> bool:
	await _language("English")
	var state := _game.state
	if (
		state.echo != "kitchen"
		or state.echo_ms != 60000
		or state.fear != 162
		or not _label("Rate").contains("+4.5/s")
		or not _label("Line").contains("Nina")
		or not _label("Line").contains("14 minutes")
	):
		printerr("Expected an uninterrupted shift in English: ", _label("Line"))
		return false
	await _tap("EchoTab")
	await _tap("Assign")
	_game.advance(10000)
	if state.echo != "" or state.echo_ms != 60000 or state.fear != 192:
		printerr("Unassigned kitchen should earn base income without advancing Nina's letter")
		return false
	await _tap("Assign")
	await _tap("Done")
	_game.advance(1000)
	return (
		_button("Shift").is_visible_in_tree()
		and state.echo == "kitchen"
		and state.echo_ms == 61000
		and state.fear == 196.5
		and not state.bulb
	)


func _optional_bulb() -> bool:
	await _start_shift("English")
	await _tap("GoodsTab")
	_game.advance(40000)
	if _game.state.fear != 60:
		return false
	await _tap("Bulb")
	return (
		_game.state.bulb
		and not _game.state.spoon
		and _game.state.fear == 0
		and _label("Rate").contains("+4.5/s")
	)


func test_shift_accepts_only_first_simultaneous_purchase(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _two_fingers)


func _two_fingers() -> bool:
	await _start_shift("English")
	await _tap("GoodsTab")
	_game.advance(64000)
	var spoon := _button("Spoon").get_global_rect().get_center()
	var bulb := _button("Bulb").get_global_rect().get_center()
	_touch(spoon, true)
	_touch(bulb, true, false, 1)
	_touch(spoon, false)
	_touch(bulb, false, false, 1)
	var state := _game.state
	if not state.spoon or state.bulb or state.fear != 60:
		printerr("Simultaneous shift purchases: ", state.snapshot())
		return false
	await _tap("Bulb")
	return state.bulb and state.fear == 0
