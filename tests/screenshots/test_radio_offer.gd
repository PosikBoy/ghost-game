extends "res://tests/functional/episode_case.gd"


func test_radio_offer(tree: SceneTree) -> bool:
	for locale in ["ru", "en"]:
		if not await _at_all_sizes(tree, _visit.bind(locale), true):
			return false
	return true


func _visit(locale: String) -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	var state := _game.state
	state.add_fear(12)
	_game.set_language(locale)
	await _game.get_tree().process_frame
	for action in ["BuyLamp", "Reply", "Light", "Knock", "Send", "House"]:
		await _tap(action)
	_game.advance(120000)
	await _game.get_tree().process_frame
	await _tap("Unlock")
	if state.room != "workshop" or state.fear != 0:
		return false
	_game.advance(159000)
	if state.fear != 159 or not await _frame("radio_wait_" + locale, 4):
		return false
	_game.advance(1000)
	if state.fear != 160 or not await _frame("radio_ready_" + locale, 4):
		return false
	for action in ["Reply", "Knock", "Radio", "Send", "Shift", "Assign", "Done"]:
		await _tap(action)
	if not state.radio_solved or state.echo != "workshop" or state.fear != 160:
		return false
	if not await _frame("radio_echo_" + locale, 6):
		return false
	await _tap("BuyRadio")
	return (
		state.radio
		and state.fear == 0
		and state.income() == 7
		and await _frame("radio_owned_" + locale, 0)
	)


func _frame(id: String, gain: int) -> bool:
	for i in 3:
		await _game.get_tree().process_frame
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	if _game.size != bounds.size or not _fits(_button("Reply"), bounds):
		printerr(id, ": workshop overflow or missing reply on ", bounds)
		return false
	var buy := _button("BuyRadio")
	if gain == 0:
		if buy.is_visible_in_tree():
			printerr(id, ": purchase still visible after buying the radio")
			return false
	elif not _offer_fits(buy, bounds, gain):
		printerr(id, ": unexpected radio offer ", buy.text, " on ", bounds)
		return false
	return await Snapshot.check(_viewport, id, true)


func _fits(button: Button, bounds: Rect2) -> bool:
	var rect := button.get_global_rect()
	return (
		button.is_visible_in_tree()
		and rect.size.x >= 48
		and rect.size.y >= 48
		and bounds.encloses(rect)
	)


func _offer_fits(buy: Button, bounds: Rect2, gain: int) -> bool:
	if not _fits(buy, bounds) or not buy.text.contains(GameText.rate(gain)):
		return false
	if buy.disabled != (_game.state.fear < 160):
		return false
	var price := buy.find_child("AutoRepeatPrice", true, false) as Label
	var eta := buy.find_child("AutoRepeatTime", true, false) as Label
	return (
		price.is_visible_in_tree()
		and price.text.contains("160")
		and buy.get_global_rect().encloses(price.get_global_rect())
		and eta.is_visible_in_tree() == buy.disabled
		and (not buy.disabled or buy.get_global_rect().encloses(eta.get_global_rect()))
	)
