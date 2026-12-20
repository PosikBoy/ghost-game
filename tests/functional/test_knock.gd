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
	await _tap("Knock")
	await _tap("Slot1")
	await _tap("Light")
	if (
		not _label("Line").to_lower().contains("свет")
		or _game.state.fear != 0
		or not _button("Slot1").text.contains("Свет")
		or not _button("Send").disabled
	):
		return false
	await _tap("Send")
	await _language("English")
	if (
		_game.state.nina.draft != PackedStringArray(["light"])
		or not _button("Slot1").text.contains("Light")
		or not _label("Line").to_lower().contains("light")
	):
		printerr("Incorrect translated request: ", _label("Line"), " / ", _button("Slot1").text)
		return false
	var english_draft := _button("Slot1").text
	await _tap("Leave")
	if not _button("Reply").is_visible_in_tree() or _game.state.solved:
		return false
	await _tap("Reply")
	_game.advance(2000)
	if _button("Slot1").text != english_draft or _game.state.fear != 2:
		printerr("Expected restored draft and passive income")
		return false
	return await _replace_second_and_send()


func _replace_second_and_send() -> bool:
	await _tap("Light")
	await _tap("Slot2")
	if _game.state.nina.editing != 1 or not _button("Send").disabled:
		return false
	await _tap("Knock")
	if not _pair(_game.state.nina, "light", "knock"):
		return false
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
		or _label("Line") != tr("knock.reverse")
		or _button("Reveal").is_visible_in_tree()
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
		or _label("Line") != tr("knock.double")
		or _button("Reveal").is_visible_in_tree()
		or not _button("Light").text.begins_with("→")
		or _game.state.solved
	):
		printerr("Expected a second reaction and a hint to start with light")
		return false
	await _tap("Help")
	if (
		not _button("Reveal").is_visible_in_tree()
		or not nina.draft.is_empty()
		or not _button("Send").disabled
		or _game.state.fear != 0
	):
		return false
	await _tap("Reveal")
	if not _pair(nina, "light", "knock") or _game.state.solved:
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


func test_edit_and_resend_in_both_rooms(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _both_rooms)


func _both_rooms() -> bool:
	_game.options.large = true
	_game.options.reduced = true
	for room in ["kitchen", "workshop"]:
		for language in ["Russian", "English"]:
			var state := GameState.new()
			state.stage = GameState.AUTOMATED
			state.solved = room == "workshop"
			state.workshop_unlocked = state.solved
			_game.state = state
			_game.enter(room)
			await _language(language)
			await _tap("Reply")
			if (
				state.room != room
				or _game.options.language != ("ru" if language == "Russian" else "en")
			):
				return false
			var rules := state.semyon if state.room == "workshop" else state.nina
			var first := "knock" if room == "workshop" else "light"
			var second := "radio" if room == "workshop" else "knock"
			if not await _edit_pair(rules, first, second):
				printerr("Pair editing failed: ", room, " ", language, " ", rules.draft)
				return false
			if not await _send_and_replay(rules, first, second):
				printerr("Pair replay failed: ", room, " ", language, " ", rules.draft)
				return false
	return true


func _edit_pair(rules: KnockRules, first: String, second: String) -> bool:
	if not _targets_fit() or _button("Reveal").is_visible_in_tree():
		return false
	await _tap(second.capitalize())
	if not _button("Send").disabled or rules.draft != PackedStringArray([second]):
		return false
	var key := _button(first.capitalize()).get_global_rect()
	await _tap(first.capitalize())
	if not _pair(rules, second, first) or key.intersects(_button("Send").get_global_rect()):
		printerr("Second key must not hand its tap to Send")
		return false
	return await _replace_both(rules, first, second)


func _replace_both(rules: KnockRules, first: String, second: String) -> bool:
	await _tap("Slot1")
	await _tap("Send")
	if rules.editing != 0 or not _button("Send").disabled or rules.mistakes != 0:
		return false
	await _tap("Slot1")
	if not _pair(rules, second, first):
		return false
	await _tap("Slot1")
	await _tap("WorkshopPipe" if first == "knock" else "Lamp")
	if not _pair(rules, first, first):
		return false
	await _tap("Slot2")
	await _tap(second.capitalize())
	return _pair(rules, first, second) and _targets_fit() and _game.state.fear == 0


func _pair(rules: KnockRules, first: String, second: String) -> bool:
	return (
		rules.editing == -1
		and rules.draft == PackedStringArray([first, second])
		and _button("Slot1").text.contains(tr("knock." + first))
		and _button("Slot2").text.contains(tr("knock." + second))
		and _button("Send").is_visible_in_tree()
		and not _button("Send").disabled
	)


func _send_and_replay(rules: KnockRules, first: String, second: String) -> bool:
	await _tap("Leave")
	await _language("English" if TranslationServer.get_locale() == "ru" else "Russian")
	await _tap("Reply")
	if not _pair(rules, first, second):
		return false
	await _tap("Send")
	var state := _game.state
	var solved := state.radio_solved if state.room == "workshop" else state.solved
	if not solved or state.fear != 0 or state.answering or not rules.draft.is_empty():
		return false
	var before := state.snapshot()
	await _tap("Reply")
	var instruction := _label("Hint")
	await _tap("Help")
	if (
		not _button("Reveal").is_visible_in_tree()
		or _label("Hint") == instruction
		or not rules.draft.is_empty()
		or not _targets_fit()
	):
		return false
	await _tap("Reveal")
	if not _pair(rules, first, second):
		return false
	await _tap("Send")
	return state.snapshot() == before and _button("Inspect").is_visible_in_tree()


func _targets_fit() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	for button: Button in _game.game.find_children("*", "Button", true, false):
		if not button.is_visible_in_tree():
			continue
		var rect := button.get_global_rect()
		if not bounds.encloses(rect) or rect.size.x < 48 or rect.size.y < 48:
			printerr("Invalid reply target ", button.name, " ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr("Reply targets too close ", button.name, " ", rect, " ", other)
				return false
		areas.append(rect)
	return _game.size == bounds.size


func test_switching_slots_cancels_the_held_sign(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _switch_while_held)


func _switch_while_held() -> bool:
	await _start_reply()
	await _tap("Light")
	var rules := _game.state.nina
	var key := _button("Knock").get_global_rect().get_center()
	var first := _button("Slot1").get_global_rect().get_center()
	_touch(key, true)
	_touch(first, true, false, 1)
	_touch(first, false, false, 1)
	_touch(key, false)
	await _game.get_tree().process_frame
	if rules.draft != PackedStringArray(["light"]) or rules.editing != 0:
		return false
	await _tap("Slot1")
	await _tap("Knock")
	await _tap("Slot1")
	var second := _button("Slot2").get_global_rect().get_center()
	_touch(key, true)
	_touch(second, true, false, 1)
	_touch(second, false, false, 1)
	_touch(key, false)
	return rules.editing == 1 and rules.draft == PackedStringArray(["light", "knock"])


func test_leave_blocks_second_finger_send(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _leave_first.bind("Send"))


func test_leave_blocks_second_finger_reveal(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _leave_first.bind("Reveal"))


func _leave_first(action: String) -> bool:
	_game.options.large = true
	_game.options.reduced = true
	for room in ["kitchen", "workshop"]:
		for locale in ["ru", "en"]:
			var state := GameState.new()
			state.stage = GameState.AUTOMATED
			state.solved = room == "workshop"
			state.workshop_unlocked = state.solved
			_game.state = state
			_game.enter(room)
			_game.set_language(locale)
			await _viewport.get_tree().process_frame
			await _tap("Reply")
			if not await _leave_and_retry(action):
				printerr("Leave + ", action, " ", room, " ", locale, " ", state.snapshot())
				return false
	return true


func _leave_and_retry(action: String) -> bool:
	var state := _game.state
	var upstairs := state.room == "workshop"
	var rules := state.semyon if upstairs else state.nina
	var first := "knock" if upstairs else "light"
	var second := "radio" if upstairs else "knock"
	if action == "Send":
		await _tap(first.capitalize())
		await _tap(second.capitalize())
		if not _pair(rules, first, second):
			return false
	else:
		await _tap(second.capitalize())
		await _tap("Help")
		if rules.draft != PackedStringArray([second]) or not _button("Send").disabled:
			return false
	var expected := state.snapshot()
	expected["answering"] = false
	if (
		not await _hold_and_tap("Leave", action)
		or state.snapshot() != expected
		or not _button("Reply").is_visible_in_tree()
	):
		return false
	await _tap("Reply")
	if action == "Reveal":
		await _tap("Help")
	if not await _hold_and_tap(action, "Leave"):
		return false
	var solved := state.radio_solved if upstairs else state.solved
	if action == "Send":
		return solved and not state.answering and rules.draft.is_empty()
	var revealed := not solved and _pair(rules, first, second)
	await _tap("Leave")
	return revealed


func _hold_and_tap(first: String, second: String) -> bool:
	var held := _button(first)
	var other := _button(second)
	for button in [held, other]:
		if not button.is_visible_in_tree() or button.disabled:
			return false
	var before := _game.state.snapshot()
	var start := held.get_global_rect().get_center()
	var point := other.get_global_rect().get_center()
	_touch(start, true)
	_touch(point, true, false, 1)
	_touch(point, false, false, 1)
	if _game.state.snapshot() != before or not held.is_visible_in_tree():
		printerr(first, " interrupted by ", second)
		return false
	_touch(start, false)
	await _viewport.get_tree().process_frame
	return true
