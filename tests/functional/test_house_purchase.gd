extends "res://tests/functional/episode_case.gd"


func test_unlock_needs_fresh_touch_on_price(tree: SceneTree) -> bool:
	for language in ["ru", "en"]:
		if not await _at_all_sizes(tree, _threshold.bind(language)):
			return false
	return true


func test_workshop_purchase_preserves_unread_note(tree: SceneTree) -> bool:
	for language in ["ru", "en"]:
		if not await _at_all_sizes(tree, _mail.bind(language)):
			return false
	return true


func _open(language: String, echo: bool) -> void:
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language(language)
	_game.state.add_fear(12)
	_game.refresh()
	await _game.get_tree().process_frame
	for id in ["BuyLamp", "Reply", "Light", "Knock", "Send"]:
		await _tap(id)
	if echo:
		for id in ["Shift", "Assign", "Done"]:
			await _tap(id)
	await _tap("House")


func _threshold(language: String) -> bool:
	await _open(language, false)
	_game.advance(119000)
	await _game.get_tree().process_frame
	if _game.state.fear != 119 or not _offer(true):
		return false
	var original := _price().get_global_rect()
	var point := original.get_center()
	_touch(point, true)
	_game.advance(1000)
	await _game.get_tree().process_frame
	_touch(point, false)
	if _game.state.fear != 120 or _game.state.workshop_unlocked or not _offer(false):
		return false
	if original != _price().get_global_rect() or not await _cancel_actions(language):
		return false
	return await _buy_at_price(0)


func _price() -> Label:
	return _button("Unlock").find_child("DoorPrice", true, false) as Label


func _offer(waiting: bool) -> bool:
	var buy := _button("Unlock")
	var price := _price()
	var eta := buy.find_child("DoorTime", true, false) as Label
	var rect := buy.get_global_rect()
	if (
		not buy.is_visible_in_tree()
		or buy.disabled != waiting
		or buy.text != _game.tr("house.open_workshop")
		or not price.is_visible_in_tree()
		or not price.text.contains("120")
		or not rect.encloses(price.get_global_rect())
		or eta.is_visible_in_tree() != waiting
		or not _button("WorkshopDoor").text.contains(_game.tr("house.knock"))
	):
		printerr("Unexpected workshop offer: ", buy.text, " / ", price.text, " / ", eta.text)
		return false
	if (
		waiting
		and (
			not eta.text.contains(GameText.eta(_game.state, 120))
			or not rect.encloses(eta.get_global_rect())
			or eta.get_global_rect().intersects(price.get_global_rect())
		)
	):
		printerr("Invalid wait label: ", eta.text, " at ", eta.get_global_rect())
		return false
	return _fits()


func _fits() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	for id in ["WorkshopDoor", "KitchenDoor", "Unlock"]:
		var control := _button(id)
		var rect := control.get_global_rect()
		if (
			not control.is_visible_in_tree()
			or not bounds.encloses(rect)
			or rect.size.x < 48
			or rect.size.y < 48
		):
			printerr("Unreachable ", id, " at ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr("Insufficient clearance: ", rect, " / ", other)
				return false
		areas.append(rect)
	return true


func _cancel_actions(language: String) -> bool:
	var before := _game.state.snapshot()
	var point := _price().get_global_rect().get_center()
	_touch(point, true)
	_drag(point + Vector2.UP * 20, Vector2.UP * 20)
	_touch(point, false)
	_touch(point, true)
	_touch(point, false, true)
	_touch(point, true)
	if not (_button("Unlock") as ActionButton).is_held():
		return false
	_game.set_language("en" if language == "ru" else "ru")
	_touch(point, false)
	await _game.get_tree().process_frame
	return (
		TranslationServer.get_locale() != language
		and _game.state.snapshot() == before
		and _offer(false)
	)


func _buy_at_price(remainder: int) -> bool:
	var state := _game.state
	var point := _price().get_global_rect().get_center()
	_touch(point, true)
	if state.workshop_unlocked or state.fear != 120 + remainder:
		return false
	_touch(point, false)
	await _game.get_tree().process_frame
	if not state.workshop_unlocked or state.room != "workshop" or state.fear != remainder:
		return false
	for id in ["House", "KitchenDoor", "House"]:
		await _tap(id)
	if (
		_button("Unlock").is_visible_in_tree()
		or _button("WorkshopDoor").text.contains(_game.tr("house.knock"))
		or state.room != "kitchen"
	):
		return false
	await _tap("WorkshopDoor")
	return state.room == "workshop" and state.fear == remainder and not _game.house.visible


func _mail(language: String) -> bool:
	await _open(language, true)
	_game.advance(900000)
	await _game.get_tree().process_frame
	var state := _game.state
	if state.fear != 1350 or not state.letter or state.letter_read or not _offer(false):
		return false
	var delivered := state.letter_at_ms
	if not await _buy_at_price(1230):
		return false
	return (
		state.echo == "kitchen"
		and state.echo_ms == 900000
		and state.letter
		and not state.letter_read
		and state.letter_at_ms == delivered
	)


func test_purchase_cannot_overlap_header(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _header)


func _header() -> bool:
	await _open("ru", false)
	_game.advance(120000)
	await _game.get_tree().process_frame
	for other in ["Journal", "Settings"]:
		if not _first_contact("Unlock", other) or not _first_contact(other, "Unlock"):
			printerr("Simultaneous touches on ", other, " and Unlock")
			return false
	return await _buy_at_price(0)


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
	return held and _game.house.is_visible_in_tree() and _game.state.snapshot() == initial
