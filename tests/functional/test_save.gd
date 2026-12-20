extends "res://tests/functional/episode_case.gd"

var _path := "user://test_progress_%s_%s.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func test_repeated_pause_keeps_first_offline_timestamp(tree: SceneTree) -> bool:
	return await _restart_while_paused(tree, Node.NOTIFICATION_APPLICATION_PAUSED)


func test_close_during_pause_keeps_first_offline_timestamp(tree: SceneTree) -> bool:
	return await _restart_while_paused(tree, Node.NOTIFICATION_WM_CLOSE_REQUEST)


func _restart_while_paused(tree: SceneTree, second_event: int) -> bool:
	var original := TranslationServer.get_locale()
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(320, 640)
	tree.root.add_child(_viewport)
	_open_game(1000)
	await tree.process_frame
	await tree.process_frame
	_game.state.add_fear(12)
	_game.refresh()
	await tree.process_frame
	await _tap("BuyLamp")
	var ok := _game.state.income() == 1 and _game.state.fear == 0
	_game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_game.time_source = func() -> int: return 61000
	_game.notification(second_event)
	_game.free()
	for expected_gain in [120, 0]:
		_open_game(121000)
		ok = ok and _game.state.fear == 120 and _game.session.saves.offline_gain == expected_gain
		_game.free()
	_viewport.free()
	_cleanup()
	TranslationServer.set_locale(original)
	return ok


func _open_game(now: int) -> void:
	_game = MAIN.instantiate() as Main
	_game.profile = _path.get_basename()
	_game.time_source = func() -> int: return now
	_viewport.add_child(_game)
	_game.set_process(false)


func test_offline_credit_survives_relaunch_once(_tree: SceneTree) -> bool:
	var state := GameState.new()
	state.add_fear(12)
	state.buy_lamp()
	var ok := (
		SaveGame.new(_path).load_into(state, 1000)
		and SaveGame.new(_path).save(state, 1000)
		and SaveGame.new(_path).load_into(state, 36001000)
		and state.fear == 28800.0
		and SaveGame.new(_path).load_into(state, 36001000)
		and state.fear == 28800.0
		and SaveGame.new(_path).save(state, 1000)
		and SaveGame.new(_path).load_into(state, 36002000)
		and state.fear == 28801.0
	)
	_cleanup()
	return ok


func test_corrupt_primary_recovers_last_good_backup(_tree: SceneTree) -> bool:
	var state := GameState.new()
	var save := SaveGame.new(_path)
	state.add_fear(15)
	state.buy_lamp()
	var ok := save.save(state, 1000)
	state.add_fear(100)
	ok = ok and save.save(state, 2000) and _replace_primary("{")
	ok = (
		ok
		and save.load_into(state, 3000)
		and save.recovered
		and state.fear == 5.0
		and save.load_into(state, 3000)
		and not save.recovered
		and state.fear == 5.0
	)
	_cleanup()
	return ok


func test_newer_save_remains_untouched_even_with_valid_backup(_tree: SceneTree) -> bool:
	var state := GameState.new()
	var save := SaveGame.new(_path)
	var future := JSON.stringify({"version": GameState.SAVE_VERSION + 1})
	var ok := save.save(state, 1000) and save.save(state, 2000) and _replace_primary(future)
	state.add_fear(25)
	ok = (
		ok
		and not save.load_into(state, 3000)
		and state.fear == 25.0
		and not save.save(state, 4000)
		and FileAccess.get_file_as_string(_path) == future
	)
	_cleanup()
	return ok


func _replace_primary(text: String) -> bool:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		return false
	var ok := file.store_string(text)
	file.close()
	return ok


func _cleanup() -> void:
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(_path + suffix):
			DirAccess.remove_absolute(_path + suffix)
	var settings := _path.get_basename() + ".cfg"
	if FileAccess.file_exists(settings):
		DirAccess.remove_absolute(settings)


func test_kitchen_profile_with_both_upgrades_migrates_once(_tree: SceneTree) -> bool:
	var kitchen := {
		"version": 2,
		"saved_at_ms": 1000,
		"stage": 3,
		"room": "kitchen",
		"fear": 2.125,
		"spoon": true,
		"bulb": true,
		"solved": false,
		"workshop_unlocked": false,
		"letter": false,
		"elapsed_ms": 62000,
		"echo_ms": 0,
		"cooldown_ms": 125,
	}
	var state := GameState.new()
	var save := SaveGame.new(_path)
	var baseline := JSON.stringify(kitchen)
	var ok := (
		_replace_primary(baseline)
		and save.load_into(state, 6000)
		and state.fear == 27.125
		and state.income() == 5
		and not state.buy_lamp()
		and not state.buy("spoon")
		and not state.buy("bulb")
		and _same_data(_path + ".bak", baseline)
		and save.load_into(state, 6000)
		and state.fear == 27.125
		and state.echo.is_empty()
	)
	_cleanup()
	return ok


func _same_data(path: String, expected: String) -> bool:
	return JSON.parse_string(FileAccess.get_file_as_string(path)) == JSON.parse_string(expected)
