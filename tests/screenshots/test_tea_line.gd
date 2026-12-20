extends "res://tests/functional/episode_case.gd"


func test_tea_choices_and_meetings(tree: SceneTree) -> bool:
	var muted := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var result := await _at_all_sizes(tree, _frames, true)
	AudioServer.set_bus_mute(0, muted)
	return result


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
		_game.enter("workshop")
		await _viewport.get_tree().process_frame
		await _viewport.get_tree().process_frame
		await _tap("Tea")
		ok = await _first_call(locale) and ok
		await _tap("TeaSend")
		await _tap("TeaRelay")
		await _tap("TeaMic")
		state.fear = 360
		_game.refresh()
		ok = await _frame("tea_cat_" + locale, true) and ok
		await _tap("TeaReveal")
		await _tap("TeaSend")
		for room: String in ["kitchen", "workshop"]:
			var invite := state.snapshot()
			if room == "workshop":
				await _tap("TeaRelay")
			else:
				await _tap("TeaPhoto")
				await _tap("TeaSpoon")
			ok = await _frame("tea_invite_" + room + "_" + locale, true) and ok
			await _tap("TeaSend")
			await _viewport.get_tree().process_frame
			if state.tea.stage != TeaRoute.Stage.VISIT or not _line_fits():
				return false
			await _tap("TeaVisit")
			if state.tea.destination != room or state.room != room:
				return false
			ok = await _frame("tea_meet_" + room + "_" + locale) and ok
			await _tap("Journal")
			ok = await _frame("tea_address_" + room + "_" + locale) and ok
			await _tap("JournalBack")
			if room == "kitchen":
				if not state.restore(invite):
					return false
				_game.refresh()
				await _viewport.get_tree().process_frame
				await _tap("Tea")
	return ok


func _first_call(locale: String) -> bool:
	var route := _game.state.tea
	var passed := await _frame("tea_call_" + locale, true)
	await _tap("TeaSpoon")
	if route.rejected != "spoon" or not route.draft.is_empty() or not _button("TeaSend").disabled:
		return false
	passed = await _frame("tea_error_" + locale, true) and passed
	var error := _label("TeaFeedback")
	await _tap("TeaPhoto")
	if (
		not route.rejected.is_empty()
		or route.draft != PackedStringArray(["photo"])
		or route.signal_id() != "radio"
		or not _button("TeaSend").disabled
		or _label("TeaFeedback") == error
	):
		return false
	passed = await _frame("tea_next_" + locale, true) and passed
	await _tap("TeaSpoon")
	if (
		route.draft != PackedStringArray(["photo", "spoon"])
		or not route.can_submit()
		or _button("TeaSend").disabled
		or _game.state.fear != 0
	):
		return false
	return await _frame("tea_send_" + locale, true) and passed


func _frame(label: String, on_line := false) -> bool:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame
	if _game.size != Vector2(_viewport.size):
		printerr("Overflow ", label, " ", _game.size)
		return false
	if on_line and not _line_fits():
		printerr("Incorrect tea layout in ", label, " at ", _viewport.size)
		return false
	return await Snapshot.check(_viewport, label, true)


func _line_fits() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	for id in ["TeaPrompt", "TeaFeedback", "TeaSignal"]:
		var label := _game.find_child(id, true, false) as Label
		if (
			not label.is_visible_in_tree()
			or label.text.strip_edges().is_empty()
			or not bounds.encloses(label.get_global_rect())
			or label.get_visible_line_count() < label.get_line_count()
		):
			printerr(id, " hidden or clipped: ", label.text, " ", label.get_global_rect())
			return false
	var ids := ["Settings", "Journal", "TeaClose"]
	if _game.state.tea.stage == TeaRoute.Stage.VISIT:
		ids.append("TeaVisit")
	else:
		ids.append_array(["TeaUndo", "TeaClear", "TeaReveal", "TeaSend"])
		for item: String in TeaRoute.ITEMS[_game.state.tea.stage]:
			ids.append("Tea" + item.capitalize())
	var areas: Array[Rect2] = []
	for id in ids:
		var button := _button(id)
		var rect := button.get_global_rect()
		if (
			not button.is_visible_in_tree()
			or not bounds.encloses(rect)
			or rect.size.x < 48
			or rect.size.y < 48
		):
			printerr(id, " unavailable or too small: ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr(id, " too close: ", rect, " / ", other)
				return false
		areas.append(rect)
	return true
