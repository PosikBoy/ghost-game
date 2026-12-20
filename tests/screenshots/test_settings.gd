extends "res://tests/functional/episode_case.gd"


func test_bilingual_settings(tree: SceneTree) -> bool:
	var muted := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var passed := await _at_all_sizes(tree, _settings_frames)
	AudioServer.set_bus_mute(0, muted)
	return passed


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
			if _game.options.reduced:
				ok = await _toggle_extras(locale) and ok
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


func _toggle_extras(locale: String) -> bool:
	await _tap("ExtrasTab")
	await _viewport.get_tree().process_frame
	var options := _game.options
	var ok := true
	if options.large:
		ok = await _check_frame("settings_extras_%s_off" % locale, true)
		ok = ok and not options.hand and not options.flour and not options.rewire
	for id in ["FlourMode", "HandMode", "RewireMode"]:
		await _tap(id)
	if options.large:
		ok = await _check_frame("settings_extras_%s_on" % locale, true) and ok
	ok = (
		ok
		and options.hand == options.large
		and options.flour == options.large
		and options.rewire == options.large
	)
	await _tap("DisplayTab")
	return ok


func _check_frame(label: String, extras := false) -> bool:
	var matched := await Snapshot.check(_viewport, label, true)
	var image := _viewport.get_texture().get_image()
	if image == null or image.is_empty():
		return false
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var menu := _game.get_node("SettingsView") as Control
	if _game.size != bounds.size or not bounds.encloses(menu.get_global_rect()):
		printerr("Settings overflow ", label, " at ", _viewport.size)
		return false
	return _check_contrast(image, extras) and (not extras or _help_fits(bounds)) and matched


func _help_fits(bounds: Rect2) -> bool:
	for id: String in ["Hand", "Flour", "Rewire"]:
		var card := _button(id + "Mode").get_global_rect()
		var help := _game.find_child(id + "Help", true, false) as Label
		var key := "settings.%s_help" % id.to_lower()
		var text := _game.tr(key)
		var pt := help.get_theme_font_size("font_size")
		if (
			not help.is_visible_in_tree()
			or text == key
			or text.is_empty()
			or _game.tr(help.text) != text
			or not bounds.encloses(card)
			or not card.encloses(help.get_global_rect())
			or pt < 17
			or help.get_visible_line_count() < help.get_line_count()
		):
			printerr("Unreadable ", key, " at ", help.get_global_rect(), " font ", pt)
			return false
		if help.autowrap_mode == TextServer.AUTOWRAP_OFF:
			var font := help.get_theme_font("font")
			var extent := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt)
			if extent.x > help.size.x:
				printerr("Clipped ", key, " width ", extent.x, " / ", help.size.x)
				return false
	return true


# Test dark marks and switch positions using brightness only.
func _check_contrast(image: Image, extras: bool) -> bool:
	var menu := _game.get_node("SettingsView")
	var choices := {"ru": "Russian", "en": "English", "system": "System"}
	for key: String in choices:
		var button := menu.find_child(choices[key], true, false) as Button
		if button.is_visible_in_tree() == extras:
			return false
		if extras:
			continue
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
		var on_extras: bool = id in ["HandMode", "FlourMode", "RewireMode"]
		if button.is_visible_in_tree() != (extras == on_extras):
			return false
		if not button.is_visible_in_tree():
			continue
		var rect := button.get_global_rect()
		var on: bool = enabled[id]
		var center := rect.position.y + 24 if on_extras else rect.get_center().y
		var y := floori(center) - 7
		var left := image.get_pixel(int(rect.end.x) - 40, y).get_luminance()
		var right := image.get_pixel(int(rect.end.x) - 16, y).get_luminance()
		if absf(left - right) < 0.4 or (left > right) != on:
			printerr("Unexpected switch position ", id)
			return false
	return true
