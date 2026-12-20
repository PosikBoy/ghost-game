extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/upstairs.gd")


func test_view_only_on_new_tap_then_pay_at_door(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _visit)


func test_view_floor_input_and_layout(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _gestures)


func _start(language: String) -> void:
	Trial.start(_game, true, language)
	_game.options.large = true
	_game.options.reduced = true
	_game.refresh()
	await _game.get_tree().process_frame


func _visit() -> bool:
	for language in ["ru", "en"]:
		await _start(language)
		var state := _game.state
		if state.fear != 90 or state.echo_ms != 60000 or state.echo != "kitchen":
			return false
		if not await _cross_threshold():
			return false
		await _tap("ViewFloor")
		if (
			not _game.house.is_visible_in_tree()
			or _button("Done").is_visible_in_tree()
			or not _button("Unlock").is_visible_in_tree()
			or state.workshop_unlocked
			or state.fear != 120
		):
			return false
		_game.advance(3000)
		await _tap("Unlock")
		if (
			not state.workshop_unlocked
			or state.room != "workshop"
			or state.fear != 4.5
			or state.echo_ms != 83000
			or state.echo != "kitchen"
		):
			return false
		if not await _revisit():
			return false
	return true


func _cross_threshold() -> bool:
	_game.advance(19500)
	await _game.get_tree().process_frame
	var goal := _game.find_child("ShopGoal", true, false) as Label
	var view := _button("ViewFloor")
	if not goal.is_visible_in_tree() or view.is_visible_in_tree() or _game.state.fear != 119.25:
		return false
	var point := goal.get_global_rect().get_center()
	var tabs := _button("EchoTab").get_global_rect()
	_touch(point, true)
	_game.advance(500)
	await _game.get_tree().process_frame
	_touch(point, false)
	return (
		not _game.house.visible
		and _game.state.fear == 120
		and _game.state.echo_ms == 80000
		and not goal.is_visible_in_tree()
		and view.is_visible_in_tree()
		and view.get_global_rect().has_point(point)
		and _button("EchoTab").get_global_rect() == tabs
		and not view.disabled
	)


func _revisit() -> bool:
	await _tap("House")
	await _tap("KitchenDoor")
	# The player can afford the same door again. Ownership must still hide the offer.
	_game.advance(77000)
	await _tap("Shift")
	if _button("ViewFloor").is_visible_in_tree() or _game.state.fear != 120:
		return false
	await _tap("Done")
	await _tap("House")
	if _button("Unlock").is_visible_in_tree():
		return false
	await _tap("WorkshopDoor")
	return _game.state.room == "workshop" and _game.state.fear == 120


func _gestures() -> bool:
	for language in ["ru", "en"]:
		await _start(language)
		_game.advance(20000)
		await _game.get_tree().process_frame
		if not _fits() or not await _cancel(language):
			return false
		for other in ["GoodsTab", "IncomeTab", "Assign", "Done", "Journal", "Settings"]:
			if not _guard("ViewFloor", other) or not _guard(other, "ViewFloor"):
				printerr("Simultaneous contacts on ViewFloor and ", other)
				return false
		await _tap("GoodsTab")
		if _button("ViewFloor").is_visible_in_tree():
			return false
		await _tap("IncomeTab")
		if _button("ViewFloor").is_visible_in_tree():
			return false
		await _tap("EchoTab")
		if not _button("ViewFloor").is_visible_in_tree():
			return false
	return true


func _fits() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	for id in ["ViewFloor", "GoodsTab", "EchoTab", "IncomeTab", "Assign", "Done"]:
		var button := _button(id)
		var rect := button.get_global_rect()
		if (
			not button.is_visible_in_tree()
			or rect.size.x < 48
			or rect.size.y < 48
			or not bounds.encloses(rect)
		):
			printerr("Unreachable target ", id, " at ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr("Insufficient spacing for ", id, " at ", rect, " near ", other)
				return false
		areas.append(rect)
	return true


func _cancel(language: String) -> bool:
	var view := _button("ViewFloor") as ActionButton
	var point := view.get_global_rect().get_center()
	var before := _game.state.snapshot()
	_touch(point, true)
	_drag(point + Vector2.UP * 22, Vector2.UP * 22)
	_touch(point, false)
	if _game.house.visible or not view.is_visible_in_tree():
		return false
	_touch(point, true)
	if not view.is_held():
		return false
	_game.set_language("en" if language == "ru" else "ru")
	_touch(point, false)
	await _game.get_tree().process_frame
	return (
		TranslationServer.get_locale() != language
		and not _game.house.visible
		and view.is_visible_in_tree()
		and _game.state.snapshot() == before
	)


func _guard(first: String, second: String) -> bool:
	var button := _button(first) as ActionButton
	var origin := button.get_global_rect().get_center()
	var other := _button(second).get_global_rect().get_center()
	var before := _game.state.snapshot()
	_touch(origin, true)
	_touch(other, true, false, 1)
	_touch(other, false, false, 1)
	var held := button.is_held()
	_touch(origin, false, true)
	return (
		held
		and not _game.house.visible
		and _button("ViewFloor").is_visible_in_tree()
		and _button("Assign").is_visible_in_tree()
		and _game.state.snapshot() == before
	)


func test_floor_control_before_clue_and_return_to_letter(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _compare)


func _compare() -> bool:
	for language in ["ru", "en"]:
		Trial.start(_game, false, language)
		_game.advance(20000)
		await _game.get_tree().process_frame
		var goal := _game.find_child("ShopGoal", true, false) as Label
		if not goal.is_visible_in_tree() or not goal.text.contains(_game.tr("shop.now")):
			return false
		var point := goal.get_global_rect().get_center()
		_touch(point, true)
		_touch(point, false)
		if _game.house.visible or _game.state.fear != 120:
			return false

		await _start(language)
		_game.state = GameState.new()
		_game.state.stage = GameState.AUTOMATED
		_game.advance(120000)
		await _game.get_tree().process_frame
		if (
			_button("ViewFloor").is_visible_in_tree()
			or not _button("ShopReply").is_visible_in_tree()
		):
			return false
		if not await _letter(language):
			return false
	return true


func _letter(language: String) -> bool:
	await _start(language)
	var state := _game.state
	_game.advance(840000)
	await _game.get_tree().process_frame
	if not state.letter or state.letter_read or state.fear != 1350:
		return false
	var before := state.snapshot()
	await _tap("ViewFloor")
	if not _game.house.visible or state.snapshot() != before:
		return false
	_game.advance(2000)
	await _tap("KitchenDoor")
	if (
		state.fear != 1353
		or state.letter_read
		or state.echo != "kitchen"
		or state.workshop_unlocked
	):
		return false
	await _tap("Journal")
	if not state.letter_read or _label("LetterBody") != _game.tr("game.letter_line"):
		return false
	for id in [
		"JournalBack",
		"House",
		"KitchenDoor",
		"Reflection",
		"GoUp",
		"Reply",
		"Knock",
		"Radio",
		"Send"
	]:
		await _tap(id)
	return (
		state.room == "workshop" and state.radio_solved and state.fear == 1233 and not state.radio
	)


func test_floor_link_respects_kitchen_contacts(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _contacts)


func _contacts() -> bool:
	for language in ["ru", "en"]:
		await _start(language)
		await _tap("GoodsTab")
		await _tap("Spoon")
		_game.advance(16000)
		await _tap("EchoTab")
		await _game.get_tree().process_frame
		if _game.state.fear != 126 or not _button("PipeMarks").is_visible_in_tree():
			return false
		for other in ["Lamp", "Radiator", "PipeMarks"]:
			if not _guard("ViewFloor", other):
				printerr("Floor preview interrupted by ", other, " balance ", _game.state.fear)
				return false
			var point := _button(other).get_global_rect().get_center()
			_touch(point, true)
			var before := _game.state.snapshot()
			var floor_point := _button("ViewFloor").get_global_rect().get_center()
			_touch(floor_point, true, false, 1)
			_touch(floor_point, false, false, 1)
			var uninterrupted := _game.state.snapshot() == before and not _game.house.visible
			_touch(point, false, true)
			if not uninterrupted:
				printerr("Floor preview interrupted ", other)
				return false
	return true
