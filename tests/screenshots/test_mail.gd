extends "res://tests/functional/episode_case.gd"


func test_letters_and_return(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _frames)


func _frames() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	var state := _game.state
	state.stage = 3
	state.solved = true
	state.spoon = true
	state.workshop_unlocked = true
	state.assign_echo("kitchen")
	_game.enter("workshop")
	_game.advance(899000)
	_game.answer(true)
	await _game.get_tree().process_frame
	await _tap("Knock")
	_game.advance(1000)
	var ok := await _pair("delivery")
	await _tap("Journal")
	ok = await _pair("nina_note") and ok
	await _tap("JournalBack")
	await _tap("Radio")
	await _tap("Send")
	state.add_fear(160)
	state.buy("radio")
	state.assign_echo("workshop")
	state.letter_read = false
	state.fear = 0
	_game.enter("kitchen")
	_game.time_source = func() -> int: return 100000
	_game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_game.time_source = func() -> int: return 36100000
	_game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	ok = await _pair("both") and ok
	_game.advance(850)
	ok = await _pair("homecoming") and ok
	await _tap("Journal")
	ok = await _pair("logbook") and ok
	await _tap("SemyonLetter")
	ok = await _pair("semyon_note") and ok
	await _tap("JournalBack")
	_game.advance(7000)
	await _tap("Flash")
	await _tap("House")
	return await _pair("end_demo") and ok


func _pair(prefix: String) -> bool:
	var passed := true
	for locale in ["ru", "en"]:
		_game.set_language(locale)
		for _frame in 3:
			await _game.get_tree().process_frame
		if _game.size != Vector2(_viewport.size):
			printerr("Overflow: ", prefix, locale, _game.size, _viewport.size)
			passed = false
		passed = await Snapshot.check(_viewport, prefix + "_" + locale, true) and passed
	return passed
