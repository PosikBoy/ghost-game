extends "res://tests/functional/episode_case.gd"


func test_reflection_after_free_knock_and_explicit_purchase(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _both_languages)


func _both_languages() -> bool:
	for locale in ["ru", "en"]:
		_game.state = GameState.new()
		_game.options.large = true
		_game.options.reduced = locale == "ru"
		_game.set_language(locale)
		await _viewport.get_tree().process_frame
		if not await _first_reply() or not await _inspect_and_buy() or not await _return_visit():
			printerr("Bridge ", locale, " ", _game.state.snapshot(), " ", _label("Line"))
			return false
	return true


func _first_reply() -> bool:
	var state := _game.state
	_touch(_lamp(), true)
	_game.advance(6000)
	_touch(_lamp(), false)
	await _tap("BuyLamp")
	if state.fear != 0 or state.spoon or not _button("PipeMarks").is_visible_in_tree():
		return false
	state.add_fear(120)
	if _button("Reflection").is_visible_in_tree() or state.buy("workshop"):
		return false
	state.fear = 0
	await _tap("PipeMarks")
	if not state.answering or not state.nina.draft.is_empty() or state.fear != 0:
		return false
	for id in ["Light", "Knock", "Send"]:
		await _tap(id)
	_game.advance(119000)
	await _viewport.get_tree().process_frame
	return state.solved and not state.spoon and state.fear == 119 and _fits("Reflection")


func _fits(id: String) -> bool:
	var button := _button(id)
	var rect := button.get_global_rect()
	if (
		not button.is_visible_in_tree()
		or _game.size != Vector2(_viewport.size)
		or not Rect2(Vector2.ZERO, _viewport.size).encloses(rect)
		or rect.size.x < 48
		or rect.size.y < 48
	):
		printerr(id, " bounds ", rect, " game ", _game.size)
		return false
	for other in ["Lamp", "PipeMarks", "Radiator", "Sieve", "Shift", "Flash", "Reply", "Inspect"]:
		var item := _button(other)
		if item.is_visible_in_tree() and rect.grow(8).intersects(item.get_global_rect()):
			printerr(id, " overlaps ", other, " ", rect, " ", item.get_global_rect())
			return false
	return true


func _inspect_and_buy() -> bool:
	var state := _game.state
	await _tap("Reflection")
	var gate := _button("GoUp")
	if (
		not gate.disabled
		or not _fits("GoUp")
		or not gate.text.contains("120")
		or not gate.text.contains(_game.tr("bridge.short") % 1)
	):
		return false
	_touch(gate.get_global_rect().get_center(), true)
	_game.advance(1000)
	_touch(gate.get_global_rect().get_center(), false)
	if state.workshop_unlocked or state.fear != 120 or gate.disabled:
		return false
	await _tap("Inspect")
	await _tap("Reflection")
	if state.workshop_unlocked or state.fear != 120 or not _fits("GoUp"):
		return false
	var point := gate.get_global_rect().get_center()
	_touch(point, true)
	_drag(point + Vector2.UP * 30, Vector2.UP * 30)
	_touch(point, false)
	if state.workshop_unlocked or state.fear != 120:
		return false
	await _tap("GoUp")
	if not state.workshop_unlocked or state.room != "workshop" or state.fear != 0:
		return false
	for action in ["Receiver", "Knock", "Radio", "Send"]:
		await _tap(action)
	return (
		state.radio_solved
		and _label("Line").contains("03:17")
		and not state.radio
		and state.fear == 0
	)


func _return_visit() -> bool:
	var snapshot := _game.state.snapshot()
	# The original workshop save predates the optional flour experiment.
	snapshot.erase("flour")
	var loaded := GameState.new()
	if not loaded.restore(snapshot):
		return false
	_game.state = loaded
	_game.set_language("en" if _game.options.language == "ru" else "ru")
	await _viewport.get_tree().process_frame
	if not _label("Line").contains("03:17"):
		return false
	var before := loaded.snapshot()
	for id in ["Inspect", "Reply", "Knock", "Radio", "Send"]:
		await _tap(id)
	if before != loaded.snapshot():
		return false
	for id in ["House", "KitchenDoor", "Reflection"]:
		await _tap(id)
	if _button("GoUp").text != _game.tr("bridge.visit") or not _fits("GoUp"):
		return false
	await _tap("GoUp")
	print(
		"R01 ",
		_viewport.size,
		" ",
		_game.options.language,
		" 6s lamp, 125s 119, 126s 120 → 0, return ",
		loaded.room
	)
	return loaded.room == "workshop" and loaded.fear == 0 and loaded.radio_solved


func test_only_first_contact_can_earn_or_unlock(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _two_fingers)


func _two_fingers() -> bool:
	var state := _game.state
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.add_fear(120)
	_game.refresh()
	await _viewport.get_tree().process_frame
	await _tap("Reflection")
	var gate := _button("GoUp").get_global_rect().get_center()
	var flash := _button("Flash").get_global_rect().get_center()
	_touch(flash, true)
	_touch(gate, true, false, 1)
	_touch(flash, false)
	_touch(gate, false, false, 1)
	if state.workshop_unlocked or state.fear != 121:
		printerr("Second finger unlocked the workshop")
		return false
	_touch(gate, true)
	_touch(flash, true, false, 1)
	_touch(flash, false, false, 1)
	_touch(gate, false)
	return state.room == "workshop" and state.workshop_unlocked and state.fear == 1


func test_held_reflection_blocks_second_finger_at_price_threshold(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _held_reflection)


func _held_reflection() -> bool:
	for locale in ["ru", "en"]:
		var state := GameState.new()
		state.stage = GameState.AUTOMATED
		state.solved = true
		state.add_fear(119)
		_game.state = state
		_game.set_language(locale)
		await _viewport.get_tree().process_frame
		await _tap("Reflection")
		var gate := _button("GoUp")
		if not gate.is_visible_in_tree() or not gate.disabled:
			return false
		if not await _try_second_contact(gate):
			printerr("Failed to protect the workshop purchase: ", locale, " ", state.snapshot())
			return false
		if gate.is_visible_in_tree():
			printerr("The first touch did not close the window offer")
			return false
		await _tap("Reflection")
		if not gate.is_visible_in_tree() or gate.disabled:
			return false
		await _tap("GoUp")
		if not state.workshop_unlocked or state.room != "workshop" or state.fear != 0:
			return false
	return true


func _try_second_contact(gate: Button) -> bool:
	var window := _button("Reflection") as ActionButton
	var first := window.get_global_rect().get_center()
	_touch(first, true)
	if not window.is_held():
		return false
	_game.advance(1000)
	await _viewport.get_tree().process_frame
	var state := _game.state
	if state.fear != 120 or not gate.is_visible_in_tree() or gate.disabled:
		return false
	var second := gate.get_global_rect().get_center()
	_touch(second, true, false, 1)
	_touch(second, false, false, 1)
	_touch(first, false)
	await _viewport.get_tree().process_frame
	return not state.workshop_unlocked and state.room == "kitchen" and state.fear == 120
