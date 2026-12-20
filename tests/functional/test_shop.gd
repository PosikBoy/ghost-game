extends "res://tests/functional/episode_case.gd"


func test_shop_before_and_after_first_clue(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _clue_and_goal)


func test_shop_preview_with_echo_and_interruptions(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _interruptions)


func _start(language: String, fear: int, solved: bool) -> void:
	_game.state = GameState.new()
	_game.state.stage = GameState.AUTOMATED
	_game.state.solved = solved
	_game.state.add_fear(fear)
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language(language)
	await _game.get_tree().process_frame
	await _tap("Shop")


func _targets_fit() -> bool:
	return _fits(
		["GoodsTab", "EchoTab", "IncomeTab", "StoreLamp", "Spoon", "Bulb", "Done", "Settings"]
	)


func _fits(ids: Array) -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	for id in ids:
		var item := _button(id)
		var rect := item.get_global_rect()
		for other in areas:
			if other.grow(8).intersects(rect):
				printerr(id, " too close: ", rect, " and ", other)
				return false
		areas.append(rect)
		if id in ["Spoon", "Bulb"]:
			var price := "36" if id == "Spoon" else "60"
			var offer := item.accessibility_name
			if not offer.contains(price) or not offer.contains(GameText.rate(2.0)):
				printerr(id, " missing price or gain in ", offer)
				return false
		if (
			not item.is_visible_in_tree()
			or not bounds.encloses(rect)
			or rect.size.x < 48
			or rect.size.y < 48
		):
			printerr(id, " inaccessible at ", rect)
			return false
	return true


func _preview(before: int, after: int) -> bool:
	var goal := _label("ShopGoal")
	var old := (
		_game.tr("shift.wait") % before
		if before > 0
		else ("Сейчас" if TranslationServer.get_locale() == "ru" else "Now")
	)
	var change := old + " → " + _game.tr("shift.wait") % after
	if not goal.contains("II") or not goal.contains(change):
		printerr("Expected II and ", change, " in ", goal)
		return false
	return true


func _clue_and_goal() -> bool:
	for language in ["ru", "en"]:
		await _start(language, 36, false)
		var state := _game.state
		var point := _button("Spoon").get_global_rect().get_center()
		if _button("Spoon").disabled or not _button("Bulb").disabled or not _targets_fit():
			return false
		_touch(point, true)
		if _label("ShopGoal").contains("II"):
			return false
		_touch(point, false, true)
		if state.spoon or state.fear != 36:
			return false
		for action in ["Done", "Reply", "Light", "Knock", "Send", "Shop"]:
			await _tap(action)
		if not state.solved or not _targets_fit():
			return false
		if not await _buy_spoon() or not await _compare_bulb():
			return false
		await _tap("Done")
	return true


func _buy_spoon() -> bool:
	var state := _game.state
	var point := _button("Spoon").get_global_rect().get_center()
	var initial := _label("ShopGoal")
	_touch(point, true)
	if not _preview(84, 40) or state.fear != 36 or state.income() != 1:
		return false
	_drag(point + Vector2.UP * 20, Vector2.UP * 20)
	_touch(point, false)
	if _label("ShopGoal") != initial or state.spoon or state.fear != 36:
		return false
	await _tap("Spoon")
	return (
		_fits(["Lamp", "Radiator", "PipeMarks", "Done"])
		and state.spoon
		and state.income() == 3
		and state.fear == 0
		and _button("Spoon").disabled
	)


func _compare_bulb() -> bool:
	var state := _game.state
	state.add_fear(119)
	_game.refresh()
	await _game.get_tree().process_frame
	var point := _button("Bulb").get_global_rect().get_center()
	_touch(point, true)
	if not _preview(1, 13) or state.fear != 119 or state.income() != 3:
		return false
	_touch(point, false, true)
	if state.bulb or state.fear != 119:
		return false
	state.add_fear(1)
	_game.refresh()
	_touch(point, true)
	if not _preview(0, 12) or state.fear != 120:
		return false
	_touch(point, false)
	return state.bulb and state.income() == 5 and state.fear == 60


func _interruptions() -> bool:
	for language in ["ru", "en"]:
		await _start(language, 90, true)
		var state := _game.state
		await _tap("EchoTab")
		if not _fits(["GoodsTab", "EchoTab", "IncomeTab", "Assign", "Done", "Settings", "Journal"]):
			return false
		await _tap("Assign")
		await _tap("GoodsTab")
		if state.echo != "kitchen" or state.income() != 1.5 or not _fits(["Lamp", "Radiator"]):
			return false
		if not await _change_language(state, language):
			return false
	return true


func _change_language(state: GameState, language: String) -> bool:
	var point := _button("Spoon").get_global_rect().get_center()
	_touch(point, true)
	_second_tap("Bulb")
	if not _preview(20, 15) or state.fear != 90 or state.bulb:
		return false
	_game.advance(2000)
	if state.echo_ms != 2000 or state.fear != 93 or state.income() != 1.5:
		return false
	_second_tap("Settings")
	await _game.get_tree().process_frame
	if not _button("Back").is_visible_in_tree():
		return false
	_touch(point, false)
	await _tap("English" if language == "ru" else "Russian")
	await _tap("Back")
	if TranslationServer.get_locale() == language or not await _after_settings():
		return false
	return true


func _second_tap(id: String) -> void:
	var point := _button(id).get_global_rect().get_center()
	_touch(point, true, false, 1)
	_touch(point, false, false, 1)


func _after_settings() -> bool:
	var state := _game.state
	if state.spoon or state.bulb or state.fear != 93 or _label("ShopGoal").contains("→"):
		return false
	await _tap("IncomeTab")
	if _button("Spoon").is_visible_in_tree() or not _button("Done").is_visible_in_tree():
		return false
	await _tap("GoodsTab")
	await _tap("Spoon")
	await _tap("Done")
	return (
		state.spoon
		and not state.bulb
		and state.fear == 57
		and state.echo_ms == 2000
		and state.income() == 4.5
		and _button("Shop").is_visible_in_tree()
	)


func test_lamp_and_radio_purchases_from_store(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _first_and_last)


func _first_and_last() -> bool:
	var state := _game.state
	if not _fits(["Shop", "Settings"]):
		return false
	state.add_fear(108)
	_game.refresh()
	await _tap("Shop")
	if not _button("Bulb").disabled or not _button("Spoon").disabled:
		return false
	await _tap("StoreLamp")
	await _tap("StoreLamp")
	if state.fear != 96 or state.income() != 1 or not _button("StoreLamp").disabled:
		return false
	var center := _button("Spoon").get_global_rect().get_center()
	_touch(center, true)
	_game.set_language("en")
	_touch(center, false)
	if state.spoon or state.fear != 96:
		return false
	await _tap("Done")
	state.solved = true
	return await _buy_radio(state)


func _buy_radio(state: GameState) -> bool:
	state.add_fear(184)
	if not state.buy("workshop"):
		return false
	_game.enter("workshop")
	await _game.get_tree().process_frame
	await _tap("Shop")
	if (
		_button("Spoon").is_visible_in_tree()
		or not _fits(
			[
				"StoreRadio",
				"ShopReply",
				"Done",
				"GoodsTab",
				"IncomeTab",
				"EchoTab",
				"Settings",
				"Journal"
			]
		)
	):
		return false
	await _tap("StoreRadio")
	await _tap("StoreRadio")
	return state.radio and state.fear == 0 and state.income() == 5
