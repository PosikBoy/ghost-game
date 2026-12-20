extends "res://tests/functional/episode_case.gd"


func test_save_warning_and_temporary_status(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var path := "user://recovery_frames_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var file := FileAccess.open(path + ".json", FileAccess.WRITE)
	file.store_string(JSON.stringify({"version": GameState.SAVE_VERSION + 1}))
	file.close()
	var options := Preferences.new(path + ".cfg")
	options.large = true
	options.reduced = true
	var ok := true
	for size in Snapshot.SIZES:
		for locale in ["ru", "en"]:
			options.language = locale
			ok = options.store() and ok
			_viewport = SubViewport.new()
			_viewport.size = size
			_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			tree.root.add_child(_viewport)
			_game = MAIN.instantiate() as Main
			_game.profile = path
			_game.replay_input = true
			_viewport.add_child(_game)
			_game.set_process(false)
			ok = await _frame("recovery_load_" + locale) and ok
			await _tap("PlayTemporary")
			ok = await _frame("recovery_temporary_" + locale) and ok
			_viewport.free()
	DirAccess.remove_absolute(path + ".json")
	DirAccess.remove_absolute(path + ".cfg")
	TranslationServer.set_locale(original)
	return ok


func _frame(label: String) -> bool:
	for i in 3:
		await _viewport.get_tree().process_frame
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var valid := bounds.encloses(_game.get_global_rect())
	var previous := Rect2()
	var actions := ["Flash", "BuyLamp"] if _game.game.visible else ["RetrySave", "PlayTemporary"]
	for action in actions:
		var button := _button(action)
		var rect := button.get_global_rect()
		valid = (
			valid
			and button.is_visible_in_tree()
			and bounds.encloses(rect)
			and rect.size.x >= 48
			and rect.size.y >= 48
			and not rect.grow(8).intersects(previous)
		)
		previous = rect
	if not valid:
		printerr("Recovery controls outside viewport or overlapping: ", label, _viewport.size)
	return await Snapshot.check(_viewport, label, true) and valid
