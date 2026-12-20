extends "res://tests/functional/episode_case.gd"

var _path := "user://recovery_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]


func test_future_save_is_guarded(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var save := SaveGame.new(_path + ".json")
	var state := GameState.new()
	state.add_fear(42)
	var ok := save.save(state, 1000) and save.save(state, 2000)
	var future := JSON.stringify({"version": GameState.SAVE_VERSION + 1})
	var backup := FileAccess.get_file_as_bytes(_path + ".json.bak")
	_replace(future)
	for locale in ["ru", "en"]:
		var options := Preferences.new(_path + ".cfg")
		options.language = locale
		options.large = true
		ok = options.store() and ok
		await _open(tree)
		ok = await _try_temporary(locale) and ok
		_viewport.free()
		await _open(tree)
		ok = not _game.game.visible and ok
		_viewport.free()
		ok = (
			FileAccess.get_file_as_string(_path + ".json") == future
			and FileAccess.get_file_as_bytes(_path + ".json.bak") == backup
			and ok
		)
	_cleanup(original)
	return ok


func _try_temporary(locale: String) -> bool:
	if _game.game.visible or _game.options.language != locale:
		return false
	var message := _label("SaveMessage")
	if not message.contains("новой версии" if locale == "ru" else "newer version"):
		return false
	_game.advance(24000)
	_game.debug_command("fear", "100")
	var point := _button("PlayTemporary").get_global_rect().get_center()
	_touch(point, true)
	_drag(point + Vector2(18, 0), Vector2(18, 0))
	_touch(point, false)
	await _tap("RetrySave")
	if _game.game.visible or _game.state.fear != 0 or _game.state.elapsed_ms != 0:
		return false
	await _tap("PlayTemporary")
	await _purchase()
	_game.advance(11000)
	_game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	return (
		_game.game.visible
		and _game.state.income() == 1
		and _game.state.fear == 11
		and _visible("ProfileStatus")
		and _label("ProfileStatus") == _game.tr("recovery.temporary")
	)


func _open(tree: SceneTree) -> void:
	_viewport = SubViewport.new()
	_viewport.size = Vector2i(320, 640)
	tree.root.add_child(_viewport)
	_game = MAIN.instantiate() as Main
	_game.profile = _path
	_game.time_source = func() -> int: return 5000
	_viewport.add_child(_game)
	_game.set_process(false)
	await tree.process_frame
	await tree.process_frame


func _purchase() -> void:
	var point := _button("Flash").get_global_rect().get_center()
	_touch(point, true)
	_game.advance(6000)
	_touch(point, false)
	await _tap("BuyLamp")


func _visible(id: String) -> bool:
	var item := _game.find_child(id, true, false) as Control
	return item != null and item.is_visible_in_tree()


func _replace(text: String) -> void:
	var file := FileAccess.open(_path + ".json", FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _cleanup(locale: String) -> void:
	TranslationServer.set_locale(locale)
	for suffix in [".json", ".json.bak", ".cfg", ".json.tmp"]:
		if FileAccess.file_exists(_path + suffix):
			DirAccess.remove_absolute(_path + suffix)


func test_corrupt_profile_retries_from_backup_once(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	_replace("{")
	await _open(tree)
	var ok := not _game.game.visible and _label("SaveMessage") == _game.tr("recovery.failed")
	var state := GameState.new()
	state.add_fear(15)
	state.buy_lamp()
	ok = SaveGame.new(_path + ".json.bak").save(state, 1000) and ok
	await _tap("RetrySave")
	ok = (
		ok
		and _game.game.visible
		and _game.state.fear == 7
		and _visible("ProfileStatus")
		and _label("ProfileStatus") == _game.tr("recovery.restored")
	)
	_viewport.free()
	await _open(tree)
	ok = ok and _game.state.fear == 7 and not _visible("ProfileStatus")
	_viewport.free()
	_cleanup(original)
	return ok


func test_write_retry_keeps_purchase_and_earnings(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	await _open(tree)
	var obstacle := _path + ".json.tmp"
	var ok := _game.game.visible and DirAccess.make_dir_absolute(obstacle) == OK
	await _purchase()
	ok = (
		ok
		and _visible("RetrySave")
		and not _visible("PlayTemporary")
		and _label("SaveMessage") == _game.tr("recovery.write")
	)
	await _tap("RetrySave")
	_game.advance(3000)
	ok = ok and _visible("RetrySave") and _game.state.fear == 3
	DirAccess.remove_absolute(obstacle)
	await _tap("RetrySave")
	var saved := GameState.new()
	ok = (
		ok
		and _game.game.visible
		and not _visible("ProfileStatus")
		and FileAccess.file_exists(_path + ".json")
		and SaveGame.new(_path + ".json").load_into(saved, 5000)
		and saved.fear == 3
		and saved.income() == 1
	)
	_viewport.free()
	_cleanup(original)
	return ok


func test_failed_preferences_do_not_disable_purchases(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	await _open(tree)
	var obstacle := _path + ".cfg"
	var ok := DirAccess.make_dir_absolute(obstacle) == OK
	await _tap("Settings")
	await _tap("English")
	ok = (
		ok
		and _visible("CloseWarning")
		and not _visible("RetrySave")
		and _label("SaveMessage") == _game.tr("recovery.language")
	)
	await _tap("CloseWarning")
	await _tap("Back")
	await _purchase()
	_viewport.free()
	DirAccess.remove_absolute(obstacle)
	await _open(tree)
	ok = ok and _game.game.visible and _game.state.income() == 1 and _game.state.fear == 0
	_viewport.free()
	_cleanup(original)
	return ok


func test_restored_notice_expires(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var save := SaveGame.new(_path + ".json.bak")
	var ok := save.save(GameState.new(), 5000)
	_replace("{")
	await _open(tree)
	ok = ok and _game.game.visible and _visible("ProfileStatus")
	_game.advance(4001)
	ok = ok and not _visible("ProfileStatus")
	_viewport.free()
	_cleanup(original)
	return ok


func test_autosave_after_dismissed_failure(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	await _open(tree)
	var obstacle := _path + ".json.tmp"
	var ok := DirAccess.make_dir_absolute(obstacle) == OK
	await _purchase()
	await _tap("CloseWarning")
	_game.advance(10000)
	ok = (
		ok
		and _game.game.visible
		and _visible("ProfileStatus")
		and _label("ProfileStatus") == _game.tr("recovery.unsaved")
	)
	DirAccess.remove_absolute(obstacle)
	_game.advance(10000)
	var saved := GameState.new()
	ok = (
		ok
		and not _visible("ProfileStatus")
		and SaveGame.new(_path + ".json").load_into(saved, 5000)
		and saved.income() == 1
		and saved.fear == 20
	)
	_viewport.free()
	_cleanup(original)
	return ok
