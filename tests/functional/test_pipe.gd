extends "res://tests/functional/episode_case.gd"


func test_marks_open_empty_draft_then_objects_answer(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _marks)


func _marks() -> bool:
	var state := _game.state
	state.stage = 3
	state.add_fear(36)
	_game.refresh()
	await _game.get_tree().process_frame
	await _tap("QuickSpoon")
	_game.advance(2600)
	await _tap("PipeMarks")
	if (
		not state.nina.draft.is_empty()
		or state.fear != 7.8
		or not _button("Send").is_visible_in_tree()
	):
		return false
	var point := _lamp()
	_touch(point, true)
	_game.advance(3000)
	_touch(point, false)
	if state.nina.draft != PackedStringArray(["light"]) or state.fear != 16.8:
		return false
	await _tap("Leave")
	var bounds := _game.kitchen.mark_bounds()
	for fraction in [0.25, 0.75]:
		var mark := bounds.position + bounds.size * Vector2(0.5, fraction)
		var point_on_screen := _game.kitchen.global_position + mark
		_touch(point_on_screen, true)
		_touch(point_on_screen, false)
		await _game.get_tree().process_frame
		if not _button("Send").is_visible_in_tree() or state.nina.draft.size() != 1:
			return false
		if fraction == 0.25:
			await _tap("Leave")
	await _language("English")
	var pipe := _game.kitchen.global_position + _game.kitchen.radiator_center()
	_touch(pipe, true)
	_touch(pipe, false)
	await _tap("Send")
	return state.solved and state.fear == 16.8 and state.spoon and state.nina.draft.is_empty()


func test_pipe_invites_without_sign_or_manual_income(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _trace_first)


func test_reply_before_spoon_and_replay_through_trace(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _reply_first)


func _automate() -> void:
	_game.options.large = true
	await _language("Russian")
	var lamp := _lamp()
	_touch(lamp, true)
	_game.advance(6000)
	_touch(lamp, false)
	await _tap("BuyLamp")


func _trace_first() -> bool:
	await _automate()
	_game.advance(36000)
	await _tap("QuickSpoon")
	var trace := _button("PipeMarks")
	if trace == null or trace.is_visible_in_tree() or not _game.state.spoon:
		return false
	_game.advance(2599)
	if trace.is_visible_in_tree():
		return false
	_game.advance(1)
	if not _trace_fits():
		return false
	var point := trace.get_global_rect().get_center()
	_touch(point, true)
	_drag(point + Vector2.UP * 25, Vector2.UP * 25)
	_touch(point, false)
	if not _button("Reply").is_visible_in_tree():
		return false
	await _tap("PipeMarks")
	var rules := _game.state.nina
	if (
		not _button("Light").is_visible_in_tree()
		or not rules.draft.is_empty()
		or _label("Hint").count("—") != 2
		or not _label("Line").contains("без слуха")
		or _game.state.fear != 7.8
	):
		return false
	return await _correct_and_send()


func _correct_and_send() -> bool:
	var rules := _game.state.nina
	await _language("English")
	if not _label("Line").contains("musical") or not _label("Line").contains("light"):
		return false
	_game.advance(3000)
	if not rules.draft.is_empty():
		return false
	var radiator := _game.kitchen.global_position + _game.kitchen.radiator_center()
	_touch(radiator, true)
	_game.advance(2000)
	_touch(radiator, false)
	if rules.draft != PackedStringArray(["knock"]) or _game.state.fear != 22.8:
		return false
	await _tap("Light")
	await _tap("Send")
	if rules.mistakes != 1 or _game.state.solved or _label("Line") != tr("knock.reverse"):
		return false
	var lamp := _lamp()
	_touch(lamp, true)
	_game.advance(1000)
	_touch(lamp, false)
	await _tap("Leave")
	await _tap("PipeMarks")
	await _language("Russian")
	if rules.draft != PackedStringArray(["light"]) or not _label("Hint").contains("Свет"):
		return false
	await _tap("Knock")
	await _tap("Send")
	return (
		_game.state.solved and _game.state.fear == 25.8 and _button("Inspect").is_visible_in_tree()
	)


func _trace_fits() -> bool:
	var trace := _button("PipeMarks")
	if trace == null:
		return false
	var rect := trace.get_global_rect()
	return (
		trace.is_visible_in_tree()
		and rect.size.x >= 48
		and rect.size.y >= 48
		and _game.kitchen.get_global_rect().encloses(rect)
		and trace.get_rect().encloses(_game.kitchen.mark_bounds())
		and not rect.grow(8).intersects(_button("Lamp").get_global_rect())
		and not rect.grow(8).intersects(_button("Radiator").get_global_rect())
	)


func _reply_first() -> bool:
	_game.options.reduced = true
	await _automate()
	await _tap("Reply")
	var state := _game.state
	if state.fear != 0 or not state.nina.draft.is_empty() or _label("Hint").count("—") != 2:
		return false
	await _tap("Light")
	await _tap("Knock")
	await _tap("Send")
	if not state.solved or state.fear != 0:
		return false
	var clue := _label("Line")
	_game.advance(36000)
	await _tap("QuickSpoon")
	if not state.spoon or not _trace_fits():
		return false
	await _tap("PipeMarks")
	await _tap("Light")
	await _tap("PipeMarks")
	if state.nina.draft != PackedStringArray(["light", "knock"]):
		return false
	await _tap("Send")
	if not state.solved or state.income() != 3 or state.fear != 0 or _label("Line") != clue:
		return false
	state.assign_echo("kitchen")
	await _tap("Shift")
	var rate := _game.find_child("Passive", true, false) as Label
	var hidden := rate.get_global_rect().intersects(_button("PipeMarks").get_global_rect())
	await _tap("PipeMarks")
	return not hidden and _button("Send").is_visible_in_tree() and state.nina.draft.is_empty()
