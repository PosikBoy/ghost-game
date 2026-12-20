extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/retry_trial.gd")


func test_retry_from_both_launchers_without_a_profile(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var muted := AudioServer.is_bus_mute(0)
	for variant in ["a", "b"]:
		var scene := load("res://tests/playtests/retry_%s.tscn" % variant) as PackedScene
		var trial := scene.instantiate()
		_viewport = SubViewport.new()
		_viewport.size = Vector2i(320, 640)
		tree.root.add_child(_viewport)
		_viewport.add_child(trial)
		_game = trial.get_node("Main") as Main
		_game.set_process(false)
		var fresh := GameState.new()
		var saved := _game.state.snapshot()
		var ok := (
			_game.profile.is_empty()
			and _game.session.saves == null
			and _game.options.large
			and _game.options.reduced
			and AudioServer.is_bus_mute(0)
			and fresh.restore(saved)
			and fresh.snapshot() == saved
			and _ready_pair()
		)
		await _settle()
		await _tap("Send")
		ok = ok and _reaction(variant == "b")
		_viewport.free()
		if (
			not ok
			or AudioServer.is_bus_mute(0) != muted
			or TranslationServer.get_locale() != original
		):
			return false
	return true


func test_retry_language_incomplete_send_and_tape(tree: SceneTree) -> bool:
	return await _both(tree, _play)


func test_retry_other_error_and_help_are_unchanged(tree: SceneTree) -> bool:
	return await _both(tree, _other_error)


func _both(tree: SceneTree, run: Callable) -> bool:
	for language in ["ru", "en"]:
		for variant_b in [false, true]:
			if not await _at_all_sizes(tree, run.bind(variant_b, language)):
				printerr("Retry failed in ", language, ", B = ", variant_b)
				return false
	return true


func _ready_pair() -> bool:
	return (
		_game.state.room == "workshop"
		and _game.state.answering
		and _game.state.semyon.draft == PackedStringArray(["radio", "knock"])
		and _game.state.semyon.feedback.is_empty()
		and not _button("Send").disabled
		and _prompt()
	)


func _prompt() -> bool:
	return _label("Line") == _game.tr("radio.request") and not _question().visible


func _question() -> Label:
	return _game.find_child("RetryQuestion", true, false) as Label


func _reaction(variant_b: bool) -> bool:
	var expected := (
		"Поможешь поймать сигнал?" if _game.options.language == "ru" else "Help me tune in?"
	)
	return (
		_game.state.semyon.draft.is_empty()
		and _game.state.semyon.feedback == "radio.reverse"
		and _game.state.semyon.mistakes == 1
		and _game.state.answering
		and _empty_slots()
		and _button("Send").disabled
		and _label("Line") == _game.tr("radio.reverse")
		and _question().is_visible_in_tree() == variant_b
		and _question().text == expected
		and _label("Hint") == _game.tr("knock.compose")
	)


func _begin(variant_b: bool, language: String) -> bool:
	Trial.start(_game, variant_b, language)
	await _settle()
	if not _ready_pair() or not _fits():
		return false
	var original := _layout()
	await _tap("Send")
	await _settle()
	if original != _layout():
		printerr("Layout moved on send: ", original, " vs ", _layout())
		return false
	return _reaction(variant_b) and _fits()


func _play(variant_b: bool, language: String) -> bool:
	if not await _begin(variant_b, language):
		return false
	var state := _game.state
	var saved := state.snapshot()
	await _language("English" if language == "ru" else "Russian")
	await _settle()
	if state.snapshot() != saved or not _reaction(variant_b) or not _fits():
		return false
	await _tap("Knock")
	await _tap("Send")
	if (
		not _button("Send").disabled
		or state.semyon.draft != PackedStringArray(["knock"])
		or not _prompt()
	):
		return false
	await _tap("Radio")
	if _button("Send").disabled or not _prompt():
		return false
	await _tap("Send")
	if (
		not state.radio_solved
		or state.answering
		or state.radio
		or not _label("Line").contains("03:17")
		or _question().visible
		or state.fear != 0
		or state.income() != 1
		or state.letter
	):
		return false
	return await _inspect_and_earn()


func _inspect_and_earn() -> bool:
	var state := _game.state
	await _tap("Inspect")
	if _label("Line") != _game.tr("radio.clue"):
		return false
	await _tap("Inspect")
	await _tap("Flash")
	_game.advance(1000)
	return state.fear == 2 and state.income() == 1 and not state.radio_letter


func _dismiss_help(variant_b: bool) -> bool:
	var saved := _game.state.snapshot()
	await _tap("Help")
	await _settle()
	if (
		not _button("Reveal").is_visible_in_tree()
		or _question().is_visible_in_tree() != variant_b
		or _label("Line") != _game.tr("radio.reverse")
		or not _empty_slots()
		or not _fits()
	):
		return false
	await _tap("Help")
	await _settle()
	return _game.state.snapshot() == saved and _reaction(variant_b)


func _other_error(variant_b: bool, language: String) -> bool:
	if not await _begin(variant_b, language) or not await _dismiss_help(variant_b):
		return false
	await _tap("Leave")
	if _game.state.answering or _question().visible:
		return false
	await _tap("Reply")
	if not _reaction(variant_b):
		return false
	await _tap("WorkshopPipe")
	if not _prompt() or not _button("Send").disabled:
		return false
	await _tap("Knock")
	await _tap("Send")
	if (
		not _empty_slots()
		or _question().visible
		or not _button("Send").disabled
		or _label("Line") != _game.tr("knock.wrong")
		or not _button("Knock").text.begins_with("→")
	):
		return false
	return await _use_help()


func _use_help() -> bool:
	var before := _game.state.snapshot()
	await _tap("Help")
	if (
		not _button("Reveal").is_visible_in_tree()
		or not _empty_slots()
		or _label("Hint") != _game.tr("knock.start_with") % _game.tr("knock.knock")
		or before != _game.state.snapshot()
		or not _fits()
	):
		return false
	await _tap("Reveal")
	if not _prompt() or _label("Hint") != _game.tr("knock.example") or _button("Send").disabled:
		return false
	await _tap("Send")
	return _game.state.radio_solved and _game.state.fear == 0 and not _question().visible


func _settle() -> void:
	for i in 3:
		await _game.get_tree().process_frame


func _layout() -> Array:
	var result := [_game.workshop.get_global_rect(), _game.speech.get_global_rect()]
	for id in ["Light", "Knock", "Radio", "Slot1", "Slot2", "Help", "Send", "Leave"]:
		result.append(_button(id).get_global_rect())
	return result


func _fits() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	for button: Button in _game.game.find_children("*", "Button", true, false):
		if not button.is_visible_in_tree():
			continue
		var area := button.get_global_rect()
		if not bounds.encloses(area) or area.size.x < 48 or area.size.y < 48:
			printerr("Invalid retry target ", button.name, " ", area)
			return false
		for other in areas:
			if area.grow(8).intersects(other):
				printerr("Retry target gap ", button.name, " ", area, " ", other)
				return false
		areas.append(area)
	for item: Label in [_game.line, _game.hint, _question()]:
		if (
			item.visible
			and (
				not bounds.encloses(item.get_global_rect())
				or item.get_visible_line_count() < item.get_line_count()
			)
		):
			printerr("Retry text clipped ", item.name, " ", item.text)
			return false
	return _game.size == bounds.size
