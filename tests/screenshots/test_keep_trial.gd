extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/keep_trial.gd")


func test_same_journal_except_first_address_line(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _compare, true)


func _compare() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	for language in ["ru", "en"]:
		for room in ["kitchen", "workshop"]:
			if not await _address(language, room):
				printerr("R57 failed at ", _viewport.size, " ", room, " ", language)
				return false
	return true


func _address(language: String, room: String) -> bool:
	var original: Image
	var saved: Dictionary
	var first_line: Rect2i
	var suffix := room + "_" + language
	for variant_b in [false, true]:
		if not await _open_journal(variant_b, language, room):
			return false
		var button := _button("TeaReplay")
		var area := Rect2i(button.get_global_rect())
		area.size.y = floori(area.size.y / 2.0)
		var frame := _viewport.get_texture().get_image()
		if variant_b:
			if (
				saved != _game.state.snapshot()
				or first_line != area
				or Snapshot.matches(original, frame)
			):
				return false
			frame.blit_rect(original, area, area.position)
			if not Snapshot.matches(original, frame):
				printerr("R57 changed pixels outside the first line")
				return false
			if not await Snapshot.check(_viewport, "r57_saved_" + suffix, true):
				return false
		else:
			original = frame
			first_line = area
			saved = _game.state.snapshot()
			await _tap("JournalBack")
	return await _other_address(room, language, saved)


func _open_journal(variant_b: bool, language: String, room: String) -> bool:
	Trial.start(_game, variant_b, language, room)
	await _settle()
	if _game._journal.visible or _label("Line") != tr("tea.meeting." + room):
		return false
	await _tap("Journal")
	await _settle()
	var place := "tea.saved." if variant_b else "tea.place."
	return _fits() and _button("TeaReplay").text == tr(place + room) + "\n" + tr("tea.replay")


func _other_address(room: String, language: String, saved: Dictionary) -> bool:
	await _tap("TeaReplay")
	await _settle()
	if not _fits():
		return false
	var other := "workshop" if room == "kitchen" else "kitchen"
	if other == "workshop":
		await _replay_tap("TeaRelay")
	else:
		await _replay_tap("TeaPhoto")
		await _replay_tap("TeaSpoon")
	await _replay_tap("TeaSend")
	await _settle()
	var feedback := _game._journal.find_child("TeaFeedback", true, false) as Label
	if (
		not _fits()
		or not feedback.is_visible_in_tree()
		or feedback.text != tr("tea.meeting." + other)
	):
		return false
	if not await Snapshot.check(_viewport, "r57_reply_" + other + "_" + language, true):
		return false
	await _replay_tap("TeaClose")
	await _settle()
	var ok := _button("TeaReplay").text.begins_with(tr("tea.saved." + room))
	await _tap("JournalBack")
	return ok and _game.state.snapshot() == saved and _game._night._trace.visible


func _replay_tap(id: String) -> void:
	var target := _game._journal.find_child(id, true, false) as Button
	var point := target.get_global_rect().get_center()
	_touch(point, true)
	_touch(point, false)
	await _game.get_tree().process_frame


func _settle() -> void:
	for i in 3:
		await _game.get_tree().process_frame
	await RenderingServer.frame_post_draw


func _fits() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	if _game.size != bounds.size or not _game.options.large or not _game.options.reduced:
		return false
	for button: Button in _game._journal.find_children("*", "Button", true, false):
		if not button.is_visible_in_tree():
			continue
		var rect := button.get_global_rect()
		if not bounds.encloses(rect) or rect.size.x < 48 or rect.size.y < 48:
			printerr("Inaccessible target ", button.name, " ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr("Insufficient gap around ", button.name, " ", rect, " ", other)
				return false
		areas.append(rect)
	return true
