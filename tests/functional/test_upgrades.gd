extends "res://tests/functional/episode_case.gd"


func test_independent_purchases_and_swipes(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _both_orders)


func test_shelf_rejects_second_contact_until_release(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _shelf_contacts)


func _shelf_contacts() -> bool:
	_game.options.large = true
	_game.options.reduced = true
	_game.time_source = func() -> int: return 100000
	for language in ["ru", "en"]:
		for first: String in ["QuickSpoon", "QuickBulb"]:
			var second := "QuickBulb" if first == "QuickSpoon" else "QuickSpoon"
			for drag: bool in [true, false]:
				_game.state = GameState.new()
				_game.state.stage = GameState.AUTOMATED
				_game.state.add_fear(96)
				_game.set_language(language)
				await _viewport.get_tree().process_frame
				if not _competing_tap(first, second, drag):
					printerr("Shelf contact: ", [language, first, drag, _game.state.fear])
					return false
				if not _resume_shelf(first if drag else second, drag):
					return false
	return true


func _competing_tap(first: String, second: String, drag: bool) -> bool:
	var state := _game.state
	var item := _button(first) as ActionButton
	var origin := item.get_global_rect().get_center()
	var other := _button(second).get_global_rect().get_center()
	var delta := Vector2.DOWN * 24
	var original := _game.line.text
	_touch(origin, true)
	if _game.line.text == original:
		return false
	if drag:
		_drag(origin + delta, delta)
		if _game.line.text != original:
			return false
	var preview := _game.line.text
	_touch(other, true, false, 1)
	var ignored := _game.line.text == preview and item.is_held() != drag
	_touch(other, false, false, 1)
	var unpaid := state.fear == 96 and not state.spoon and not state.bulb
	_touch(origin + delta if drag else origin, false)
	if not ignored or not unpaid:
		return false
	if drag:
		if state.fear != 96 or state.spoon or state.bulb or state.income() != 1:
			return false
		_touch(other, true)
		_touch(other, false)
	var spoon := (second if drag else first) == "QuickSpoon"
	return (
		state.spoon == spoon
		and state.bulb != spoon
		and state.fear == (60 if spoon else 36)
		and state.income() == 3
	)


func _resume_shelf(remaining: String, pause: bool) -> bool:
	var balance := _game.state.fear
	var item := _button(remaining) as ActionButton
	var point := item.get_global_rect().get_center()
	_touch(point, true)
	if not item.is_held():
		return false
	if pause:
		_game.propagate_notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		_game.propagate_notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	else:
		_game.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		_game.propagate_notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	var canceled := not item.is_held() and _game.state.fear == balance
	# The original release can be lost when the app leaves the foreground.
	_touch(point, true, false, 1)
	_touch(point, false, false, 1)
	_touch(point, false)
	var state := _game.state
	return canceled and state.spoon and state.bulb and state.fear == 0 and state.income() == 5


func _both_orders() -> bool:
	for first in ["QuickBulb", "QuickSpoon"]:
		_game.state = GameState.new()
		_game.options.large = true
		_game.refresh()
		await _language("Russian" if first == "QuickBulb" else "English")
		var state := _game.state
		state.add_fear(115)
		_game.refresh()
		var old := _button("BuyLamp").get_global_rect()
		await _tap("BuyLamp")
		var second := "QuickBulb" if first == "QuickSpoon" else "QuickSpoon"
		var area := _button(first).get_global_rect()
		var adjacent := _button(second).get_global_rect()
		if old.intersects(area) or area.grow(8).intersects(adjacent) or area.size.y < 48:
			printerr("Shelf moved under purchase: ", old, area, adjacent)
			return false
		_touch(area.get_center(), true)
		_drag(adjacent.get_center(), adjacent.get_center() - area.get_center())
		_touch(adjacent.get_center(), false)
		if state.fear != 103 or state.income() != 1:
			return false
		await _tap(first)
		await _tap(first)
		_button(first).emit_signal("confirmed")
		if (
			state.fear != (43 if first == "QuickBulb" else 67)
			or state.income() != 3
			or _button(second).get_global_rect() != adjacent
		):
			return false
		await _language("English" if first == "QuickBulb" else "Russian")
		await _tap(second)
		await _tap(second)
		if state.solved or state.fear != 7 or state.income() != 5:
			return false
		await _tap("Reply")
		if not _button("Light").is_visible_in_tree() or not state.spoon or not state.bulb:
			return false
		await _tap("Leave")
	return true


func test_sixty_two_second_kitchen(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _quiet)


func _quiet() -> bool:
	var point := _lamp()
	_touch(point, true)
	_game.advance(6000)
	_touch(point, false)
	await _tap("BuyLamp")
	_game.advance(35000)
	await _tap("QuickSpoon")
	if _game.state.spoon or _game.state.fear != 35:
		return false
	_game.advance(1000)
	await _tap("QuickSpoon")
	_game.advance(19667)
	await _tap("QuickBulb")
	if _game.state.bulb or floori(_game.state.fear) != 59:
		return false
	_game.advance(333)
	await _tap("QuickBulb")
	return _game.state.fear == 0 and _game.state.income() == 5 and _game.state.elapsed_ms == 62000
