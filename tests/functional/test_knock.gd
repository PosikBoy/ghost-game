extends "res://tests/functional/episode_case.gd"


func test_draft_across_language_and_exit(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _draft_and_replay)


func test_two_errors_then_hint_with_empty_wallet(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _mistakes_and_hint)


func _start_reply() -> void:
	await _language("Russian")
	_game.state.add_fear(12)
	_game.state.buy_lamp()
	_game.refresh()
	await _game.get_tree().process_frame
	await _tap("Reply")


func _draft_and_replay() -> bool:
	await _start_reply()
	await _tap("Light")
	if not _label("Line").to_lower().contains("свет") or _game.state.fear != 0:
		return false
	var russian_draft := _label("Hint")
	await _language("English")
	if (
		_game.state.nina.draft != PackedStringArray(["light"])
		or _label("Hint") == russian_draft
		or not _label("Line").to_lower().contains("light")
	):
		printerr("Incorrect translated request: ", _label("Line"), " / ", _label("Hint"))
		return false
	var english_draft := _label("Hint")
	await _tap("Leave")
	if not _button("Reply").is_visible_in_tree() or _game.state.solved:
		return false
	await _tap("Reply")
	_game.advance(2000)
	if _label("Hint") != english_draft or _game.state.fear != 2:
		printerr("Expected restored draft and passive income")
		return false
	await _tap("Light")
	await _tap("Undo")
	if _game.state.nina.draft != PackedStringArray(["light"]):
		return false
	await _tap("Knock")
	await _tap("Send")
	return await _replay()


func _replay() -> bool:
	if not _game.state.solved or not _button("Inspect").is_visible_in_tree():
		return false
	var clue := _label("Line")
	_game.options.large = true
	await _tap("Inspect")
	await _language("Russian")
	if _game.size != Vector2(_viewport.size) or not _label("Line").contains("Семён"):
		printerr("Inspection in Russian: ", _game.size, _label("Line"))
		return false
	await _language("English")
	if _game.size != Vector2(_viewport.size) or not _label("Line").contains("Semyon"):
		return false
	await _tap("Inspect")
	await _tap("Reply")
	await _tap("Light")
	await _tap("Knock")
	await _tap("Send")
	return (
		_game.state.solved
		and _game.state.fear == 2
		and _game.state.income() == 1
		and _label("Line") == clue
		and _button("Inspect").is_visible_in_tree()
	)


func _mistakes_and_hint() -> bool:
	await _start_reply()
	var nina := _game.state.nina
	await _tap("Knock")
	await _tap("Light")
	await _tap("Send")
	if (
		nina.mistakes != 1
		or not nina.draft.is_empty()
		or nina.feedback.is_empty()
		or _button("Light").text.begins_with("→")
		or _game.state.solved
	):
		printerr("First wrong answer should clear the pair and show Nina's reaction")
		return false
	var first_reaction := _label("Line")
	await _tap("Light")
	await _tap("Light")
	await _tap("Send")
	if (
		nina.mistakes != 2
		or not nina.draft.is_empty()
		or first_reaction == _label("Line")
		or not _button("Light").text.begins_with("→")
		or _game.state.solved
	):
		printerr("Expected a second reaction and a hint to start with light")
		return false
	await _tap("Reveal")
	if nina.draft != PackedStringArray(["light", "knock"]) or _game.state.solved:
		return false
	await _tap("Send")
	return _game.state.solved and _game.state.fear == 0 and _button("Inspect").is_visible_in_tree()


func test_two_radiator_taps_pay_twice_without_sticking(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _double_tap)


func _double_tap() -> bool:
	await _start_reply()
	await _tap("Leave")
	var point := _game.kitchen.global_position + _game.kitchen.radiator_center()
	for i in 2:
		_touch(point, true)
		_touch(point, false)
		_game.advance(100)
	_game.advance(2000)
	return _game.state.fear == 4.2
