extends "res://tests/functional/episode_case.gd"


func test_bilingual_settings(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _settings_frames)


func _settings_frames() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.apply("fr_FR")
	await _tap("Settings")
	await _game.get_tree().process_frame
	var ok := await _check_frame("settings_system_en")
	await _tap("Back")
	_game.options.apply("ru_RU")
	_game.options.large = true
	_game.refresh()
	await _tap("Settings")
	await _game.get_tree().process_frame
	ok = await _check_frame("settings_system_ru_large") and ok
	await _tap("Large")
	for locale in ["ru", "en"]:
		await _tap("Russian" if locale == "ru" else "English")
		for next in ["", "Large", "Reduced", "Large"]:
			if next != "":
				await _tap(next)
			if next == "Large":
				await _tap("FlourMode")
				await _tap("HandMode")
				await _tap("RewireMode")
			await _game.get_tree().process_frame
			var label := (
				"settings_%s_%s_%s"
				% [
					locale,
					"large" if _game.options.large else "normal",
					"reduced" if _game.options.reduced else "motion"
				]
			)
			ok = await _check_frame(label) and ok
		await _tap("Reduced")
	return ok


func _check_frame(label: String) -> bool:
	var matched := await Snapshot.check(_viewport, label, true)
	var image := _viewport.get_texture().get_image()
	if image == null or image.is_empty():
		return false
	return _check_contrast(image) and matched


# Test dark marks and switch positions using brightness only.
func _check_contrast(image: Image) -> bool:
	var menu := _game.get_node("SettingsView")
	var choices := {"ru": "Russian", "en": "English", "system": "System"}
	for key: String in choices:
		var button := menu.find_child(choices[key], true, false) as Button
		var rect := button.get_global_rect()
		var x := int(rect.position.x) + 19
		var y := floori(rect.get_center().y)
		var upper := image.get_pixel(x, y - 6).get_luminance()
		var lower := image.get_pixel(x, y + 3).get_luminance()
		if (lower - upper > 0.6) != (_game.options.language == key):
			printerr("Unexpected language mark ", key)
			return false
	var enabled := {
		"Large": _game.options.large,
		"Reduced": _game.options.reduced,
		"HandMode": _game.options.hand,
		"FlourMode": _game.options.flour,
		"RewireMode": _game.options.rewire
	}
	for id in enabled:
		var button := menu.find_child(id, true, false) as Button
		var rect := button.get_global_rect()
		var on: bool = enabled[id]
		var y := floori(rect.get_center().y) - 7
		var left := image.get_pixel(int(rect.end.x) - 40, y).get_luminance()
		var right := image.get_pixel(int(rect.end.x) - 16, y).get_luminance()
		if absf(left - right) < 0.4 or (left > right) != on:
			printerr("Unexpected switch position ", id)
			return false
	return true
