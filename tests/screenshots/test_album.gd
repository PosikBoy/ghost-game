extends "res://tests/functional/episode_case.gd"


func test_five_recordings_and_voice(tree: SceneTree) -> bool:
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
		await _viewport.get_tree().process_frame
		await _tap("Journal")
		await _tap("Album")
		ok = await _frame("album_start_" + locale) and ok
		await _tap("AlbumCord")
		await _tap("AlbumScene")
		ok = await _frame("album_cord_" + locale) and ok
		await _tap("AlbumBack")
		await _tap("AlbumClose")
		await _tap("JournalBack")
		_finish_cases(state)
		_game.refresh()
		await _viewport.get_tree().process_frame
		await _tap("Journal")
		await _tap("Album")
		for id in ["Tea", "Slippers", "Lawyer", "Weekend"]:
			await _tap("Album" + id)
			await _tap("AlbumInspect")
			ok = await _frame("album_" + id.to_lower() + "_" + locale) and ok
			await _tap("AlbumBack")
		await _tap("AlbumPair")
		await _tap("PickLawyer")
		await _tap("PickTea")
		ok = await _frame("album_pair_" + locale) and ok
		await _tap("AlbumInstall")
		ok = await _frame("album_full_" + locale) and ok
		await _tap("AlbumMontage")
		ok = await _frame("album_voice_" + locale) and ok
		await _tap("AlbumBack")
		await _tap("AlbumClose")
		await _tap("JournalBack")
		await _tap("Reply")
		ok = await _frame("album_pipe_" + locale) and ok
		await _tap("Leave")
		if (
			not state.album.complete()
			or state.album.installed() != PackedStringArray(["lawyer", "tea"])
		):
			return false
	return ok


func _finish_cases(state: GameState) -> void:
	for i in 3:
		state.tea.reveal()
		state.tea.submit()
	state.doors.add(0, "relay")
	state.doors.add(1, "spoon")
	state.doors.submit()
	state.doors.add(0, "photo")
	state.doors.add(0, "spoon")
	state.doors.add(1, "indicator")
	state.doors.add(1, "relay")
	state.doors.submit()
	state.alarm.try_version("spoon")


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
