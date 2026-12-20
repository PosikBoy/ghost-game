extends "res://tests/functional/episode_case.gd"

var _layouts: Dictionary[String, Array] = {}


func test_pauses_in_kitchen(tree: SceneTree) -> bool:
	var muted := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var passed := await _at_all_sizes(tree, _wait, true)
	AudioServer.set_bus_mute(0, muted)
	return passed


func _wait() -> bool:
	_layouts.clear()
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	_game.advance(5000)
	var ok := await _pair("game.lamp_nudge", "lamp_nudge")
	await _tap("Flash")
	await _tap("Flash")
	_game.advance(5000)
	ok = await _pair("game.hold_hint", "hold_nudge") and ok
	_game.state.add_fear(10)
	_game.refresh()
	await _tap("BuyLamp")
	ok = await _pair("game.auto_line") and ok
	await _tap("Flash")
	ok = await _pair("game.extra_line", "extra") and ok
	_game.advance(3999)
	ok = await _pair("game.extra_line") and ok
	_game.advance(1)
	return await _pair("game.auto_line", "extra_return") and ok


func _pair(key: String, prefix := "") -> bool:
	var passed := true
	for locale in ["ru", "en"]:
		_game.set_language(locale)
		await _game.get_tree().process_frame
		await _game.get_tree().process_frame
		if not prefix.is_empty():
			passed = await Snapshot.check(_viewport, prefix + "_" + locale, true) and passed
		if not _line_fits(key):
			printerr("Incorrect or clipped line ", key, " in ", locale, " at ", _viewport.size)
			passed = false
		if _game.state.stage == GameState.AUTOMATED and not _stable_targets(locale):
			printerr("Targets moved during ", key, " in ", locale, " at ", _viewport.size)
			passed = false
	return passed


func _line_fits(key: String) -> bool:
	var line := _game.line
	var bubble := _game.speech.get_global_rect()
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	return (
		_game.size == bounds.size
		and line.is_visible_in_tree()
		and line.text == _game.tr(key)
		and bounds.encloses(bubble)
		and bubble.encloses(line.get_global_rect())
		and line.get_line_count() > 0
		and line.get_visible_line_count() >= line.get_line_count()
	)


func _stable_targets(locale: String) -> bool:
	var targets: Array[Rect2] = []
	for id in ["Lamp", "Flash", "Reply"]:
		var button := _button(id)
		if not button.is_visible_in_tree():
			return false
		targets.append(button.get_global_rect())
	if not targets[0].get_center().is_equal_approx(_lamp()):
		return false
	if not _layouts.has(locale):
		_layouts[locale] = targets
	if targets != _layouts[locale]:
		printerr("Initial ", _layouts[locale], " vs current ", targets)
		return false
	return true
