extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/retry_trial.gd")


func test_reverse_reaction_only_changes_the_question(tree: SceneTree) -> bool:
	for language in ["ru", "en"]:
		if not await _at_all_sizes(tree, _compare.bind(language), true):
			return false
	return true


func _compare(language: String) -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Trial.start(_game, false, language)
	if not await _frame("ready", language):
		return false
	var initial := _viewport.get_texture().get_image()
	await _tap("Send")
	if not await _frame("a", language):
		return false
	var control := _viewport.get_texture().get_image()
	var state := _game.state.snapshot()
	Trial.start(_game, true, language)
	await _settle()
	if not Snapshot.matches(initial, _viewport.get_texture().get_image()):
		printerr("R43 changed the prepared pair")
		return false
	await _tap("Send")
	if not await _frame("b", language) or _game.state.snapshot() != state:
		return false
	if not _only_question(control):
		return false
	return await _other_error_and_tape(language)


func _only_question(control: Image) -> bool:
	var variant := _viewport.get_texture().get_image()
	var question := _game.find_child("RetryQuestion", true, false) as Label
	var rect := question.get_global_rect()
	if (
		not question.is_visible_in_tree()
		or not _game.speech.get_global_rect().encloses(rect)
		or rect.position.y < _game.line.get_global_rect().end.y
		or question.get_visible_line_count() < question.get_line_count()
		or Snapshot.matches(control, variant)
	):
		printerr("R43 extra line missing or clipped at ", _viewport.size)
		return false
	var area := Rect2i(rect)
	variant.blit_rect(control, area, area.position)
	if not Snapshot.matches(control, variant):
		printerr("R43 changed pixels outside RetryQuestion at ", _viewport.size)
		return false
	return true


func _other_error_and_tape(language: String) -> bool:
	await _tap("Knock")
	await _tap("Knock")
	await _tap("Send")
	if _label("Line") != _game.tr("knock.wrong") or not await _frame("double", language):
		return false
	await _tap("Knock")
	await _tap("Radio")
	await _tap("Send")
	return (
		_game.state.radio_solved
		and _label("Line").contains("03:17")
		and await _frame("tape", language)
	)


func _settle() -> void:
	for i in 3:
		await _game.get_tree().process_frame
	await RenderingServer.frame_post_draw


func _frame(key: String, language: String) -> bool:
	await _settle()
	if (
		not _game.options.large
		or not _game.options.reduced
		or _game.size != Vector2(_viewport.size)
		or _game.line.get_visible_line_count() < _game.line.get_line_count()
	):
		printerr("R43 invalid frame ", key, " ", _viewport.size, " ", language)
		return false
	return await Snapshot.check(_viewport, "r43_%s_%s" % [key, language], true)
