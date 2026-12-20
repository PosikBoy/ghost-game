extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/wait_trial.gd")
const A := preload("res://tests/playtests/wait_a.tscn")
const B := preload("res://tests/playtests/wait_b.tscn")
var trial: Trial
var _language_id := ""


func test_wait_or_move_after_light(tree: SceneTree) -> bool:
	for language: String in ["ru", "en"]:
		_language_id = language
		for size in Snapshot.SIZES:
			_viewport = SubViewport.new()
			_viewport.size = size
			_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			tree.root.add_child(_viewport)
			var ok := await _compare()
			_viewport.free()
			if not ok:
				printerr("Wait comparison failed ", language, " ", size)
				return false
	return true


func _launch(scene: PackedScene) -> void:
	trial = scene.instantiate()
	trial.prefix = ""
	_viewport.add_child(trial)
	trial.set_process(false)
	_game = trial.game
	_game.replay_input = true
	_game.set_language(_language_id)
	await _settle()


func _settle() -> void:
	for i in 4:
		await _viewport.get_tree().process_frame


func _compare() -> bool:
	await _launch(A)
	if not await _frame("price"):
		return false
	await _tap("Bulb")
	if not await _frame("a"):
		return false
	var state := _game.state.snapshot()
	trial.free()
	await _launch(B)
	await _tap("Bulb")
	if not await _frame("b") or state != _game.state.snapshot():
		return false
	trial.advance(17)
	await _settle()
	if not _fits():
		return false
	trial.advance(4983)
	if not await _frame("five"):
		return false
	return await _shelf()


func _shelf() -> bool:
	await _tap("EchoTab")
	if not await _frame("shelf"):
		return false
	await _tap("Assign")
	if not await _frame("moved"):
		return false
	await _tap("AssignOther")
	trial.advance(15000)
	if not await _frame("ready"):
		return false
	await _tap("Journal")
	return await _frame("read")


func _frame(key: String) -> bool:
	await _settle()
	return _fits() and await Snapshot.check(_viewport, "r58_%s_%s" % [key, _language_id], true)


func _fits() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	for item: ActionButton in _game.game.find_children("*", "ActionButton", true, false):
		if not item.is_visible_in_tree() or item.disabled:
			continue
		var area := item.get_global_rect()
		if area.size.x < 48 or area.size.y < 48 or not bounds.encloses(area):
			printerr("Target ", item.name, " ", area)
			return false
		for other in areas:
			if area.grow(8).intersects(other):
				printerr("Touch gap ", item.name, " ", area, " ", other)
				return false
		areas.append(area)
	var label := trial.note
	if label.is_visible_in_tree():
		var rect := label.get_global_rect()
		if not bounds.encloses(rect) or label.get_line_count() != 3:
			printerr("Wait note ", label.text, " ", rect)
			return false
		for other in areas:
			if rect.intersects(other):
				return false
	return _game.size == bounds.size
