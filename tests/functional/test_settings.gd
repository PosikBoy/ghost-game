extends "res://tests/functional/episode_case.gd"


func test_settings_layout_and_input(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _exercise)


func _exercise() -> bool:
	_game.options.apply("de_DE")
	await _tap("Settings")
	if TranslationServer.get_locale() != "en" or not _button("System").text.contains("English"):
		return false
	var point := _button("Reduced").get_global_rect().get_center()
	_touch(point, true)
	_game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	_touch(point, false)
	if _game.options.reduced:
		return false
	for id in ["Russian", "English"]:
		await _tap(id)
		var large := false
		var reduced := false
		for next in ["", "Large", "Reduced", "Large", "Reduced"]:
			match next:
				"Large":
					large = not large
					await _tap(next)
				"Reduced":
					reduced = not reduced
					await _tap(next)
			await _game.get_tree().process_frame
			if not _geometry() or not _reflects_preferences(id):
				return false
			_swipe("Reduced")
			_swipe("Large")
			_swipe("System")
			if (
				not _reflects_preferences(id)
				or _game.state.fear != 0
				or _game.options.large != large
				or _game.options.reduced != reduced
			):
				return false
		await _tap("ExtrasTab")
		if not _geometry():
			return false
		await _tap("DisplayTab")
	return _game.options.language == "en" and not _game.options.reduced and not _game.options.large


func _swipe(id: String) -> void:
	var start := _button(id).get_global_rect().get_center()
	_touch(start, true)
	var offset := Vector2(0, 20)
	_drag(start + offset, offset)
	_drag(start, -offset)
	_touch(start, false)


func _reflects_preferences(id: String) -> bool:
	var settings := _game.options
	if settings.language != ("ru" if id == "Russian" else "en"):
		return false
	if not _button(id).accessibility_name.contains(_game.tr("game.selected")):
		return false
	if not _button("System").is_visible_in_tree() or _button("RewireMode").is_visible_in_tree():
		return false
	for target in ["Large", "Reduced"]:
		var enabled := settings.large if target == "Large" else settings.reduced
		if not _button(target).accessibility_name.contains(
			_game.tr("game.on" if enabled else "game.off")
		):
			return false
		if _button(target).get_theme_font_size("font_size") != (19 if settings.large else 16):
			return false
	var sample := _game.find_child("TextSample", true, false) as Label
	var message := _game.tr("settings.sample")
	return (
		sample.is_visible_in_tree()
		and sample.tr(sample.text) == message
		and message != "settings.sample"
		and not message.is_empty()
		and sample.get_theme_font_size("font_size") == (19 if settings.large else 16)
		and sample.get_visible_line_count() >= sample.get_line_count()
	)


func _geometry() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	var menu := _game.get_node("SettingsView")
	for button: Button in menu.find_children("*", "Button", true, false):
		if not button.is_visible_in_tree():
			continue
		var rect := button.get_global_rect()
		if not bounds.encloses(rect) or rect.size.x < 48 or rect.size.y < 48:
			printerr("Incorrect settings target ", button.name, " ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr("Too close ", button.name, " ", rect, " ", other)
				return false
		areas.append(rect)
	return areas.size() >= 6


func test_nina_settings_persist_on_relaunch(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _both_languages)


func _both_languages() -> bool:
	_game.free()
	for id in ["Russian", "English"]:
		var path := "user://settings_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
		var ok := await _relaunch(path, id)
		_game.free()
		for suffix in [".json", ".json.bak", ".cfg"]:
			if (
				FileAccess.file_exists(path + suffix)
				and DirAccess.remove_absolute(path + suffix) != OK
			):
				return false
		if not ok:
			printerr("Settings did not persist for ", id)
			return false
	return true


func _start(path: String) -> void:
	_game = MAIN.instantiate() as Main
	_game.profile = path
	_game.time_source = func() -> int: return 100000
	_viewport.add_child(_game)
	_game.set_process(false)
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame


func _relaunch(path: String, id: String) -> bool:
	await _start(path)
	_game.set_language("ru" if id == "English" else "en")
	await _tap("Lamp")
	var original := _label("Line")
	if original != _game.tr("game.first_line"):
		return false
	await _tap("Settings")
	await _tap(id)
	for action in ["Large", "Reduced", "ExtrasTab", "HandMode", "FlourMode", "RewireMode", "Back"]:
		await _tap(action)
	if (
		not _game.line.is_visible_in_tree()
		or _button("Sieve").is_visible_in_tree()
		or _label("Line") == original
		or _label("Line") != _game.tr("game.first_line")
	):
		return false
	await _tap("Settings")
	if not _reflects_preferences(id) or _game.state.fear != 1.0:
		return false
	_game.free()
	await _start(path)
	if not await _restored_preferences(id):
		return false
	await _tap("Back")
	var point := _lamp()
	_touch(point, true)
	_game.advance(5500)
	_touch(point, false)
	await _viewport.get_tree().process_frame
	if _game.state.fear != 12.0:
		return false
	await _tap("BuyLamp")
	await _tap("Settings")
	_game.advance(5000)
	return _game.state.fear == 5.0 and _button(id).is_visible_in_tree()


func _restored_preferences(id: String) -> bool:
	await _tap("Settings")
	var settings := _game.options
	if not _reflects_preferences(id) or not settings.large or not settings.reduced:
		return false
	await _tap("ExtrasTab")
	if not settings.hand or not settings.flour or not settings.rewire or not _geometry():
		return false
	for target in ["HandMode", "FlourMode", "RewireMode"]:
		var item := _button(target)
		if (
			not item.is_visible_in_tree()
			or not item.accessibility_name.contains(_game.tr("game.on"))
		):
			return false
	return true
