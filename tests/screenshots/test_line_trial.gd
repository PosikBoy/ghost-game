extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/line_trial.gd")


func test_current_call_after_spoon(tree: SceneTree) -> bool:
	for language in ["ru", "en"]:
		if not await _at_all_sizes(tree, _compare.bind(language), true):
			return false
	return true


func _compare(language: String) -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var original: Image
	var bounds: Rect2i
	for variant_b in [false, true]:
		Trial.start(_game, variant_b, language)
		var prefix := "r51_b_" if variant_b else "r51_a_"
		if not await _frame(prefix + "start_" + language):
			return false
		await _tap("BellSpoon")
		if not await _frame(prefix + "spoon_" + language):
			return false
		var frame := _viewport.get_texture().get_image()
		var row := Rect2i(_button("Call1").get_global_rect())
		if variant_b:
			if row != bounds or Snapshot.matches(frame, original):
				printerr("R51 expected a different marker in the same row")
				return false
			frame.blit_rect(original, row, row.position)
			if not Snapshot.matches(frame, original):
				printerr("R51 changed pixels outside the active row")
				return false
		else:
			original = frame
			bounds = row
	await _tap("BellIndicator")
	await _tap("BellRelay")
	if not await _frame("r51_order_" + language):
		return false
	await _tap("Ring")
	return await _frame("r51_cat_" + language)


func _frame(id: String) -> bool:
	for i in 3:
		await _game.get_tree().process_frame
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	if _game.size != bounds.size or not _game.options.large or not _game.options.reduced:
		return false
	for button: Button in _game._journal.find_children("*", "Button", true, false):
		if not button.is_visible_in_tree():
			continue
		var rect := button.get_global_rect()
		if not bounds.encloses(rect) or rect.size.x < 48 or rect.size.y < 48:
			printerr(id, " inaccessible target ", button.name, " ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr(id, " insufficient gap at ", button.name)
				return false
		areas.append(rect)
	return await Snapshot.check(_viewport, id, true)
