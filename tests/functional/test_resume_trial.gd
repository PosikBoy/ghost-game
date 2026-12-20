extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/resume_trial.gd")


func test_resume_workshop_after_letter(tree: SceneTree) -> bool:
	return await _both_variants(tree, _workshop)


func test_resume_replace_wrong_first_sign(tree: SceneTree) -> bool:
	return await _both_variants(tree, _kitchen)


func _both_variants(tree: SceneTree, scenario: Callable) -> bool:
	for language in ["ru", "en"]:
		var layouts := {}
		for variant_b in [false, true]:
			if not await _at_all_sizes(tree, scenario.bind(variant_b, language, layouts)):
				printerr("Resume trial failed in ", language, ", variant B = ", variant_b)
				return false
	return true


func _targets_fit() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	for button: Button in _game.game.find_children("*", "Button", true, false):
		if not button.is_visible_in_tree():
			continue
		var rect := button.get_global_rect()
		if not bounds.encloses(rect) or rect.size.x < 48 or rect.size.y < 48:
			printerr("Invalid target ", button.name, " at ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr("Insufficient gap around ", button.name, " at ", rect, " near ", other)
				return false
		areas.append(rect)
	var hint := _game.hint
	return (
		_game.size == bounds.size
		and hint.is_visible_in_tree()
		and bounds.encloses(hint.get_global_rect())
		and hint.get_visible_line_count() >= hint.get_line_count()
	)


func _same_slots(variant_b: bool, layouts: Dictionary) -> bool:
	var slots := []
	for id in ["Slot1", "Slot2"]:
		var slot := _button(id)
		var style := (
			slot.get_theme_stylebox("disabled" if slot.disabled else "normal") as StyleBoxFlat
		)
		slots.append(
			[slot.get_global_rect(), style.bg_color, slot.disabled, slot.accessibility_name]
		)
	if not variant_b:
		layouts[_viewport.size] = slots
	return slots == layouts[_viewport.size]


func _single(variant_b: bool, language: String, sign: String) -> bool:
	var rules := _game.state.semyon if _game.state.room == "workshop" else _game.state.nina
	var expected := "Один знак из двух" if language == "ru" else "One of two signs"
	if not variant_b:
		expected = "Коснись знака для замены" if language == "ru" else "Tap a sign to replace it"
	if _label("Hint") != expected:
		printerr("Expected ", expected, ", got ", _label("Hint"))
		return false
	return (
		_game.options.large
		and _game.options.reduced
		and _game.options.language == language
		and _game.state.answering
		and _label("Line") == _game.tr(rules.request.prompt)
		and rules.draft == PackedStringArray([sign])
		and rules.editing == -1
		and _button("Slot1").is_visible_in_tree()
		and not _button("Slot1").disabled
		and _button("Slot1").text.contains(_game.tr("knock." + sign))
		and _button("Slot2").is_visible_in_tree()
		and _button("Slot2").disabled
		and _button("Slot2").text.contains("—")
		and _button("Send").disabled
		and _targets_fit()
	)


func _workshop(variant_b: bool, language: String, layouts: Dictionary) -> bool:
	Trial.start(_game, variant_b, language)
	await _game.get_tree().process_frame
	var state := _game.state
	if (
		not _button("JournalBack").is_visible_in_tree()
		or _label("LetterBody") != _game.tr("game.letter_line")
		or not state.letter
		or not state.letter_read
		or state.room != "workshop"
		or state.radio_solved
		or state.fear != 1350
		or state.echo != "kitchen"
		or state.income() != 1.5
	):
		return false
	var before := state.snapshot()
	await _tap("JournalBack")
	if not _single(variant_b, language, "knock") or not _same_slots(variant_b, layouts):
		return false
	var other := "en" if language == "ru" else "ru"
	await _language("English" if other == "en" else "Russian")
	if not _single(variant_b, other, "knock") or state.snapshot() != before:
		return false
	await _tap("Radio")
	if not _complete(state.semyon, "knock", "radio"):
		return false
	await _tap("Send")
	if (
		not state.radio_solved
		or state.answering
		or state.radio
		or state.fear != 1350
		or state.income() != 1.5
		or state.echo != "kitchen"
		or not state.letter_read
		or not _game.line.is_visible_in_tree()
		or not _label("Line").contains("03:17")
	):
		return false
	return await _replay()


func _complete(rules: KnockRules, first: String, second: String) -> bool:
	return (
		rules.draft == PackedStringArray([first, second])
		and _label("Hint") == _game.tr("knock.edit")
		and not _button("Send").disabled
		and _targets_fit()
	)


func _replay() -> bool:
	var before := _game.state.snapshot()
	await _tap("Reply")
	if not _empty_slots() or _label("Hint") != _game.tr("knock.compose"):
		return false
	await _tap("Help")
	await _tap("Reveal")
	if _label("Hint") != _game.tr("knock.example") or _button("Send").disabled:
		return false
	await _tap("Send")
	return _game.state.snapshot() == before


func _kitchen(variant_b: bool, language: String, layouts: Dictionary) -> bool:
	Trial.start(_game, variant_b, language, true)
	await _game.get_tree().process_frame
	var state := _game.state
	if (
		state.room != "kitchen"
		or state.solved
		or state.income() != 1
		or not _single(variant_b, language, "knock")
		or not _same_slots(variant_b, layouts)
	):
		return false
	var before := state.snapshot()
	await _tap("Help")
	if (
		not _button("Reveal").is_visible_in_tree()
		or _label("Hint") != _game.tr("knock.start_with") % _game.tr("knock.light")
		or not _targets_fit()
		or state.snapshot() != before
	):
		return false
	await _tap("Help")
	if not _single(variant_b, language, "knock"):
		return false
	await _tap("Slot1")
	if state.nina.editing != 0 or _label("Hint") != _game.tr("knock.replace") % 1:
		return false
	await _tap("Light")
	if not _single(variant_b, language, "light"):
		return false
	return await _send_to_nina(before.fear)


func _send_to_nina(balance: float) -> bool:
	await _tap("Knock")
	var state := _game.state
	if not _complete(state.nina, "light", "knock") or state.solved:
		return false
	await _tap("Send")
	return (
		state.solved
		and not state.answering
		and state.fear == balance
		and state.income() == 1
		and _button("Inspect").is_visible_in_tree()
	)


func test_trial_scenes_isolate_player_progress(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var muted := AudioServer.is_bus_mute(0)
	for variant in ["a", "b"]:
		var scene := load("res://tests/playtests/resume_%s.tscn" % variant) as PackedScene
		var trial := scene.instantiate()
		tree.root.add_child(trial)
		var game := trial.get_node("Main") as Main
		game.set_process(false)
		var snapshot := game.state.snapshot()
		var restored := GameState.new()
		var ok: bool = (
			game.profile.is_empty()
			and game.session.saves == null
			and game._knock.show_pair_count == (variant == "b")
			and game._journal.visible
			and AudioServer.is_bus_mute(0)
			and restored.restore(snapshot)
			and restored.snapshot() == snapshot
			and restored.semyon.draft == PackedStringArray(["knock"])
			and restored.letter_read
		)
		trial.free()
		TranslationServer.set_locale(original)
		if not ok or AudioServer.is_bus_mute(0) != muted:
			return false
	return true
