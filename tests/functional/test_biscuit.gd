extends "res://tests/functional/episode_case.gd"


func test_double_tap_take_and_move_biscuit(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _take_and_move)


func _prepare(locale: String) -> void:
	_game.state.stage = GameState.AUTOMATED
	_game.state.solved = true
	_game.state.workshop_unlocked = true
	_game.options.flour = true
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language(locale)
	await _viewport.get_tree().process_frame


func _take_and_move() -> bool:
	await _prepare("ru")
	await _tap("Sieve")
	await _tap("FlourBowl")
	var state := _game.state
	_game.advance(2000)
	state.fear = 0
	_game.refresh()
	if _button("LeaveBiscuit").is_visible_in_tree() or state.flour.prints != 2:
		return false
	_game.advance(1000)
	state.fear = 0
	_game.refresh()
	await _viewport.get_tree().process_frame
	if not _reachable("LeaveBiscuit"):
		return false
	var point := _button("LeaveBiscuit").get_global_rect().get_center()
	await _tap("LeaveBiscuit")
	_touch(point, true)
	_touch(point, false)
	await _viewport.get_tree().process_frame
	if not _waiting("bowl") or state.fear != 0:
		return false
	return await _visit_workshop()


func _visit_workshop() -> bool:
	var state := _game.state
	await _language("English")
	await _tap("House")
	if _button("TakeBiscuit").is_visible_in_tree():
		return false
	await _tap("WorkshopDoor")
	if state.room != "workshop" or state.flour.biscuit != "waiting":
		return false
	await _tap("House")
	await _tap("KitchenDoor")
	if not _waiting("bowl"):
		return false
	await _tap("TakeBiscuit")
	if not _completed("bowl", "") or not _reachable("Sieve"):
		return false
	await _tap("Sieve")
	await _tap("FlourWall")
	return state.flour.place == "wall" and state.flour.prints == 0 and state.fear == 0


func _reachable(id: String) -> bool:
	var button := _button(id)
	var rect := button.get_global_rect()
	return (
		button.is_visible_in_tree()
		and not button.disabled
		and rect.size.x >= 48
		and rect.size.y >= 48
		and Rect2(Vector2.ZERO, Vector2(_viewport.size)).encloses(rect)
	)


func _completed(place: String, status: String) -> bool:
	var trail := _game.state.flour
	return trail.place == place and trail.prints == 3 and trail.biscuit == status


func _waiting(place: String) -> bool:
	return _completed(place, "waiting") and _reachable("TakeBiscuit") and not _reachable("Sieve")


func test_biscuit_immediate_restart_and_cancellation(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _without_letter)


func test_biscuit_and_letter_both_orders(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _with_letter)


func _without_letter() -> bool:
	return await _profiles(false)


func _with_letter() -> bool:
	return await _profiles(true)


func _profiles(with_letter: bool) -> bool:
	_game.free()
	for place in ["bowl", "wall"]:
		var path := "user://biscuit_%s_%s" % [OS.get_process_id(), Time.get_ticks_usec()]
		var ok := await _restart(path, place, with_letter)
		_game.free()
		for ext in [".json", ".json.bak", ".cfg"]:
			if FileAccess.file_exists(path + ext):
				DirAccess.remove_absolute(path + ext)
		if not ok:
			printerr("Biscuit restart failed for ", place, ", letter=", with_letter)
			return false
	return true


func _load_profile(path: String, now: int) -> void:
	_game = MAIN.instantiate() as Main
	_game.profile = path
	_game.time_source = func() -> int: return now
	_viewport.add_child(_game)
	_game.set_process(false)
	await _viewport.get_tree().process_frame


func _restart(path: String, place: String, with_letter: bool) -> bool:
	var now := 10000
	await _load_profile(path, now)
	var russian := place == "bowl" if with_letter else place == "wall"
	await _prepare("ru" if russian else "en")
	if with_letter:
		_game.state.assign_echo("kitchen")
		_game.advance(_game.state.balance.letter_delay_ms - 4000)
	await _tap("Sieve")
	await _tap("FlourBowl" if place == "bowl" else "FlourWall")
	_game.advance(3000)
	await _viewport.get_tree().process_frame
	await _tap("LeaveBiscuit")
	if not _waiting(place) or _game.state.letter:
		return false
	if with_letter:
		now += 1000
	else:
		await _tap("TakeBiscuit")
		_game.free()
		await _load_profile(path, now)
		if not _completed(place, "") or not _reachable("LeaveBiscuit"):
			return false
		await _tap("LeaveBiscuit")
	var earned := _game.state.fear
	_game.free()
	await _load_profile(path, now)
	if not _answered(place) or _game.state.letter != with_letter or _game.state.letter_read:
		return false
	_game.free()
	await _load_profile(path, now)
	if not _answered(place) or _game.state.fear != earned + (1.5 if with_letter else 0.0):
		return false
	return await _inspect(place, with_letter)


func _answered(place: String) -> bool:
	var panel := _button("FlourAgain").get_parent()
	var message := panel.find_children("*", "Label", false, false).front() as Label
	var expected := tr("flour.crumbs" if place == "bowl" else "flour.hand")
	return (
		_completed(place, "answered")
		and _reachable("FlourAgain")
		and not _reachable("Sieve")
		and message.is_visible_in_tree()
		and message.text == expected
	)


func _inspect(place: String, with_letter: bool) -> bool:
	if with_letter and place == "bowl":
		if not await _read_letter() or not _answered(place):
			return false
	await _tap("FlourAgain")
	var trail := _game.state.flour
	if trail.place != "" or trail.prints != 0 or trail.biscuit != "" or not _reachable("Sieve"):
		return false
	if with_letter and place == "wall":
		if _game.state.letter_read or not await _read_letter():
			return false
	await _tap("Sieve")
	await _tap("FlourWall" if place == "bowl" else "FlourBowl")
	return trail.place == ("wall" if place == "bowl" else "bowl") and trail.prints == 0


func _read_letter() -> bool:
	await _tap("Journal")
	var opened := _game.state.letter_read and _label("LetterBody") == tr("game.letter_line")
	await _tap("JournalBack")
	return opened and _game.state.echo == "kitchen"


func test_temporary_session_can_move_flour_without_promising_a_reply(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _without_saving)


func _without_saving() -> bool:
	await _prepare("ru")
	_game.session.status = Profile.Status.TEMPORARY
	await _tap("Sieve")
	await _tap("FlourWall")
	_game.advance(3000)
	await _viewport.get_tree().process_frame
	if _button("LeaveBiscuit").is_visible_in_tree() or not _reachable("Sieve"):
		return false
	await _tap("Sieve")
	await _tap("FlourBowl")
	_game.session.status = Profile.Status.UNSAVED
	_game.advance(3000)
	if _button("LeaveBiscuit").is_visible_in_tree() or not _completed("bowl", ""):
		return false
	_game.session.status = Profile.Status.READY
	_game.refresh()
	await _viewport.get_tree().process_frame
	return _reachable("LeaveBiscuit")
