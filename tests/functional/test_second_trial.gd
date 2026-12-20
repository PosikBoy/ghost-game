extends "res://tests/playtests/second_case.gd"


func test_cup_or_needle_then_screwdrivers(tree: SceneTree) -> bool:
	return await each_size(tree, _compare)


func _compare() -> bool:
	for variant_b in [false, true]:
		await launch(variant_b)
		if not await _start(variant_b) or not await _cup():
			printerr("Second trial cup route failed, B = ", variant_b)
			return false
		await launch(variant_b)
		if not _cancel_purchase() or not await _workshop():
			printerr("Second trial workshop route failed, B = ", variant_b)
			return false
	return true


func _start(variant_b: bool) -> bool:
	if (
		trial.show_next != variant_b
		or _game.options.language != language
		or not _hint(variant_b)
		or not _shelf(4800, 20.5, 2, 0)
	):
		return false
	var before := _game.state.snapshot()
	if variant_b:
		var art := _game.find_child("SecondArt", true, false) as Control
		var point := art.get_global_rect().get_center()
		_touch(point, true)
		_touch(point, false)
		if not art.is_visible_in_tree() or _game.state.snapshot() != before:
			return false
	var other := "en" if language == "ru" else "ru"
	await _language("English" if other == "en" else "Russian")
	await settle()
	return (
		_game.options.language == other
		and _game.state.snapshot() == before
		and _hint(variant_b)
		and _offer("Kitchen", "reel.kitchen.3", 4800, 32.5)
		and _offer("Workshop", "reel.workshop.1", 360, 22.5)
	)


func _hint(expected: bool) -> bool:
	var row := _game.find_child("SecondHint", true, false) as Control
	if not expected:
		return (
			not row.is_visible_in_tree()
			or (
				not row.get_node("SecondArt").is_visible_in_tree()
				and row.get_node("SecondText").text.is_empty()
			)
		)
	var label := _game.find_child("SecondText", true, false) as Label
	return (
		row.is_visible_in_tree()
		and label.is_visible_in_tree()
		and label.text == _game.tr("second.next")
	)


func _shelf(balance: int, rate: float, kitchen: int, workshop: int) -> bool:
	var state := _game.state
	return (
		_isolated(state)
		and state.fear == balance
		and state.income() == rate
		and state.reels.level("kitchen") == kitchen
		and state.reels.level("workshop") == workshop
		and state.echo == "kitchen"
		and state.echo_ms == 0
		and not state.letter
		and _game._header.is_visible_in_tree()
		and _game._header.points == balance
		and _game._header._rate.is_visible_in_tree()
		and _game._header._rate.text == GameText.rate(rate)
		and _button("CloseReels").is_visible_in_tree()
	)


func _offer(room: String, key: String, cost: int, forecast: float) -> bool:
	var button := _button("Reel" + room)
	var rate := (button.get_node("Forecast") as Label).text.replace("\n", " ")
	return (
		button.is_visible_in_tree()
		and button.disabled == (_game.state.fear < cost)
		and (button.get_node("Item") as Label).text == _game.tr(key)
		and (button.get_node("Price") as Label).text == str(cost)
		and rate == GameText.rate(_game.state.income()) + " → " + GameText.rate(forecast)
	)


func _cancel_purchase() -> bool:
	var before := _game.state.snapshot()
	for id in ["ReelKitchen", "ReelWorkshop"]:
		var button := _button(id) as ActionButton
		var point := button.get_global_rect().get_center()
		_touch(point, true)
		if not button.is_held():
			return false
		_touch(point, false, true)
		_touch(point, true)
		_drag(point + Vector2.UP * 65, Vector2.UP * 65)
		_touch(point, false)
	return _game.state.snapshot() == before


func _cup() -> bool:
	await tap("ReelKitchen")
	if not _shelf(0, 32.5, 3, 0) or not _hint(false) or not _button("ReelWorkshop").disabled:
		return false
	await tap("CloseReels")
	if not _room("kitchen"):
		return false
	var before := _game.state.snapshot()
	_touch(_lamp(), true)
	_touch(_lamp(), false)
	trial.advance(60000)
	if before != _game.state.snapshot():
		return false
	await _tap("SecondVisit")
	if not _room("workshop"):
		return false
	await _tap("SecondVisit")
	await tap("SecondShelf")
	return _shelf(0, 32.5, 3, 0) and _button("ReelKitchen").disabled and _hint(false)


func _workshop() -> bool:
	await tap("ReelWorkshop")
	if not _shelf(4440, 22.5, 2, 1):
		return false
	trial.advance(499)
	await _tap("ReelWorkshop")
	if (
		not _shelf(4440, 22.5, 2, 1)
		or not _hint(false)
		or not _offer("Workshop", "reel.workshop.2", 1440, 26.5)
	):
		return false
	await tap("CloseReels")
	if not _room("workshop") or not await _free_case():
		return false
	await tap("SecondShelf")
	if not _shelf(4440, 22.5, 2, 1) or not _hint(false) or not _button("ReelKitchen").disabled:
		return false
	return await _screwdrivers()


func _screwdrivers() -> bool:
	trial.advance(1)
	await tap("ReelWorkshop")
	if not _shelf(3000, 26.5, 2, 2) or not _button("ReelWorkshop").disabled:
		return false
	await tap("CloseReels")
	if not _room("workshop"):
		return false
	await tap("SecondShelf")
	return _shelf(3000, 26.5, 2, 2) and _hint(false)


func _room(expected: String) -> bool:
	return (
		_game.state.room == expected
		and not _game._header.is_visible_in_tree()
		and not _game._header._rate.is_visible_in_tree()
		and _button("SecondShelf").is_visible_in_tree()
		and _button("SecondVisit").is_visible_in_tree()
		and _button("Journal").is_visible_in_tree()
	)


func _free_case() -> bool:
	var before := _game.state.snapshot()
	await _tap("Journal")
	if not _button("Bells").is_visible_in_tree():
		return false
	await _tap("Bells")
	var call := _button("Call0")
	if not call or not call.is_visible_in_tree() or _game.state.snapshot() != before:
		return false
	await _tap("CasesBack")
	await tap("JournalBack")
	return _room("workshop") and _game.state.snapshot() == before


func _isolated(state: GameState) -> bool:
	var copy := GameState.new()
	var data := state.snapshot()
	return (
		_game.session.saves == null
		and _game.profile.is_empty()
		and AudioServer.is_bus_mute(0)
		and state.elapsed_ms == 0
		and copy.restore(data)
		and copy.snapshot() == data
	)
