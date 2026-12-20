extends "res://tests/functional/episode_case.gd"


func test_ten_reel_changes_and_both_offers(tree: SceneTree) -> bool:
	var muted := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var result := await _at_all_sizes(tree, _frames, true)
	AudioServer.set_bus_mute(0, muted)
	return result


func _frames() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	var passed := true
	for locale in ["ru", "en"]:
		await _open(locale)
		var state := _game.state
		passed = await _frame("reel_wait_" + locale, "0:27", "0:01") and passed
		state.add_fear(1)
		_game.refresh()
		passed = await _frame("reel_start_" + locale, "0:27") and passed
		await _tap("ReelWorkshop")
		if (
			not state.radio
			or state.fear != 0
			or not _label("ReelTitle").contains(_game.tr("radio.buy"))
		):
			return false
		state.fear = 114000.5
		_game.advance(1000)
		passed = await _frame("reel_prices_" + locale) and passed
		var reserve := state.fear - 360
		state.fear = 359
		_game.refresh()
		passed = await _frame("reel_short_" + locale, "0:01", "0:01") and passed
		var before := _geometry()
		state.add_fear(1)
		_game.refresh()
		passed = await _frame("reel_ready_" + locale) and passed
		if before != _geometry():
			printerr("Reel controls moved at 360 in ", locale, " at ", _viewport.size)
			return false
		for i in 5:
			for room: String in ["kitchen", "workshop"]:
				await _tap("Reel" + room.capitalize())
				if state.reels.level(room) != i + 1:
					return false
				if room == "kitchen" and i == 4:
					passed = await _frame("reel_final_offer_" + locale) and passed
				if room == "kitchen" and i == 0:
					passed = await _installed(locale) and passed
					state.fear += reserve
					_game.refresh()
				if _viewport.size.x == 360 and locale == "ru":
					passed = await _frame("reel_%s_%d" % [room, i + 1]) and passed
				_game.advance(2000)
			if i == 3:
				passed = await _last_prices(locale) and passed
		passed = await _frame("reel_done_" + locale) and passed
		await _tap("CloseReels")
		passed = await _frame("reel_room_" + locale) and passed
	return passed


func _open(locale: String) -> void:
	var state := GameState.new()
	_game.state = state
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	state.spoon = true
	state.bulb = true
	state.assign_echo("kitchen")
	state.add_fear(159)
	_game.enter("workshop")
	_game.set_language(locale)
	await _viewport.get_tree().process_frame
	await _tap("Reels")


func _installed(locale: String) -> bool:
	var state := _game.state
	return (
		state.fear == 0
		and state.income() == 14.5
		and _label("ReelTitle").contains(_game.tr("reel.kitchen.1"))
		and await _frame("reel_installed_" + locale, "1:40", "0:25")
	)


func _last_prices(locale: String) -> bool:
	var state := _game.state
	var balance := state.fear
	state.fear = 48000
	_game.refresh()
	var passed := await _frame("reel_last_" + locale)
	await _tap("HearKitchen")
	passed = await _frame("reel_listen_" + locale) and passed
	passed = passed and state.fear == 48000 and state.reels.selected == "kitchen"
	state.fear = balance
	_game.refresh()
	return passed


func _frame(label: String, kitchen_wait := "", workshop_wait := "") -> bool:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame
	if _game.size != Vector2(_viewport.size):
		printerr("Overflow ", label, " ", _game.size)
		return false
	if _button("CloseReels").is_visible_in_tree() and not _deck_fits(kitchen_wait, workshop_wait):
		printerr("Incorrect reel layout or price in ", label, " at ", _viewport.size)
		return false
	return await Snapshot.check(_viewport, label, true)


func _geometry() -> Dictionary[String, Rect2]:
	var rects: Dictionary[String, Rect2] = {}
	for id in ["ReelKitchen", "ReelWorkshop", "HearKitchen", "HearWorkshop", "CloseReels"]:
		var button := _button(id)
		if button.is_visible_in_tree():
			rects[id] = button.get_global_rect()
	return rects


func _deck_fits(kitchen_wait: String, workshop_wait: String) -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	var rects := _geometry()
	for id in rects:
		var rect := rects[id]
		if not bounds.encloses(rect) or rect.size.x < 48 or rect.size.y < 48:
			printerr(id, " outside bounds or too small: ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr(id, " too close: ", rect, " / ", other)
				return false
		areas.append(rect)
	return _offer("kitchen", kitchen_wait) and _offer("workshop", workshop_wait)


func _offer(room: String, expected_wait: String) -> bool:
	var state := _game.state
	var button := _button("Reel" + room.capitalize())
	var level := state.reels.level(room)
	var price := button.find_child("Price", true, false) as Label
	var forecast := button.find_child("Forecast", true, false) as Label
	var wait := button.find_child("Wait", true, false) as Label
	var waiting := not expected_wait.is_empty()
	var fields := {
		"Room": true, "Item": true, "Price": level < 5, "Forecast": level < 5, "Wait": waiting
	}
	for id in fields:
		var label := button.find_child(id, true, false) as Label
		var expected: bool = fields[id]
		if label.is_visible_in_tree() != expected:
			return false
		if expected and not _readable(label):
			return false
		if expected and not button.get_global_rect().encloses(label.get_global_rect()):
			printerr(room, " clipped ", id, " at ", label.get_global_rect())
			return false
	if level == 5:
		return not button.disabled
	var prices := [360, 1440, 4800, 14400, 36000]
	var cost: int = 160 if room == "workshop" and not state.radio else prices[level]
	var before := GameText.rate(state.income())
	var after := GameText.rate(state.reel_forecast(room))
	return (
		price.text == GameText.balance(cost)
		and button.disabled == waiting
		and waiting == (state.fear < cost)
		and (
			not waiting
			or (
				wait.text == expected_wait
				and wait.position.y >= price.get_rect().end.y
				and not wait.get_rect().intersects(forecast.get_rect())
			)
		)
		and forecast.text.replace("\n", " ") == before + " → " + after
	)


func _readable(label: Label) -> bool:
	var pt := label.get_theme_font_size("font_size")
	var font := label.get_theme_font("font")
	var extent := font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt)
	if extent.x > label.size.x or (label.name == "Forecast" and pt < 16):
		printerr("Text too wide or small: ", label.text, " ", pt, " ", extent, " / ", label.size)
		return false
	return true
