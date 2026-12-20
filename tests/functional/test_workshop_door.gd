extends "res://tests/functional/episode_case.gd"


func test_free_knock_and_translated_reply(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _knock)


func test_door_does_not_buy_when_price_is_reached(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _unlock)


func test_second_finger_cannot_buy_while_knocking(tree: SceneTree) -> bool:
	for language in ["ru", "en"]:
		if not await _at_all_sizes(tree, _two_fingers.bind(language)):
			printerr("Simultaneous door and unlock touches failed in ", language)
			return false
	return true


func _two_fingers(language: String) -> bool:
	if not await _visit(language):
		return false
	var state := _game.state
	_game.advance(120000)
	await _game.get_tree().process_frame
	var door := _button("WorkshopDoor") as ActionButton
	var buy := _button("Unlock")
	if state.fear != 120 or buy.disabled or not _targets_fit():
		return false
	var knock := door.get_global_rect().get_center()
	var purchase := buy.get_global_rect().get_center()
	_touch(knock, true)
	if not door.is_held():
		return false
	_touch(purchase, true, false, 1)
	_touch(purchase, false, false, 1)
	var untouched := state.fear == 120 and not state.workshop_unlocked and _game.house.visible
	_touch(knock, false)
	await _game.get_tree().process_frame
	if not untouched or state.fear != 120 or state.workshop_unlocked or state.room != "kitchen":
		printerr("Second finger bought the workshop: ", state.snapshot())
		return false
	if (
		not buy.is_visible_in_tree()
		or buy.disabled
		or _label("DoorNotice") != _game.tr("house.reply")
	):
		return false
	return _buy_with_second_touch(purchase)


func _buy_with_second_touch(purchase: Vector2) -> bool:
	var state := _game.state
	var kitchen := _button("KitchenDoor").get_global_rect().get_center()
	_touch(purchase, true)
	_touch(kitchen, true, false, 1)
	_touch(kitchen, false, false, 1)
	if not _game.house.visible or state.fear != 120:
		return false
	_touch(purchase, false)
	return state.workshop_unlocked and state.room == "workshop" and state.fear == 0


func _visit(language: String) -> bool:
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language(language)
	_game.state.add_fear(12)
	_game.refresh()
	await _game.get_tree().process_frame
	for action in ["BuyLamp", "Reply", "Light", "Knock", "Send", "House"]:
		await _tap(action)
	return (
		_game.state.solved
		and _game.state.fear == 0
		and not _button("WorkshopDoor").disabled
		and _button("WorkshopDoor").text.contains(_game.tr("house.knock"))
		and _button("Unlock").disabled
		and _targets_fit()
	)


func _targets_fit() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	for id in ["KitchenDoor", "WorkshopDoor", "Unlock"]:
		var button := _button(id)
		var rect := button.get_global_rect()
		if (
			not button.is_visible_in_tree()
			or not bounds.encloses(rect)
			or rect.size.x < 48
			or rect.size.y < 48
		):
			printerr(id, " unreachable or too small: ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr(id, " too close: ", rect, other)
				return false
		areas.append(rect)
	return true


func _knock() -> bool:
	if not await _visit("ru"):
		return false
	var previous := _label("DoorNotice")
	var before := _game.state.snapshot()
	var point := _button("WorkshopDoor").get_global_rect().get_center()
	if not _cancelled_knocks(point) or _game.state.snapshot() != before:
		return false
	_touch(point, true)
	if _label("DoorNotice") != previous:
		return false
	_touch(point, false)
	var russian := _label("DoorNotice")
	if (
		russian != _game.tr("house.reply")
		or russian == previous
		or _game.state.snapshot() != before
	):
		return false
	await _language("English")
	if (
		russian == _label("DoorNotice")
		or _label("DoorNotice") != _game.tr("house.reply")
		or not _button("WorkshopDoor").text.contains(_game.tr("game.semyon"))
		or _game.state.snapshot() != before
		or not _targets_fit()
	):
		return false
	return await _timeout_and_exit()


func _timeout_and_exit() -> bool:
	_game.advance(2999)
	if _label("DoorNotice") != _game.tr("house.reply"):
		return false
	_game.advance(1)
	var previous := _label("DoorNotice")
	if previous != _game.tr("shift.none") or _game.state.fear != 3:
		return false
	await _tap("WorkshopDoor")
	if _label("DoorNotice") != _game.tr("house.reply"):
		return false
	await _tap("KitchenDoor")
	if _game.house.visible:
		return false
	await _tap("House")
	return _game.house.visible and _label("DoorNotice") == previous and _game.state.fear == 3


func _unlock() -> bool:
	if not await _visit("en"):
		return false
	var state := _game.state
	_game.advance(119000)
	await _game.get_tree().process_frame
	var point := _button("WorkshopDoor").get_global_rect().get_center()
	_touch(point, true)
	_game.advance(1000)
	if _label("DoorNotice") == _game.tr("house.reply") or _button("Unlock").disabled:
		return false
	_touch(point, false)
	if (
		state.workshop_unlocked
		or state.fear != 120
		or _label("DoorNotice") != _game.tr("house.reply")
	):
		return false
	await _game.get_tree().process_frame
	await _tap("Unlock")
	if not state.workshop_unlocked or state.room != "workshop" or state.fear != 0:
		return false
	await _tap("House")
	if _button("Unlock").is_visible_in_tree() or _label("DoorNotice") == _game.tr("house.reply"):
		return false
	await _tap("KitchenDoor")
	await _tap("House")
	await _tap("WorkshopDoor")
	return state.room == "workshop" and state.fear == 0 and not _game.house.visible


func test_door_reply_preserves_echo_and_pauses_in_menu(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _echo)


func _echo() -> bool:
	if not await _visit("ru"):
		return false
	_game.state.assign_echo("kitchen")
	_game.advance(1000)
	var original := _game.state.snapshot()
	var notice := _label("DoorNotice")
	await _tap("WorkshopDoor")
	if original != _game.state.snapshot() or _label("DoorNotice") != _game.tr("house.reply"):
		return false
	await _tap("Settings")
	_game.advance(4000)
	await _tap("Back")
	if _label("DoorNotice") != _game.tr("house.reply"):
		return false
	_game.advance(3000)
	return (
		_game.state.echo == "kitchen"
		and _game.state.echo_ms == 8000
		and _label("DoorNotice") == notice
	)


func _cancelled_knocks(point: Vector2) -> bool:
	var previous := _label("DoorNotice")
	_touch(point, true)
	_touch(point, false, true)
	if _label("DoorNotice") != previous:
		return false
	_touch(point, true)
	_drag(point + Vector2.UP * 18, Vector2.UP * 18)
	_touch(point, false)
	return _label("DoorNotice") == previous
