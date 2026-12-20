extends "res://tests/functional/episode_case.gd"


func test_two_channels_on_the_same_shelf(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _buy)


func test_language_change_cancels_reel_purchase(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _change_language)


func test_listening_blocks_second_finger_purchase(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _listen_first)


func test_dragged_reel_blocks_purchase_until_release(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _drag_before_purchase)


func test_dragged_close_blocks_radio_until_release(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _drag_before_radio)


func _drag_before_purchase() -> bool:
	for locale in ["ru", "en"]:
		for id in ["ReelWorkshop", "HearWorkshop"]:
			await _open_deck(locale)
			if id == "HearWorkshop":
				_game.state.reels.install("workshop")
				_game.refresh()
				await _viewport.get_tree().process_frame
			if not await _drag_and_tap(id, "ReelKitchen") or not await _buy_separately("kitchen"):
				return false
			await _tap("CloseReels")
	return true


func _drag_before_radio() -> bool:
	for locale in ["ru", "en"]:
		await _open_deck(locale)
		var state := _game.state
		state.radio = false
		state.fear = state.balance.radio_cost
		_game.refresh()
		await _viewport.get_tree().process_frame
		if not await _drag_and_tap("CloseReels", "ReelWorkshop"):
			return false
		await _tap("ReelWorkshop")
		if not state.radio or state.fear != 0 or state.reels.level("workshop") != 0:
			return false
		await _tap("CloseReels")
	return true


func _drag_and_tap(source_id: String, offer_id: String) -> bool:
	var source := _button(source_id) as ActionButton
	var first := source.get_global_rect().get_center()
	var second := _button(offer_id).get_global_rect().get_center()
	var before := _game.state.snapshot()
	_touch(first, true)
	if not source.is_held():
		return false
	var delta := Vector2.UP * 24
	_drag(first + delta, delta)
	if source.is_held():
		return false
	_touch(second, true, false, 1)
	_touch(second, false, false, 1)
	_touch(first + delta, false)
	await _viewport.get_tree().process_frame
	if _game.state.snapshot() != before:
		printerr(source_id, " → ", offer_id, " balance ", before.fear, " → ", _game.state.fear)
		return false
	return _button(offer_id).is_visible_in_tree()


func test_navigation_and_radio_from_all_three_entries(tree: SceneTree) -> bool:
	for language in ["ru", "en"]:
		if not await _at_all_sizes(tree, _entry_points.bind(language)):
			return false
	return true


func _entry_points(language: String) -> bool:
	_game.options.large = true
	_game.options.reduced = true
	for entry in ["ReelWorkshop", "BuyRadio", "StoreRadio"]:
		var state := GameState.new()
		state.stage = GameState.AUTOMATED
		state.solved = true
		state.workshop_unlocked = true
		state.radio_solved = true
		state.assign_echo("kitchen")
		state.advance(state.balance.letter_delay_ms)
		state.assign_echo("workshop")
		_game.state = state
		_game.enter("workshop")
		_game.set_language(language)
		await _viewport.get_tree().process_frame
		for action in ["Reply", "Knock", "Leave"]:
			await _tap(action)
		if (
			not state.letter
			or state.letter_read
			or state.semyon.draft != PackedStringArray(["knock"])
		):
			return false
		for balance in [0, 159, 160]:
			state.fear = balance
			_game.refresh()
			if not await _visit_without_purchase(balance):
				return false
		if not await _radio(entry):
			return false
	return true


func _field(offer: Button, id: String) -> Label:
	return offer.find_child(id, true, false) as Label


func _visit_without_purchase(balance: int) -> bool:
	var before := _game.state.snapshot()
	var entry := _button("Reels")
	var room := _button("BuyRadio")
	var title := _game.tr("radio.buy")
	var cost := _game.tr("game.fear") + " 160"
	if (
		not entry.is_visible_in_tree()
		or entry.text != _game.tr("reel.title")
		or not room.is_visible_in_tree()
		or room.disabled != (balance < 160)
		or not room.text.contains(title)
		or not room.text.contains(GameText.rate(6))
		or _field(room, "AutoRepeatPrice").text != "160"
	):
		return false
	await _tap("Shop")
	var store := _button("StoreRadio") as ShopOffer
	if (
		not store.is_visible_in_tree()
		or store.disabled != (balance < 160)
		or store._title != title
		or store._price != "160"
		or store._rate != GameText.rate(6)
		or not store.accessibility_name.contains(cost)
		or not store.accessibility_name.contains(store._rate)
		or _button("ShopReply").is_visible_in_tree()
	):
		return false
	await _tap("Done")
	await _tap("Reels")
	var offer := _button("ReelWorkshop")
	if (
		not offer.is_visible_in_tree()
		or offer.disabled != (balance < 160)
		or _field(offer, "Item").text != title
		or not offer.accessibility_name.contains(title)
		or not offer.accessibility_name.contains(cost)
		or not offer.accessibility_name.contains(_field(offer, "Forecast").text)
		or _field(offer, "Price").text != "160"
		or _field(offer, "Forecast").text != GameText.rate(1) + " → " + GameText.rate(7)
		or _game.state.snapshot() != before
	):
		return false
	if balance < 160:
		await _tap("ReelWorkshop")
	if balance == 159:
		var price := _field(offer, "Price").get_global_rect().get_center()
		_touch(price, true)
		_game.advance(1000)
		await _game.get_tree().process_frame
		_touch(price, false)
		if (
			offer.disabled
			or _game.state.radio
			or _game.state.fear != 160
			or _game.state.radio_ms != 1000
		):
			return false
		before = _game.state.snapshot()
	await _tap("CloseReels")
	return _game.state.snapshot() == before and _button("BuyRadio").is_visible_in_tree()


func _radio(entry: String) -> bool:
	var state := _game.state
	var offer := _button("ReelWorkshop")
	var expected := state.snapshot()
	expected["radio"] = true
	expected["fear"] = 0.0
	if entry == "ReelWorkshop":
		await _tap("Reels")
		var item := _field(offer, "Item").text
		await _tap("ReelWorkshop")
		if (
			not _label("ReelTitle").contains(item)
			or not _label("ReelTitle").contains(GameText.rate(7))
		):
			return false
		await _tap("CloseReels")
	elif entry == "StoreRadio":
		await _tap("Shop")
		await _tap("StoreRadio")
		await _tap("Done")
	else:
		await _tap("BuyRadio")
	var restored := GameState.new()
	if (
		state.snapshot() != expected
		or not restored.restore(state.snapshot())
		or restored.snapshot() != expected
		or state.income() != 7
		or state.echo != "workshop"
		or state.radio_ms != 1000
		or _button("BuyRadio").is_visible_in_tree()
		or _button("Reels").text != _game.tr("reel.title")
	):
		return false
	await _tap("Reels")
	var next_offer := (
		_label("ReelTitle").contains(_game.tr("reel.title"))
		and _field(offer, "Item").text == _game.tr("reel.workshop.1")
		and _field(offer, "Price").text == "360"
		and offer.disabled
		and _field(offer, "Forecast").text == GameText.rate(7) + " → " + GameText.rate(10)
	)
	await _tap("CloseReels")
	return next_offer and state.snapshot() == expected and await _cannot_repurchase()


func _cannot_repurchase() -> bool:
	var state := _game.state
	state.add_fear(160)
	_game.refresh()
	await _tap("Shop")
	var offer := _button("StoreRadio") as ShopOffer
	if (
		not offer.is_visible_in_tree()
		or not offer.disabled
		or offer._price != _game.tr("shop.owned")
		or not offer.accessibility_name.contains(offer._price)
		or offer.accessibility_name.contains("160")
	):
		return false
	var purchased := state.snapshot()
	await _tap("StoreRadio")
	await _tap("Done")
	await _tap("Reels")
	await _tap("ReelWorkshop")
	await _tap("CloseReels")
	return state.snapshot() == purchased and not _button("BuyRadio").is_visible_in_tree()


func _open_deck(locale: String, has_recording := false) -> void:
	var state := GameState.new()
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	state.radio = true
	state.add_fear(360)
	if has_recording:
		state.reels.install("kitchen")
	_game.state = state
	_game.set_language(locale)
	await _viewport.get_tree().process_frame
	await _tap("Reels")


func _change_language() -> bool:
	for locale in ["ru", "en"]:
		await _open_deck(locale)
		var offer := _button("ReelKitchen") as ActionButton
		var point := offer.get_global_rect().get_center()
		_touch(point, true)
		if not offer.is_held():
			return false
		var next := "en" if locale == "ru" else "ru"
		_game.set_language(next)
		_touch(point, false)
		await _viewport.get_tree().process_frame
		if _game.options.language != next or not await _buy_separately("kitchen"):
			return false
	return true


func _listen_first() -> bool:
	for locale in ["ru", "en"]:
		await _open_deck(locale, true)
		var listen := _button("HearKitchen") as ActionButton
		var first := listen.get_global_rect().get_center()
		var second := _button("ReelWorkshop").get_global_rect().get_center()
		_touch(first, true)
		if not listen.is_held():
			return false
		_touch(second, true, false, 1)
		_touch(second, false, false, 1)
		_touch(first, false)
		await _viewport.get_tree().process_frame
		if _game.state.reels.selected != "kitchen" or not await _buy_separately("workshop"):
			return false
	return true


func _buy_separately(room: String) -> bool:
	var state := _game.state
	if state.fear != 360 or state.reels.level(room) != 0:
		return false
	await _tap("Reel" + room.capitalize())
	return state.fear == 0 and state.reels.level(room) == 1 and state.room == room


func _buy() -> bool:
	var state := _game.state
	_game.options.large = true
	state.stage = 3
	state.solved = true
	state.spoon = true
	state.bulb = true
	state.workshop_unlocked = true
	state.assign_echo("kitchen")
	_game.refresh()
	if _button("Reels").is_visible_in_tree():
		return false
	state.radio_solved = true
	state.add_fear(160)
	_game.refresh()
	await _viewport.get_tree().process_frame
	await _tap("Reels")
	var kitchen := _button("ReelKitchen")
	var workshop := _button("ReelWorkshop")
	if (
		not kitchen.disabled
		or _field(kitchen, "Price").text != "360"
		or _field(workshop, "Price").text != "160"
	):
		return false
	await _tap("ReelWorkshop")
	if not state.radio or state.fear != 0 or state.income() != 11.5:
		return false
	await _language("English")
	if (
		_field(kitchen, "Forecast").text != "+11.5/s → +14.5/s"
		or _field(workshop, "Forecast").text != "+11.5/s → +13.5/s"
	):
		return false
	return await _touches(kitchen)


func _touches(kitchen: Button) -> bool:
	var state := _game.state
	_game.advance(1000)
	state.fear = 120000.5
	_game.refresh()
	await _viewport.get_tree().process_frame
	var point := kitchen.get_global_rect().get_center()
	_touch(point, true)
	_drag(point + Vector2.UP * 30, Vector2.UP * 30)
	_touch(point, false)
	if state.fear != 120000.5:
		return false
	var mute := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	await _tap("ReelKitchen")
	await _tap("ReelKitchen")
	AudioServer.set_bus_mute(0, mute)
	if state.fear != 119640.5 or state.reels.level("kitchen") != 1 or state.income() != 14.5:
		return false
	return await _complete()


func _complete() -> bool:
	var state := _game.state
	for level in 5:
		for room: String in ["kitchen", "workshop"]:
			if state.reels.level(room) > level:
				continue
			_game.advance(501)
			if not await _install(room, level):
				return false
	var before := state.fear
	_game.advance(1000)
	await _tap("ReelKitchen")
	_game.advance(1000)
	if state.income() != 166.5 or state.fear != before + 333 or state.reels.selected != "kitchen":
		return false
	await _tap("CloseReels")
	var art := _game.find_children("*", "ReelArt", true, false).front() as ReelArt
	if not art._highlighted:
		return false
	_game.enter("workshop")
	if art._highlighted:
		return false
	_game.enter("kitchen")
	return await _transfer()


func _install(room: String, level: int) -> bool:
	var state := _game.state
	var id := "Reel" + room.capitalize()
	var item := _game.tr("reel.%s.%d" % [room, level + 1])
	var offer := _button(id)
	var cost: int = [360, 1440, 4800, 14400, 36000][level]
	var before := state.fear
	if _field(offer, "Price").text != GameText.balance(cost) or _field(offer, "Item").text != item:
		return false
	await _tap(id)
	if (
		state.reels.level(room) != level + 1
		or state.room != room
		or absf(state.fear - (before - cost)) > 0.00001
		or not _label("ReelTitle").contains(item)
		or not _label("ReelTitle").contains(GameText.rate(state.income()))
	):
		return false
	if level < 4:
		return _button("Hear" + room.capitalize()).is_visible_in_tree()
	return (
		not offer.disabled
		and _field(offer, "Room").text.contains("5/5")
		and _field(offer, "Item").text == _game.tr("reel.listen")
		and not _field(offer, "Price").is_visible_in_tree()
		and not _field(offer, "Forecast").is_visible_in_tree()
	)


func _transfer() -> bool:
	var state := _game.state
	await _tap("Shift")
	if (
		not _button("AssignOther").text.contains("166")
		or not _button("Assign").text.contains("166.5")
	):
		return false
	await _tap("AssignOther")
	return state.income() == 166 and state.echo == "workshop"
