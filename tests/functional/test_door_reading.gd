extends "res://tests/functional/episode_case.gd"


func test_door_reply_timeout_language_and_reentry(tree: SceneTree) -> bool:
	return await _both_variants(tree, _read_reply)


func test_direct_purchase_without_knocking(tree: SceneTree) -> bool:
	return await _both_variants(tree, _buy_directly)


func _both_variants(tree: SceneTree, scenario: Callable) -> bool:
	for keep in [false, true]:
		for language in ["ru", "en"]:
			if not await _at_all_sizes(tree, scenario.bind(keep, language)):
				printerr("Door reading failed in ", language, ", keep reply = ", keep)
				return false
	return true


func _open_map(keep: bool, language: String) -> bool:
	_game.options.large = true
	_game.options.reduced = true
	_game.house.keep_reply_on_door = keep
	var state := _game.state
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.fear = 120
	_game.set_language(language)
	await _game.get_tree().process_frame
	await _tap("House")
	return state.income() == 1 and state.echo.is_empty() and _map_shows("house.knock", 120)


func _map_shows(action: String, balance: int) -> bool:
	var state := _game.state
	var door := _button("WorkshopDoor")
	var buy := _button("Unlock")
	var notice := _game.find_child("DoorNotice", true, false) as Label
	var status := "house.reply" if action == "game.semyon" else "shift.none"
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	for target: Button in [door, buy]:
		var area := target.get_global_rect()
		if (
			not target.is_visible_in_tree()
			or target.disabled
			or not bounds.encloses(area)
			or area.size.x < 48
			or area.size.y < 48
		):
			printerr("Unavailable door control: ", target.name, " ", area)
			return false
	if (
		state.room != "kitchen"
		or state.workshop_unlocked
		or state.fear != balance
		or not notice.is_visible_in_tree()
		or notice.text != _game.tr(status)
		or door.text.replace("\n", " ") != _game.tr("game.workshop") + " " + _game.tr(action)
		or buy.text != _game.tr("house.open_workshop")
		or _label("DoorPrice") != "120"
		or door.get_global_rect().grow(8).intersects(buy.get_global_rect())
	):
		printerr(
			"Unexpected map: ", door.text, " / ", notice.text, " / ", buy.text, " / ", state.fear
		)
		return false
	return true


func _targets() -> Array[Rect2]:
	return [_button("WorkshopDoor").get_global_rect(), _button("Unlock").get_global_rect()]


func _read_reply(keep: bool, language: String) -> bool:
	if not await _open_map(keep, language):
		return false
	var original := _targets()
	var before := _game.state.snapshot()
	await _tap("WorkshopDoor")
	if not _map_shows("game.semyon", 120) or _game.state.snapshot() != before:
		return false
	var action := "house.reply" if keep else "house.knock"
	_game.advance(3000)
	await _game.get_tree().process_frame
	if not _map_shows(action, 123) or _targets() != original:
		return false
	_game.advance(5000)
	before.fear = 128.0
	before.elapsed_ms += 8000
	if not _map_shows(action, 128) or _game.state.snapshot() != before:
		return false
	await _language("English" if language == "ru" else "Russian")
	if (
		_game.options.language != ("en" if language == "ru" else "ru")
		or not _map_shows(action, 128)
		or _game.state.snapshot() != before
	):
		return false
	return await _hold_across_timeout(action) and await _reenter_map()


func _reenter_map() -> bool:
	await _tap("KitchenDoor")
	if _game.house.visible:
		return false
	await _tap("House")
	return _map_shows("house.knock", 134)


func _hold_across_timeout(action: String) -> bool:
	var original := _targets()
	await _tap("WorkshopDoor")
	_game.advance(2999)
	if _label("DoorNotice") != _game.tr("house.reply") or _targets() != original:
		return false
	var point := original[0].get_center()
	_touch(point, true)
	if not (_button("WorkshopDoor") as ActionButton).is_held():
		return false
	_game.advance(1)
	await _game.get_tree().process_frame
	if not _map_shows(action, 131) or _targets() != original:
		return false
	_touch(point, false)
	await _game.get_tree().process_frame
	if not _map_shows("game.semyon", 131):
		return false
	_game.advance(3000)
	await _game.get_tree().process_frame
	return _map_shows(action, 134) and _targets() == original


func _buy_directly(keep: bool, language: String) -> bool:
	if not await _open_map(keep, language):
		return false
	await _tap("Unlock")
	var state := _game.state
	if (
		not state.workshop_unlocked
		or state.room != "workshop"
		or _game.house.visible
		or state.fear != 0
		or state.answering
		or not _button("Reply").is_visible_in_tree()
	):
		return false
	await _tap("Reply")
	return state.answering and state.fear == 0 and state.semyon.draft.is_empty()


func test_reading_scene_isolated_from_player_profile(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var mute := AudioServer.is_bus_mute(0)
	for fresh in [true, false]:
		var trial := preload("res://tests/playtests/door_reading.tscn").instantiate()
		trial.variant = "B" if fresh else "A"
		trial.language = "en" if fresh else "ru"
		trial.from_start = fresh
		tree.root.add_child(trial)
		var game := trial.get_node("Main") as Main
		var ready: bool = (
			game.house.keep_reply_on_door == fresh
			and game.state.solved == (not fresh)
			and game.state.fear == (0 if fresh else 120)
			and game.options.language == trial.language
			and game.options.large
			and game.options.reduced
			and AudioServer.is_bus_mute(0)
			and game.profile.is_empty()
			and game.session.saves == null
		)
		trial.free()
		TranslationServer.set_locale(original)
		if not ready or AudioServer.is_bus_mute(0) != mute:
			return false
	return true
