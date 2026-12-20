extends "res://tests/functional/episode_case.gd"


func test_first_shift_forecast_and_paused_letter(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _first_shift)


func test_spoon_updates_offer_until_second_room(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _spoon)


func _solve(language: String) -> bool:
	_game.state = GameState.new()
	_game.state.add_fear(12)
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language(language)
	await _game.get_tree().process_frame
	await _tap("BuyLamp")
	if _button("Shift").is_visible_in_tree():
		return false
	await _tap("Shop")
	await _tap("EchoTab")
	if (
		_echo_rate().is_visible_in_tree()
		or _button("Assign").is_visible_in_tree()
		or _label("ShopGoal").contains("II")
	):
		return false
	for id in ["ShopReply", "Light", "Knock", "Send"]:
		await _tap(id)
	var state := _game.state
	return state.solved and state.echo.is_empty() and state.fear == 0 and state.income() == 1


func _echo_rate() -> Label:
	return _game.find_child("EchoRate", true, false) as Label


func _offer(base: float, bonus: float, before: int, after: int) -> bool:
	var shift := _button("Shift")
	if not shift.is_visible_in_tree() or not shift.text.contains(GameText.rate(bonus)):
		printerr("Unexpected bonus: ", shift.text)
		return false
	var initial := _game.state.snapshot()
	await _tap("Shift")
	var rate := _echo_rate()
	var change := GameText.rate(base) + " → " + GameText.rate(base + bonus)
	var forecast := _game.tr("shift.wait") % before + " → " + _game.tr("shift.wait") % after
	if (
		not rate.is_visible_in_tree()
		or not rate.text.contains(change)
		or not _label("ShopGoal").contains(forecast)
	):
		printerr(
			"Expected ", change, " and ", forecast, ", saw ", rate.text, " / ", _label("ShopGoal")
		)
		return false
	return _game.state.snapshot() == initial and _button("Assign").is_visible_in_tree()


func _first_shift() -> bool:
	for language in ["ru", "en"]:
		if not await _solve(language) or not await _offer(1, 0.5, 120, 80):
			return false
		var state := _game.state
		await _tap("Assign")
		if state.echo != "kitchen" or state.income() != 1.5 or state.fear != 0:
			return false
		_game.advance(60000)
		if state.fear != 90 or state.echo_ms != 60000:
			return false
		await _tap("Assign")
		if not state.echo.is_empty() or state.income() != 1 or not _remaining(language):
			return false
		_game.advance(10000)
		if not await _resume(language):
			return false
	return true


func _remaining(language: String) -> bool:
	var detail := _label("EchoProgress")
	var nina := "Нин" if language == "ru" else "Nina"
	var time := "14 минут" if language == "ru" else "14 minutes"
	if not detail.contains(nina) or not detail.contains(time):
		printerr("Missing letter time or addressee: ", detail)
		return false
	return true


func _resume(language: String) -> bool:
	var state := _game.state
	if state.fear != 100 or state.echo_ms != 60000 or not _remaining(language):
		return false
	await _tap("Assign")
	if state.echo != "kitchen" or state.fear != 100 or state.echo_ms != 60000:
		return false
	var before := state.snapshot()
	await _language("English" if language == "ru" else "Russian")
	if state.snapshot() != before or not _remaining("en" if language == "ru" else "ru"):
		return false
	await _tap("Done")
	_game.advance(1000)
	return state.fear == 101.5 and state.echo_ms == 61000


func _spoon() -> bool:
	for language in ["ru", "en"]:
		if not await _solve(language):
			return false
		_game.advance(36000)
		await _tap("QuickSpoon")
		var state := _game.state
		if not state.spoon or state.fear != 0 or state.income() != 3:
			return false
		if not await _offer(3, 1.5, 40, 27):
			return false
		await _tap("Done")
		_game.advance(40000)
		for id in ["House", "Unlock", "Reply", "Knock", "Radio", "Send", "Shift"]:
			await _tap(id)
		if (
			not state.radio_solved
			or _echo_rate().is_visible_in_tree()
			or not _button("Assign").is_visible_in_tree()
			or not _button("AssignOther").is_visible_in_tree()
			or _label("EchoComparison") != _game.tr("shift.compare")
		):
			return false
		await _tap("Done")
	return true


func test_echo_button_layout_and_delivery(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _delivery)


func _delivery() -> bool:
	for language in ["ru", "en"]:
		if not await _solve(language):
			return false
		var button := _button("Shift")
		var rect := button.get_global_rect()
		if not _fits(button, ["Flash", "Reply", "Inspect"]):
			return false
		await _tap("Shift")
		var meter := _game.find_child("NoteProgress", true, false) as ProgressBar
		if not _fits(_button("Assign"), ["Done", "EchoTab"]) or meter.value != 0:
			return false
		if not await _note_arrives(meter):
			return false
		await _tap("Done")
		if button.get_global_rect() != rect or button.text != _game.tr("echo.here"):
			return false
	return true


func _fits(button: Button, neighbours: Array) -> bool:
	var rect := button.get_global_rect()
	for id in neighbours:
		if rect.grow(8).intersects(_button(id).get_global_rect()):
			return false
	return (
		rect.size.x >= 48
		and rect.size.y >= 48
		and Rect2(Vector2.ZERO, Vector2(_viewport.size)).encloses(rect)
	)


func _note_arrives(meter: ProgressBar) -> bool:
	var state := _game.state
	await _tap("Assign")
	_game.advance(floori(state.balance.letter_delay_ms * 0.5))
	if not is_equal_approx(meter.ratio, 0.5):
		return false
	_game.advance(state.balance.letter_delay_ms - state.echo_ms)
	if (
		not state.letter
		or not _label("EchoProgress").contains(_game.tr("shift.ready"))
		or meter.ratio != 1.0
	):
		return false
	return true


func test_echo_forecast_changes_between_whole_points(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _fractional_forecast)


func _fractional_forecast() -> bool:
	for language in ["ru", "en"]:
		if not await _solve(language):
			return false
		await _tap("Shift")
		var wait := _game.tr("shift.wait")
		var goal := _game.tr("shop.forecast")
		_game.advance(1499)
		if _label("ShopGoal") != goal % [wait % 119, wait % 80]:
			return false
		_game.advance(1)
		if _label("ShopGoal") != goal % [wait % 119, wait % 79]:
			printerr("Stale forecast at 1.5: ", _label("ShopGoal"))
			return false
		await _tap("Done")
	return true


func test_letter_minutes_follow_assignment_time(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _offset_assignment)


func _offset_assignment() -> bool:
	for language in ["ru", "en"]:
		if not await _solve(language):
			return false
		await _tap("Shift")
		_game.advance(300)
		await _tap("Assign")
		var wait := _game.tr("shift.wait")
		_game.advance(799)
		if not _label("ShopGoal").contains(wait % 80):
			return false
		_game.advance(1)
		if not _label("ShopGoal").contains(wait % 79):
			printerr("Stale forecast after assigning echo: ", _label("ShopGoal"))
			return false
		_game.advance(59199)
		if not _label("EchoProgress").contains(GameText.minutes(15)):
			return false
		_game.advance(1)
		if _game.state.echo_ms != 60000 or not _remaining(language):
			return false
		await _tap("Done")
	return true
