extends "res://tests/playtests/break_case.gd"


func test_two_decisions_across_both_break_lengths(tree: SceneTree) -> bool:
	var muted := AudioServer.is_bus_mute(0)
	var original := TranslationServer.get_locale()
	var ok := await each_size(tree, _compare)
	return ok and AudioServer.is_bus_mute(0) == muted and TranslationServer.get_locale() == original


func _compare() -> bool:
	for variant in [false, true]:
		for long_pause in [false, true]:
			for needle in [false, true]:
				await launch(variant, long_pause)
				if not _start(variant) or not await _return(needle, long_pause):
					printerr(
						"Break before return B=", variant, " long=", long_pause, " needle=", needle
					)
					return false
				if not await _finish(needle, long_pause):
					printerr(
						"Break after return B=", variant, " long=", long_pause, " needle=", needle
					)
					return false
	return true


func _start(variant_b: bool) -> bool:
	var state := _game.state
	var cup := _button("ReelKitchen")
	var name_before := cup.accessibility_name
	trial._present()
	trial._present()
	return (
		fits()
		and _game.profile.is_empty()
		and _game.session.saves == null
		and _game.options.large
		and _game.options.reduced
		and AudioServer.is_bus_mute(0)
		and state.kitchen_base() == 11
		and state.workshop_base() == 4
		and state.income() == 20.5
		and state.fear == 1440
		and state.echo_ms == 0
		and _label("BreakPayback") == (_game.tr("break.payback") if variant_b else "")
		and _offer("Workshop", 360, 22.5)
		and _offer("Kitchen", 4800, 32.5)
		and cup.disabled
		and not _button("ReelWorkshop").disabled
		and cup.accessibility_name == name_before
	)


func _offer(room: String, cost: int, forecast: float) -> bool:
	var button := _button("Reel" + room)
	var price := button.get_node("Price") as Label
	var rates := button.get_node("Forecast") as Label
	return (
		price.text == str(cost)
		and (
			rates.text.replace("\n", " ")
			== GameText.rate(_game.state.income()) + " → " + GameText.rate(forecast)
		)
	)


func _return(needle: bool, long_pause: bool) -> bool:
	var state := _game.state
	if needle:
		await tap("ReelWorkshop")
		if state.fear != 1080 or state.income() != 22.5 or trial._payback.visible:
			return false
	var choice := state.snapshot()
	await _language("English" if language == "ru" else "Russian")
	await settle()
	if not fits() or state.snapshot() != choice:
		return false
	await _language("Russian" if language == "ru" else "English")
	await settle()
	if not needle:
		await tap("CloseReels")
		if state.snapshot() != choice or not fits():
			return false
	await tap("Break" if needle else "RoomBreak")
	var expected := (5580.0 if needle else 5540.0) if long_pause else (4792.5 if needle else 4822.5)
	var pause := 200000 if long_pause else 165000
	if size.x == 320 and language == "ru":
		print("R45 t=", pause, "ms needle=", needle, " fear=", state.fear, " rate=", state.income())
	return (
		fits()
		and trial.returned
		and trial.first_return == state.snapshot()
		and state.fear == expected
		and state.elapsed_ms == pause
		and state.echo_ms == pause
		and state.echo == "kitchen"
		and not state.letter
		and not state.radio_letter
		and state.reels.level("kitchen") == 2
		and state.reels.level("workshop") == int(needle)
		and _button("ReelKitchen").disabled == (needle and not long_pause)
		and not _button("Break").is_visible_in_tree()
	)


func _finish(needle: bool, long_pause: bool) -> bool:
	var state := _game.state
	if needle and not long_pause and not await _threshold():
		return false
	if not needle and long_pause:
		await tap("ReelWorkshop")
		await tap("ReelKitchen")
		if state.reels.level("kitchen") != 2 or state.fear != 5180:
			return false
		trial.advance(500)
	if not _offer("Kitchen", 4800, 34.5 if needle or long_pause else 32.5):
		return false
	await tap("ReelKitchen")
	var balance := (780.0 if needle else 380.0) if long_pause else (0.015 if needle else 22.5)
	if state.fear != balance or state.reels.level("kitchen") != 3 or state.room != "kitchen":
		return false
	if long_pause and (not _button("ReelWorkshop").disabled or not _offer("Workshop", 1440, 38.5)):
		return false
	return await _visit()


func _threshold() -> bool:
	var cup := _button("ReelKitchen")
	if not cup_title().contains(GameText.number(7.5)) or trial.waiting_ms != 334:
		return false
	var position := cup.get_global_rect().get_center()
	_touch(position, true)
	trial.advance(333)
	if not cup.disabled:
		return false
	trial.advance(1)
	_touch(position, false)
	await settle()
	return (
		not cup.disabled
		and cup_title().contains(_game.tr("break.buy"))
		and _game.state.fear == 4800.015
		and _game.state.reels.level("kitchen") == 2
		and trial.first_return.fear == 4792.5
	)


func _visit() -> bool:
	var before := _game.state.snapshot()
	await tap("CloseReels")
	if _game.state.snapshot() != before or not fits() or not trial._deck.art.is_visible_in_tree():
		return false
	await tap("BreakVisit")
	if _game.state.room != "workshop" or _game.state.fear != before.fear:
		return false
	await tap("BreakVisit")
	await tap("BreakShelf")
	return fits() and _game.state.snapshot() == before and not _game.state.letter


func test_cancel_and_focus_do_not_restore_game_controls(tree: SceneTree) -> bool:
	return await each_size(tree, _cancel_and_focus)


func _cancel_and_focus() -> bool:
	for variant in [false, true]:
		await launch(variant, false)
		await tap("ReelWorkshop")
		var before := _game.state.snapshot()
		await _key(KEY_F3)
		if not _isolated(true):
			return false
		await tap("Settings")
		if OS.is_debug_build() and _button("Debug").is_visible_in_tree():
			return false
		await _key(KEY_ESCAPE)
		var shelf_ok := _isolated(true)
		await _key(KEY_ESCAPE)
		var room_ok := _isolated(false)
		await tap("Settings")
		await _key(KEY_ESCAPE)
		var settings_ok := _isolated(false)
		_game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		_game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		_game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		_game.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		await settle()
		if not shelf_ok or not room_ok or not settings_ok or not _isolated(false):
			printerr(
				"Break Esc settings on shelf=",
				shelf_ok,
				" shelf=",
				room_ok,
				" settings in room=",
				settings_ok,
				" focus=",
				_isolated(false)
			)
			return false
		await tap("BreakShelf")
		if not _isolated(true) or _game.state.snapshot() != before or trial.returned:
			return false
	return true


func _key(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = pressed
		_viewport.push_input(event, true)
	await settle()


func _isolated(shelf: bool) -> bool:
	return (
		not _game._settings_open
		and _game._night.active() == shelf
		and not _game.panel.visible
		and not _game._mail.visible
		and not _game._shop.visible
		and not _game.game.get_node("Location").visible
		and _game._night._shield.is_visible_in_tree()
		and fits()
	)
