extends "res://tests/functional/episode_case.gd"


func test_flour_touch_and_automatic_blinks(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _both_trails)


func _both_trails() -> bool:
	_game.options.flour = true
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language("ru")
	await _game.get_tree().process_frame
	if _button("Sieve").is_visible_in_tree():
		return false
	var lamp := _lamp()
	_touch(lamp, true)
	_game.advance(6000)
	_touch(lamp, false)
	await _tap("BuyLamp")
	var state := _game.state
	if state.fear != 0 or state.income() != 1 or not _sieve_fits():
		return false
	await _tap("Sieve")
	if not _choices_fit("У миски", "У стены"):
		return false
	var target := _button("FlourWall").get_global_rect().get_center()
	_touch(target, true)
	_touch(target, false, true)
	await _tap("FlourCancel")
	if not _trail("", 0) or _button("FlourBowl").is_visible_in_tree():
		return false
	await _tap("Sieve")
	await _tap("FlourBowl")
	if not _trail("bowl", 0) or state.fear != 0:
		return false
	return await _bowl() and await _move_and_upgrade()


func _bowl() -> bool:
	var state := _game.state
	await _tap("Lamp")
	_game.advance(999)
	if not _trail("bowl", 0) or not is_equal_approx(state.fear, 1.999):
		return false
	_game.advance(1)
	if not _trail("bowl", 1):
		return false
	await _language("English")
	await _tap("Sieve")
	if not _choices_fit("By the bowl", "By the wall"):
		return false
	await _tap("FlourCancel")
	if not _trail("bowl", 1) or state.fear != 2:
		return false
	_game.advance(2000)
	if not _trail("bowl", 3):
		return false
	_game.advance(1000)
	return _trail("bowl", 3) and state.fear == 5


func _move_and_upgrade() -> bool:
	var state := _game.state
	await _tap("Sieve")
	await _tap("FlourWall")
	if not _trail("wall", 0):
		return false
	state.add_fear(91)
	_game.refresh()
	await _game.get_tree().process_frame
	await _tap("QuickSpoon")
	await _tap("QuickBulb")
	if state.fear != 0 or state.income() != 5 or not _trail("wall", 0):
		return false
	for i in range(1, 5):
		_game.advance(1000)
		if not _trail("wall", mini(i, 3)) or state.fear != i * 5:
			return false
	return _sieve_fits() and not state.solved and not state.letter


func _trail(place: String, prints: int) -> bool:
	var trail := _game.state.flour
	if trail.place != place or trail.prints != prints:
		printerr("Expected ", place, "/", prints, ", got ", trail.place, "/", trail.prints)
		return false
	return true


func _sieve_fits() -> bool:
	var sieve := _button("Sieve")
	var area := sieve.get_global_rect()
	if not sieve.is_visible_in_tree() or area.size.x < 48 or area.size.y < 48:
		return false
	for id in ["Lamp", "Radiator", "PipeMarks"]:
		var other := _button(id)
		if other.is_visible_in_tree() and area.grow(8).intersects(other.get_global_rect()):
			printerr("Sieve too close to ", id, " at ", area)
			return false
	return _game.kitchen.get_global_rect().encloses(area)


func _choices_fit(bowl: String, wall: String) -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	for id in ["FlourBowl", "FlourWall", "FlourCancel"]:
		var item := _button(id)
		var area := item.get_global_rect()
		var fits := bounds.encloses(area) and area.size.x >= 48 and area.size.y >= 48
		if not item.is_visible_in_tree() or not fits:
			printerr("Invalid flour choice ", id, " at ", area)
			return false
		for other in areas:
			if area.grow(8).intersects(other):
				return false
		areas.append(area)
	var text := tr(_button("FlourBowl").text)
	return text.contains(bowl) and tr(_button("FlourWall").text).contains(wall)


func test_two_prints_survive_offline_income(tree: SceneTree) -> bool:
	var path := "user://flour_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var original := TranslationServer.get_locale()
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(320, 640)
	tree.root.add_child(_viewport)
	var ok := await _restart(path)
	_viewport.free()
	TranslationServer.set_locale(original)
	for ext in [".json", ".json.bak", ".cfg"]:
		if FileAccess.file_exists(path + ext):
			DirAccess.remove_absolute(path + ext)
	return ok


func _load_profile(path: String, now: int) -> void:
	_game = MAIN.instantiate() as Main
	_game.profile = path
	_game.time_source = func() -> int: return now
	_viewport.add_child(_game)
	_game.set_process(false)
	await _viewport.get_tree().process_frame


func _restart(path: String) -> bool:
	await _load_profile(path, 10000)
	_game.state.stage = GameState.AUTOMATED
	_game.refresh()
	if _button("Sieve").is_visible_in_tree():
		return false
	await _tap("Settings")
	await _tap("ExtrasTab")
	await _tap("FlourMode")
	await _tap("Back")
	await _tap("Sieve")
	await _tap("FlourWall")
	_game.advance(2000)
	if not _trail("wall", 2):
		return false
	_game.free()
	await _load_profile(path, 70000)
	if (
		not _game.options.flour
		or not _sieve_fits()
		or not _trail("wall", 2)
		or _game.state.fear != 62
	):
		return false
	_game.advance(3000, false)
	if not _trail("wall", 2) or _game.state.fear != 65:
		return false
	_game.advance(1000)
	return _trail("wall", 3) and _game.state.fear == 66
