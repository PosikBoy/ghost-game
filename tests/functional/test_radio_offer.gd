extends "res://tests/functional/episode_case.gd"


func test_radio_price_requires_new_tap(tree: SceneTree) -> bool:
	for language in ["ru", "en"]:
		if not await _at_all_sizes(tree, _threshold.bind(language)):
			return false
	return true


func test_late_radio_purchase_preserves_clue_and_letter(tree: SceneTree) -> bool:
	for language in ["ru", "en"]:
		if not await _at_all_sizes(tree, _late_purchase.bind(language)):
			return false
	return true


func _visit(language: String) -> bool:
	_game.options.large = true
	_game.options.reduced = true
	_game.state.add_fear(12)
	_game.set_language(language)
	await _game.get_tree().process_frame
	for id in ["BuyLamp", "Reply", "Light", "Knock", "Send", "House"]:
		await _tap(id)
	_game.advance(120000)
	await _game.get_tree().process_frame
	await _tap("Unlock")
	var state := _game.state
	return (
		state.room == "workshop"
		and state.fear == 0
		and state.echo.is_empty()
		and state.income() == 1
		and not state.radio
		and _button("Reply").text == _game.tr("radio.reply_free")
		and not _button("Reply").disabled
		and _offer(4, true)
	)


func _price() -> Label:
	return _button("BuyRadio").find_child("AutoRepeatPrice", true, false) as Label


func _offer(gain: int, waiting: bool) -> bool:
	var buy := _button("BuyRadio")
	var eta := buy.find_child("AutoRepeatTime", true, false) as Label
	var price := _price()
	var rect := buy.get_global_rect()
	if (
		buy.disabled != waiting
		or not buy.text.contains(_game.tr("radio.buy"))
		or not buy.text.contains(GameText.rate(gain))
		or not buy.accessibility_name.contains(buy.text)
		or not buy.accessibility_name.contains(_game.tr("game.fear") + " 160")
		or not price.is_visible_in_tree()
		or not price.text.contains("160")
		or not rect.encloses(price.get_global_rect())
		or eta.is_visible_in_tree() != waiting
	):
		printerr("Unexpected auto-repeat offer: ", buy.text, " / ", price.text, " / ", eta.text)
		return false
	if (
		waiting
		and (
			not eta.text.contains(GameText.eta(_game.state, 160))
			or not rect.encloses(eta.get_global_rect())
			or eta.get_global_rect().intersects(price.get_global_rect())
		)
	):
		printerr("Unexpected wait label: ", eta.text, " at ", eta.get_global_rect())
		return false
	return _targets_fit()


func _targets_fit() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	var ids := ["BuyRadio", "Flash", "Reply"]
	if _game.state.radio_solved:
		ids.append_array(["Shift", "Inspect"])
	for id in ids:
		var button := _button(id)
		var rect := button.get_global_rect()
		if (
			not button.is_visible_in_tree()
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


func _threshold(language: String) -> bool:
	if not await _visit(language):
		return false
	_game.advance(159000)
	await _game.get_tree().process_frame
	if _game.state.fear != 159 or not _offer(4, true):
		return false
	var original := _price().get_global_rect()
	_touch(original.get_center(), true)
	_game.advance(1000)
	await _game.get_tree().process_frame
	_touch(original.get_center(), false)
	if _game.state.fear != 160 or _game.state.radio or not _offer(4, false):
		return false
	if original != _price().get_global_rect() or not await _interrupt(language):
		return false
	if not await _purchase(5):
		return false
	await _tap("Reply")
	return (
		_game.state.answering
		and _game.state.semyon.draft.is_empty()
		and _empty_slots()
		and _game.state.fear == 0
		and not _game.state.radio_solved
	)


func _interrupt(language: String) -> bool:
	var before := _game.state.snapshot()
	var point := _price().get_global_rect().get_center()
	_touch(point, true)
	_drag(point + Vector2.UP * 20, Vector2.UP * 20)
	_touch(point, false)
	_touch(point, true)
	_touch(point, false, true)
	_touch(point, true)
	if not (_button("BuyRadio") as ActionButton).is_held():
		return false
	_game.set_language("en" if language == "ru" else "ru")
	_touch(point, false)
	await _game.get_tree().process_frame
	return (
		TranslationServer.get_locale() != language
		and _game.state.snapshot() == before
		and _button("Reply").text == _game.tr("radio.reply_free")
		and _offer(4, false)
	)


func _purchase(rate: int) -> bool:
	var state := _game.state
	var expected := state.snapshot()
	var point := _price().get_global_rect().get_center()
	_touch(point, true)
	if state.snapshot() != expected:
		return false
	_touch(point, false)
	await _game.get_tree().process_frame
	expected["fear"] = float(expected["fear"]) - 160
	expected["radio"] = true
	return (
		state.snapshot() == expected
		and not _button("BuyRadio").is_visible_in_tree()
		and state.income() == rate
		and _label("Rate") == GameText.rate(rate)
	)


func _late_purchase(language: String) -> bool:
	if not await _visit(language):
		return false
	for id in ["Reply", "Knock", "Radio", "Send", "Shift", "Assign", "Done"]:
		await _tap(id)
	var state := _game.state
	var clue := _label("Hint")
	if not state.radio_solved or not clue.contains("03:17") or state.echo != "workshop":
		return false
	if state.income() != 1 or not _offer(6, true):
		return false
	_game.advance(900000)
	await _game.get_tree().process_frame
	if (
		state.fear != 900
		or not state.radio_letter
		or state.radio_letter_read
		or not _offer(6, false)
	):
		return false
	if not await _purchase(7) or _label("Hint") != clue:
		return false
	var bought := state.snapshot()
	for id in ["House", "KitchenDoor", "House", "WorkshopDoor"]:
		await _tap(id)
	return (
		state.snapshot() == bought
		and state.fear == 740
		and state.income() == 7
		and _label("Hint") == clue
		and not _button("BuyRadio").is_visible_in_tree()
	)


func test_second_finger_cannot_buy_or_interrupt_radio(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _contacts)


func test_drag_blocks_radio_purchase_until_release(tree: SceneTree) -> bool:
	for locale in ["ru", "en"]:
		if not await _at_all_sizes(tree, _radio_drag.bind(locale)):
			return false
	return true


func test_second_finger_cannot_buy_radio_at_price_threshold(tree: SceneTree) -> bool:
	for locale in ["ru", "en"]:
		if not await _at_all_sizes(tree, _radio_threshold.bind(locale)):
			return false
	return true


func _radio_drag(locale: String) -> bool:
	if not await _visit(locale):
		return false
	_game.advance(160000)
	await _viewport.get_tree().process_frame
	for id in ["BuyRadio", "Reply"]:
		var source := _button(id) as ActionButton
		var first := source.get_global_rect().get_center()
		_touch(first, true)
		if not source.is_held():
			return false
		var delta := Vector2.UP * 24
		_drag(first + delta, delta)
		if source.is_held() or not await _try_radio_with_second_finger(first + delta):
			printerr("Unexpected radio action after dragging ", id)
			return false
	return await _purchase(5)


func _radio_threshold(locale: String) -> bool:
	if not await _visit(locale):
		return false
	_game.advance(159000)
	await _viewport.get_tree().process_frame
	if _game.state.fear != 159 or not _offer(4, true):
		return false
	var first := _price().get_global_rect().get_center()
	_touch(first, true)
	_game.advance(1000)
	await _viewport.get_tree().process_frame
	return await _try_radio_with_second_finger(first) and await _purchase(5)


func _try_radio_with_second_finger(first: Vector2) -> bool:
	var before := _game.state.snapshot()
	if before.fear != 160 or before.radio or not _offer(4, false):
		return false
	var second := _button("BuyRadio").get_global_rect().get_center()
	_touch(second, true, false, 1)
	_touch(second, false, false, 1)
	_touch(first, false)
	await _viewport.get_tree().process_frame
	if _game.state.snapshot() != before:
		printerr("Second tap: fear=", _game.state.fear, ", radio=", _game.state.radio)
		return false
	return _offer(4, false)


func _contacts() -> bool:
	if not await _visit("ru"):
		return false
	_game.advance(160000)
	await _game.get_tree().process_frame
	for other in ["Flash", "WorkshopPipe", "Receiver", "Reply"]:
		if not _hold_then_tap(other, "BuyRadio") or not _hold_then_tap("BuyRadio", other):
			return false
	return await _purchase(5)


func _hold_then_tap(first: String, second: String) -> bool:
	var held := _button(first) as ActionButton
	var origin := held.get_global_rect().get_center()
	var next := _button(second).get_global_rect().get_center()
	_touch(origin, true)
	var before := _game.state.snapshot()
	_touch(next, true, false, 1)
	_touch(next, false, false, 1)
	var ok := held.is_held() and _game.state.snapshot() == before and not _game.state.answering
	_touch(origin, false, true)
	if not ok:
		printerr("Second finger conflict: ", first, " then ", second)
	return ok
