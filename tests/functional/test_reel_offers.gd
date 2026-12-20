extends "res://tests/functional/episode_case.gd"


func test_kitchen_entry_and_price_threshold(tree: SceneTree) -> bool:
	return await _muted_countdown(tree, _threshold)


func test_only_first_contact_can_purchase_a_reel(tree: SceneTree) -> bool:
	for language in ["ru", "en"]:
		if not await _at_all_sizes(tree, _contacts.bind(language)):
			return false
	return true


func test_last_reel_needs_a_fresh_touch(tree: SceneTree) -> bool:
	return await _muted_countdown(tree, _last_reel)


func _muted_countdown(tree: SceneTree, scenario: Callable) -> bool:
	var muted := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var ok := true
	for language in ["ru", "en"]:
		ok = await _at_all_sizes(tree, scenario.bind(language)) and ok
	AudioServer.set_bus_mute(0, muted)
	return ok


func _kitchen(language: String, fear: int, echo: String, radio := true) -> void:
	var state := _game.state
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	state.radio = radio
	state.add_fear(fear)
	if not echo.is_empty():
		state.assign_echo(echo)
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language(language)
	await _game.get_tree().process_frame


func _fits(ids: Array[String]) -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	for id in ids:
		var button := _button(id)
		var rect := button.get_global_rect()
		if (
			not button.is_visible_in_tree()
			or not bounds.encloses(rect)
			or rect.size.x < 48
			or rect.size.y < 48
		):
			printerr(id, " unreachable at ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr(id, " too close: ", rect, " / ", other)
				return false
		areas.append(rect)
	return true


func _offer(room: String, current: float, after: float) -> bool:
	var row := _button("Reel" + room.capitalize())
	var name_label := row.find_child("Room", true, false) as Label
	var item := row.find_child("Item", true, false) as Label
	var price := row.find_child("Price", true, false) as Label
	var forecast := row.find_child("Forecast", true, false) as Label
	for field: Label in [name_label, item, price, forecast]:
		if (
			not field.is_visible_in_tree()
			or not row.get_global_rect().encloses(field.get_global_rect())
		):
			printerr(room, " missing or overflowing label ", field.name)
			return false
	return (
		name_label.text.contains(_game.tr("game." + room))
		and name_label.text.contains("0/5")
		and item.text == _game.tr("reel.%s.1" % room)
		and price.text == "360"
		and forecast.text == GameText.rate(current) + " → " + GameText.rate(after)
	)


func _wait(room: String, cost: int, clock: String) -> bool:
	var row := _button("Reel" + room.capitalize())
	var price := row.find_child("Price", true, false) as Label
	var wait := row.find_child("Wait", true, false) as Label
	var waiting := not clock.is_empty()
	var spoken: String = _game.tr("house.wait") % GameText.eta(_game.state, cost)
	if (
		not row.is_visible_in_tree()
		or row.disabled != waiting
		or not price.is_visible_in_tree()
		or price.text != GameText.balance(cost)
		or not row.accessibility_name.contains(_game.tr("game.fear") + " " + str(cost))
		or wait.is_visible_in_tree() != waiting
		or (waiting and (wait.text != clock or not row.accessibility_name.contains(spoken)))
		or (not waiting and row.accessibility_name.contains(_game.tr("house.wait") % ""))
		or (waiting and not row.get_global_rect().encloses(wait.get_global_rect()))
	):
		printerr(
			"Reel wait: ",
			[room, cost, clock],
			" got ",
			[price.text, wait.text, row.accessibility_name]
		)
		return false
	return true


func _radio_countdown(language: String) -> bool:
	await _kitchen(language, 0, "", false)
	await _tap("Reels")
	if not _wait("workshop", 160, "2:40"):
		return false
	_game.advance(160000)
	if not _wait("workshop", 160, ""):
		return false
	await _tap("ReelWorkshop")
	if not _game.state.radio or _game.state.fear != 0 or not _wait("workshop", 360, "1:12"):
		return false
	_game.advance(71800)
	return _game.state.fear == 359 and _wait("kitchen", 360, "0:01")


func _threshold(language: String) -> bool:
	if not await _radio_countdown(language):
		return false
	var state := _game.state
	var row := _button("ReelKitchen")
	if not row.disabled or not _button("ReelWorkshop").disabled or not _offer("kitchen", 5, 7):
		return false
	var price := row.find_child("Price", true, false) as Label
	var point := price.get_global_rect().get_center()
	_touch(point, true)
	_game.advance(200)
	await _game.get_tree().process_frame
	_touch(point, false)
	if not _wait("kitchen", 360, "") or state.fear != 360 or state.reels.level("kitchen") != 0:
		return false
	var before := state.snapshot()
	await _tap("CloseReels")
	if _button("Reels").text != _game.tr("reel.title") or not _fits(["Reels", "Tea"]):
		return false
	await _tap("Reels")
	if state.snapshot() != before or not _fits(["ReelKitchen", "ReelWorkshop", "CloseReels"]):
		return false
	point = price.get_global_rect().get_center()
	_touch(point, true)
	_touch(point, false)
	await _game.get_tree().process_frame
	return (
		state.fear == 0
		and state.income() == 7
		and state.reels.level("kitchen") == 1
		and _fits(["ReelKitchen", "HearKitchen", "ReelWorkshop", "CloseReels"])
		and await _echo_countdown(language)
	)


func _echo_countdown(language: String) -> bool:
	var state := _game.state
	if not _wait("kitchen", 1440, "3:26") or not _wait("workshop", 360, "0:52"):
		return false
	var before := state.snapshot()
	await _tap("HearKitchen")
	await _language("English" if language == "ru" else "Russian")
	if (
		TranslationServer.get_locale() == language
		or state.snapshot() != before
		or not _wait("kitchen", 1440, "3:26")
	):
		return false
	for id in ["CloseReels", "Shift", "Assign", "Done", "Reels"]:
		await _tap(id)
	if state.income() != 8.5 or not _wait("workshop", 360, "0:43"):
		return false
	# At 11.5 the ETA changes while the visible wallet still reads 11.
	_game.advance(1352)
	if state.fear != 11.492 or not _wait("workshop", 360, "0:42"):
		return false
	_game.advance(1)
	if state.fear != 11.5005 or not _wait("workshop", 360, "0:41"):
		return false
	_game.time_source = func() -> int: return 100000
	_game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_game.time_source = func() -> int: return 105000
	_game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	return (
		state.fear == 54.0005
		and state.echo_ms == 6353
		and _wait("kitchen", 1440, "2:44")
		and _wait("workshop", 360, "0:36")
	)


func _last_reel(language: String) -> bool:
	await _kitchen(language, 35999, "workshop")
	var state := _game.state
	for i in 4:
		state.reels.install("kitchen")
	state.reels.install("workshop")
	_game.refresh()
	await _tap("Reels")
	if state.income() != 40 or not _wait("kitchen", 36000, "0:01"):
		return false
	var row := _button("ReelKitchen")
	var wait := row.find_child("Wait", true, false) as Label
	var area := row.get_global_rect()
	var point := wait.get_global_rect().get_center()
	_touch(point, true)
	_game.advance(25)
	await _viewport.get_tree().process_frame
	var other := _button("ReelWorkshop").get_global_rect().get_center()
	_touch(other, true, false, 1)
	_touch(other, false, false, 1)
	_touch(point, false)
	if (
		state.fear != 36000
		or state.reels.level("kitchen") != 4
		or state.reels.level("workshop") != 1
		or row.get_global_rect() != area
		or not _wait("kitchen", 36000, "")
	):
		return false
	_touch(point, true)
	_touch(point, false, true)
	if state.fear != 36000:
		return false
	await _tap("ReelKitchen")
	return (
		state.fear == 0
		and state.income() == 72
		and state.reels.level("kitchen") == 5
		and not wait.is_visible_in_tree()
		and not row.disabled
	)


func _contacts(language: String) -> bool:
	await _kitchen(language, 1800, "workshop")
	await _tap("Reels")
	var state := _game.state
	if not _offer("kitchen", 7, 9) or not _offer("workshop", 7, 10):
		return false
	var first := _button("ReelKitchen").get_global_rect().get_center()
	var second := _button("ReelWorkshop").get_global_rect().get_center()
	_touch(first, true)
	_touch(second, true, false, 1)
	_touch(second, false, false, 1)
	if state.fear != 1800 or state.reels.level("workshop") != 0:
		return false
	_touch(first, false)
	await _game.get_tree().process_frame
	if state.fear != 1440 or state.reels.level("kitchen") != 1 or state.income() != 9:
		return false
	# A touch started during the repeat lock must not buy the next reel on release.
	first = _button("ReelKitchen").get_global_rect().get_center()
	_touch(first, true)
	_game.advance(500)
	_touch(first, false)
	if state.fear != 1444.5 or state.reels.level("kitchen") != 1 or state.radio_ms != 500:
		return false
	await _tap("ReelKitchen")
	return (
		state.fear == 4.5
		and state.income() == 13
		and state.echo == "workshop"
		and state.radio_ms == 500
		and state.reels.level("kitchen") == 2
		and state.reels.level("workshop") == 0
		and _label("ReelTitle").contains(_game.tr("reel.kitchen.2"))
	)


func test_reel_purchase_cannot_overlap_header(tree: SceneTree) -> bool:
	for language in ["ru", "en"]:
		if not await _at_all_sizes(tree, _header.bind(language)):
			return false
	return true


func _header(language: String) -> bool:
	await _kitchen(language, 360, "")
	await _tap("Reels")
	for other in ["Settings", "Journal"]:
		for offer in ["ReelKitchen", "ReelWorkshop"]:
			if not _first_contact(other, offer) or not _first_contact(offer, other):
				printerr("Simultaneous touches on ", other, " and ", offer)
				return false
	await _tap("ReelWorkshop")
	return _game.state.fear == 0 and _game.state.reels.level("workshop") == 1


func _first_contact(first: String, second: String) -> bool:
	var active := _button(first) as ActionButton
	var origin := active.get_global_rect().get_center()
	var next := _button(second).get_global_rect().get_center()
	var initial := _game.state.snapshot()
	_touch(origin, true)
	_touch(next, true, false, 1)
	_touch(next, false, false, 1)
	var held := active.is_held()
	_touch(origin, false, true)
	return held and _button("CloseReels").is_visible_in_tree() and _game.state.snapshot() == initial
