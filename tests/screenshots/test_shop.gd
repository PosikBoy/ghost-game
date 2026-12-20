extends "res://tests/functional/episode_case.gd"


func test_shop(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _frames, true)


func _frames() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	for locale in ["ru", "en"]:
		var state := GameState.new()
		_game.state = state
		state.add_fear(7)
		_game.set_language(locale)
		await _game.get_tree().process_frame
		await _tap("Shop")
		if not await _frame("shop_first_" + locale):
			return false
		if not await _first_reply(state, locale):
			return false
		state = GameState.new()
		_game.state = state
		state.stage = GameState.AUTOMATED
		state.solved = true
		state.add_fear(90)
		_game.set_language(locale)
		await _game.get_tree().process_frame
		await _tap("Shop")
		if not await _frame("shop_" + locale):
			return false
		if not await _compare(state, locale):
			return false
		if not await _radio(state, locale):
			return false
	return true


func _first_reply(state: GameState, locale: String) -> bool:
	state.add_fear(5)
	_game.refresh()
	await _tap("StoreLamp")
	if not await _frame("shop_knock_" + locale):
		return false
	await _tap("EchoTab")
	if not await _frame("shop_echo_" + locale):
		return false
	for id in ["ShopReply", "Light", "Leave", "Shop"]:
		await _tap(id)
	var ok := await _frame("shop_resume_" + locale)
	await _tap("Done")
	return ok


func _compare(state: GameState, locale: String) -> bool:
	state.fear = 36
	_game.refresh()
	var pt := _button("Spoon").get_global_rect().get_center()
	_touch(pt, true)
	if not await _frame("faster_" + locale):
		return false
	_touch(pt, false)
	state.add_fear(119)
	_game.refresh()
	pt = _button("Bulb").get_global_rect().get_center()
	_touch(pt, true)
	if not await _frame("slower_" + locale):
		return false
	_touch(pt, false)
	await _tap("IncomeTab")
	if not await _frame("income_" + locale):
		return false
	await _tap("Done")
	return true


func _radio(state: GameState, locale: String) -> bool:
	state.fear = state.balance.workshop_cost
	if not state.buy("workshop"):
		return false
	_game.enter("workshop")
	await _game.get_tree().process_frame
	await _tap("Shop")
	if state.fear != 0 or not await _frame("shop_radio_free_" + locale):
		return false
	await _tap("EchoTab")
	if not await _frame("shop_air_" + locale):
		return false
	state.add_fear(160)
	_game.refresh()
	await _tap("GoodsTab")
	if not await _frame("shop_radio_" + locale):
		return false
	return await _radio_draft(state, locale)


func _radio_draft(state: GameState, locale: String) -> bool:
	for id in ["ShopReply", "Knock", "Leave", "Shop"]:
		await _tap(id)
	if state.semyon.draft.is_empty() or not await _frame("shop_radio_resume_" + locale):
		return false
	await _tap("StoreRadio")
	await _tap("IncomeTab")
	if not state.radio or state.fear != 0 or not await _frame("shop_radio_income_" + locale):
		return false
	await _tap("Done")
	_game.enter("kitchen")
	return true


func _frame(id: String) -> bool:
	for i in 3:
		await _game.get_tree().process_frame
	if _game.size != Vector2(_viewport.size):
		printerr("Overflow in ", id, ": ", _game.size, " vs ", _viewport.size)
		return false
	return await Snapshot.check(_viewport, id, true)
