extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/dial_trial.gd")
const A := preload("res://tests/playtests/dial_a.tscn")
const B := preload("res://tests/playtests/dial_b.tscn")
var trial: Trial


func test_same_needle_and_earnings(tree: SceneTree) -> bool:
	for language: String in ["ru", "en"]:
		for size in Snapshot.SIZES:
			_viewport = SubViewport.new()
			_viewport.size = size
			_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			tree.root.add_child(_viewport)
			var ok := await _compare(language)
			_viewport.free()
			if not ok:
				printerr("Dial comparison failed ", language, " ", size)
				return false
	return true


func _launch(scene: PackedScene, language: String) -> void:
	trial = scene.instantiate()
	_viewport.add_child(trial)
	trial.set_process(false)
	_game = trial.game
	_game.replay_input = true
	_game.workshop.set_process(false)
	_game.set_language(language)
	for i in 3:
		await _viewport.get_tree().process_frame
	trial.advance(2050)
	for i in 3:
		await _viewport.get_tree().process_frame


func _compare(language: String) -> bool:
	await _launch(A, language)
	if not _fits() or not await Snapshot.check(_viewport, "r61_a_" + language, true):
		return false
	var original := _viewport.get_texture().get_image()
	var state := _game.state.snapshot()
	trial.free()
	await _launch(B, language)
	if not _fits() or not await Snapshot.check(_viewport, "r61_b_" + language, true):
		return false
	var variant := _viewport.get_texture().get_image()
	if state != _game.state.snapshot() or Snapshot.matches(original, variant):
		printerr("Missing hand or changed income")
		return false
	var room := _game.workshop
	var zoom := room._zoom()
	var start := room.global_position + room._origin() + Vector2(118, 55) * zoom
	var end := start + Vector2(16, 14) * zoom
	var area := Rect2i(start.floor(), end.ceil() - start.floor())
	variant.blit_rect(original, area, area.position)
	if not Snapshot.matches(original, variant):
		printerr("Difference outside the dial")
		return false
	trial.advance(400)
	_game.options.reduced = true
	_game.refresh()
	trial.advance(2000)
	if trial.palm.visible or room._lit:
		return false
	trial.advance(350)
	await _tap("Flash")
	return trial.palm.visible and await Snapshot.check(_viewport, "r61_reduced_" + language, true)


func _fits() -> bool:
	var areas: Array[Rect2] = []
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	for button: ActionButton in _game.game.find_children("*", "ActionButton", true, false):
		if not button.is_visible_in_tree() or button.disabled:
			continue
		var area := button.get_global_rect()
		if area.size.x < 48 or area.size.y < 48 or not bounds.encloses(area):
			printerr("Dial target ", button.name, " ", area)
			return false
		for other in areas:
			if area.grow(8).intersects(other):
				printerr("Dial gap ", button.name, " ", area, " ", other)
				return false
		areas.append(area)
	return _game.size == bounds.size
