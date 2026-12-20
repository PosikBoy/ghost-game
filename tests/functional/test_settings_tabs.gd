extends "res://tests/functional/episode_case.gd"

const EXTRAS := ["Hand", "Flour", "Rewire"]


func test_tabs_and_explanations(tree: SceneTree) -> bool:
	for language in ["ru", "en"]:
		if not await _at_all_sizes(tree, _tabs.bind(language)):
			return false
	return true


func _tabs(language: String) -> bool:
	_game.set_language(language)
	var original := _game.state.snapshot()
	await _tap("Settings")
	if not _page(false):
		return false
	for id in ["Large", "Reduced", "DisplayTab"]:
		await _tap(id)
	_swipe("ExtrasTab")
	if not _page(false) or not _game.options.large or not _game.options.reduced:
		return false
	if not _exclusive("ExtrasTab", "Large") or not _exclusive("Reduced", "ExtrasTab"):
		return false
	var navigation := _navigation()
	await _tap("ExtrasTab")
	await _tap("ExtrasTab")
	if navigation != _navigation() or not _page(true) or not await _switches():
		return false
	await _tap("DisplayTab")
	if navigation != _navigation() or not _page(false):
		return false
	await _tap("ExtrasTab")
	await _tap("Back")
	return original == _game.state.snapshot() and await _from_shop()


func _navigation() -> Array[Rect2]:
	var buttons: Array[Rect2] = []
	for id in ["DisplayTab", "ExtrasTab", "Back"]:
		buttons.append(_button(id).get_global_rect())
	return buttons


func _from_shop() -> bool:
	if not _button("Shop").is_visible_in_tree() or _button("Sieve").is_visible_in_tree():
		return false
	await _tap("Shop")
	await _tap("Settings")
	if not _page(false) or not _game.options.large or not _game.options.reduced:
		return false
	await _tap("Back")
	return _button("GoodsTab").is_visible_in_tree() and _button("StoreLamp").is_visible_in_tree()


func _page(extras: bool) -> bool:
	for target in ["DisplayTab", "ExtrasTab"]:
		var tab := _button(target)
		var selected: bool = (target == "ExtrasTab") == extras
		if (
			not tab.is_visible_in_tree()
			or tab.accessibility_name.contains(_game.tr("game.selected")) != selected
		):
			printerr("Incorrect active tab: ", target, " ", tab.accessibility_name)
			return false
	for id in ["System", "Russian", "English", "Large", "Reduced"]:
		if _button(id).is_visible_in_tree() == extras:
			return false
	for mode: String in EXTRAS:
		var help := _game.find_child(mode + "Help", true, false) as Label
		var option := _button(mode + "Mode")
		if help.is_visible_in_tree() != extras or option.is_visible_in_tree() != extras:
			return false
		if extras:
			var key := "settings." + mode.to_lower() + "_help"
			var message := _game.tr(key)
			if (
				help.tr(help.text) != message
				or message == key
				or message.is_empty()
				or not option.accessibility_name.contains(message)
			):
				printerr("Missing help: ", mode, " ", help.text)
				return false
	var sample := _game.find_child("TextSample", true, false) as Label
	return _button("Back").is_visible_in_tree() and sample.is_visible_in_tree() != extras


func _switches() -> bool:
	if not _exclusive("DisplayTab", "FlourMode") or not _exclusive("HandMode", "Back"):
		return false
	if not _exclusive("HandMode", "RewireMode") or not _page(true):
		return false
	for mode: String in EXTRAS:
		var id := mode + "Mode"
		_swipe(id)
		if not _matches(mode, false):
			return false
		await _tap(id)
		if not _matches(mode, true):
			return false
		await _tap(id)
		if not _matches(mode, false):
			return false
	return _game.options.large and _game.options.reduced


func _matches(mode: String, enabled: bool) -> bool:
	var option := _button(mode + "Mode")
	var status := _game.tr("game.on" if enabled else "game.off")
	return (
		_game.options.get(mode.to_lower()) == enabled
		and option.accessibility_name.contains(status)
		and option.get_theme_font_size("font_size") == 19
	)


func _swipe(id: String) -> void:
	var point := _button(id).get_global_rect().get_center()
	_touch(point, true)
	_drag(point + Vector2.UP * 20, Vector2.UP * 20)
	_touch(point, false)


func _exclusive(first: String, second: String) -> bool:
	var active := _button(first) as ActionButton
	var point := active.get_global_rect().get_center()
	var other := _button(second).get_global_rect().get_center()
	var extras := _button("HandMode").is_visible_in_tree()
	_touch(point, true)
	_touch(other, true, false, 1)
	_touch(other, false, false, 1)
	var held := active.is_held()
	_touch(point, false, true)
	var prefs := _game.options
	return (
		held
		and _page(extras)
		and prefs.large
		and prefs.reduced
		and not prefs.hand
		and not prefs.flour
		and not prefs.rewire
	)


func test_settings_track_window_resize(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _resize)


func _resize() -> bool:
	_game.set_language("ru")
	for id in ["Settings", "Large", "ExtrasTab"]:
		await _tap(id)
	for target: Vector2i in [Vector2i(430, 932), Vector2i(320, 640), Vector2i(360, 800)]:
		_viewport.size = target
		for i in 4:
			await _game.get_tree().process_frame
		var bounds := Rect2(Vector2.ZERO, Vector2(target))
		if not bounds.encloses(_game.get_node("SettingsView").get_global_rect()) or not _page(true):
			printerr("Incorrect settings extent after resize ", target, " ", _game.size)
			return false
	return true
