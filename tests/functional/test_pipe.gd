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
	await _tap("PipeMarks")
	if (
		not state.nina.draft.is_empty()
		or state.fear != 0
		or not _button("Send").is_visible_in_tree()
	):
		return false
	var point := _lamp()
	_touch(point, true)
	_game.advance(3000)
	_touch(point, false)
	if state.nina.draft != PackedStringArray(["light"]) or state.fear != 9:
		return false
	await _tap("Leave")
	for row in [34.5, 54.5]:
		var mark := _game.kitchen.global_position + _game.kitchen.mark_center(row)
		_touch(mark, true)
		_touch(mark, false)
		await _game.get_tree().process_frame
		if not _button("Send").is_visible_in_tree() or state.nina.draft.size() != 1:
			return false
		if row == 34.5:
			await _tap("Leave")
	await _language("English")
	var pipe := _game.kitchen.global_position + _game.kitchen.radiator_center()
	_touch(pipe, true)
	_touch(pipe, false)
	await _tap("Send")
	return state.solved and state.fear == 9 and state.spoon and state.nina.draft.is_empty()
