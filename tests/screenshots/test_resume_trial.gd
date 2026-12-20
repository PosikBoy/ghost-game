extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/resume_trial.gd")


func test_resume_trial(tree: SceneTree) -> bool:
	for language: String in ["ru", "en"]:
		if not await _at_all_sizes(tree, _compare.bind(language), true):
			printerr("R33 failed in ", language)
			return false
	return true


func _compare(language: String) -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if not await _resume(false, language):
		return false
	var control := _viewport.get_texture().get_image()
	var slots := _slot_details()
	var hint := _game.hint.get_global_rect()
	var progress := _game.state.snapshot()
	if not await _resume(true, language):
		return false
	if (
		slots != _slot_details()
		or hint != _game.hint.get_global_rect()
		or progress != _game.state.snapshot()
	):
		printerr("R33 changed the slots, hint bounds or game state")
		return false
	var variant := _viewport.get_texture().get_image()
	if Snapshot.matches(control, variant):
		printerr("R33 hint did not change on screen")
		return false
	# Compare the two renders exactly, excluding only the text being tested.
	var area := Rect2i(hint)
	variant.blit_rect(control, area, area.position)
	if not Snapshot.matches(control, variant):
		printerr("R33 changed pixels outside Hint at ", _viewport.size)
		return false
	return await _send(language) and await _kitchen(language)


func _resume(variant_b: bool, language: String) -> bool:
	Trial.start(_game, variant_b, language)
	await _settle()
	if (
		not _button("JournalBack").is_visible_in_tree()
		or _label("LetterBody") != _game.tr("game.letter_line")
	):
		printerr("R33 expected Nina's open letter")
		return false
	await _tap("JournalBack")
	await _settle()
	var state := _game.state
	var hint := _counter(language) if variant_b else _game.tr("knock.edit")
	if state.room != "workshop" or state.radio_solved or not _mail_and_income():
		return false
	if not _one_knock(state.semyon, hint) or not _targets_fit(true):
		return false
	return await _frame(("r33_b_" if variant_b else "r33_a_") + language)


func _mail_and_income() -> bool:
	var state := _game.state
	return (
		state.letter
		and state.letter_read
		and state.echo == "kitchen"
		and state.fear == 1350
		and state.income() == 1.5
	)


func _slot_details() -> Array:
	var details := []
	for id in ["Slot1", "Slot2"]:
		var slot := _button(id)
		details.append(
			[slot.get_global_rect(), slot.disabled, slot.focus_mode, slot.accessibility_name]
		)
	return details


func _counter(language: String) -> String:
	return "Один знак из двух" if language == "ru" else "One of two signs"


func _one_knock(rules: KnockRules, hint: String) -> bool:
	return (
		_game.state.answering
		and rules.draft == PackedStringArray(["knock"])
		and rules.editing == -1
		and _label("Line") == _game.tr(rules.request.prompt)
		and _label("Hint") == hint
		and not _button("Slot1").disabled
		and _button("Slot1").text.contains(_game.tr("knock.knock"))
		and _button("Slot2").disabled
		and _button("Slot2").text.contains("—")
		and _button("Send").disabled
	)


func _targets_fit(workshop: bool) -> bool:
	var ids := ["Light", "Knock", "Slot1", "Slot2", "Leave", "Help", "Send"]
	if workshop:
		ids.append("Radio")
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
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
			printerr("R33 target inaccessible: ", id, " ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr("R33 targets too close: ", id, " ", rect, " ", other)
				return false
		areas.append(rect)
	return true


func _send(language: String) -> bool:
	await _tap("Radio")
	if _button("Send").disabled:
		return false
	await _tap("Send")
	await _settle()
	if (
		not _game.state.radio_solved
		or _game.state.answering
		or not _mail_and_income()
		or not _label("Line").contains("03:17")
	):
		return false
	return await _frame("r33_tape_" + language)


func _kitchen(language: String) -> bool:
	Trial.start(_game, true, language, true)
	await _settle()
	var state := _game.state
	if state.room != "kitchen" or state.solved or state.stage != GameState.AUTOMATED:
		return false
	if not _one_knock(state.nina, _counter(language)) or not _targets_fit(false):
		return false
	return await _frame("r33_kitchen_" + language)


func _settle() -> void:
	for i in 3:
		await _game.get_tree().process_frame


func _frame(id: String) -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	if _game.size != bounds.size or not _game.options.large or not _game.options.reduced:
		printerr("R33 expected large text and reduced motion without overflow: ", id)
		return false
	var labels: Array[Label] = [_game.line]
	if _game.state.answering:
		labels.append(_game.hint)
	for label in labels:
		if not label.is_visible_in_tree() or not bounds.encloses(label.get_global_rect()):
			printerr("R33 missing or clipped label: ", id, " ", label.name)
			return false
	return await Snapshot.check(_viewport, id, true)
