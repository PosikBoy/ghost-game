extends "res://tests/functional/episode_case.gd"


func test_independent_purchases_and_swipes(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _both_orders)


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
