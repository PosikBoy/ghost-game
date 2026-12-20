extends "res://tests/functional/episode_case.gd"


func test_upstairs_solution_then_radio(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _upstairs)


func _upstairs() -> bool:
	await _language("English")
	var state := _game.state
	state.stage = 3
	state.solved = true
	state.assign_echo("kitchen")
	state.add_fear(120)
	_game.refresh()
	await _game.get_tree().process_frame
	await _tap("House")
	var start := _button("Unlock").get_global_rect().get_center()
	_touch(start, true)
	_drag(start - Vector2(0, 32), Vector2(0, -32))
	_touch(start, false)
	if state.workshop_unlocked or state.fear != 120:
		return false
	await _tap("Unlock")
	if (
		state.room != "workshop"
		or state.fear != 0
		or _button("Reply").text != _game.tr("radio.reply_free")
	):
		return false
	await _tap("Reply")
	if not _empty_request():
		return false
	await _tap("Radio")
	await _tap("Knock")
	await _tap("Send")
	if state.semyon.mistakes != 1 or state.radio_solved:
		return false
	await _tap("Knock")
	await _tap("Radio")
	await _tap("Send")
	if state.radio or not state.radio_solved or not _label("Line").contains("03:17"):
		return false
	return await _transfer_echo()


func _transfer_echo() -> bool:
	var state := _game.state
	_game.advance(110000)
	await _viewport.get_tree().process_frame
	await _tap("BuyRadio")
	if state.income() != 5.5 or state.fear != 5:
		return false
	await _tap("Shift")
	await _tap("Assign")
	await _tap("Done")
	_game.advance(500)
	await _tap("House")
	await _tap("KitchenDoor")
	return (
		state.room == "kitchen"
		and state.echo_ms == 110000
		and state.radio_ms == 500
		and state.income() == 7.0
	)


func test_free_receiver_and_later_automation(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _receiver)


func _receiver() -> bool:
	_game.options.large = true
	_game.options.reduced = true
	await _language("Russian")
	var state := _game.state
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.assign_echo("kitchen")
	state.add_fear(120)
	_game.refresh()
	await _viewport.get_tree().process_frame
	await _tap("House")
	await _tap("Unlock")
	if not _free_entry():
		printerr("Receiver and reply must be free at zero: ", _label("Hint"))
		return false

	var body := _button("Receiver").get_global_rect()
	var point := body.position + body.size * Vector2(0.25, 0.5)
	_touch(point, true)
	_drag(point + Vector2.UP * 30, Vector2.UP * 30)
	_drag(point, Vector2.DOWN * 30)
	_touch(point, false)
	_touch(point, true)
	_touch(point, false, true)
	if not _free_entry():
		printerr("Canceled or dragged receiver tap opened the request")
		return false
	_touch(point, true)
	if not _free_entry():
		printerr("Receiver should open only on release")
		return false
	_touch(point, false)
	await _viewport.get_tree().process_frame
	if not _empty_request():
		return false
	var request := _label("Line")
	await _tap("Leave")
	await _tap("Reply")
	if not _empty_request() or _label("Line") != request:
		printerr("Both entries should open the same unanswered request")
		return false
	return await _correct_after_return()


func _free_entry() -> bool:
	var receiver := _button("Receiver")
	var buy := _button("BuyRadio")
	var rect := receiver.get_global_rect()
	return (
		_game.state.room == "workshop"
		and _game.state.fear == 0
		and _game.state.semyon.draft.is_empty()
		and receiver.is_visible_in_tree()
		and not receiver.disabled
		and rect.size.x >= 48
		and rect.size.y >= 48
		and _game.workshop.get_global_rect().encloses(rect)
		and receiver.get_rect().encloses(_game.workshop.receiver_bounds())
		and not rect.grow(8).intersects(_button("WorkshopPipe").get_global_rect())
		and _button("Reply").is_visible_in_tree()
		and not _button("Reply").disabled
		and buy.disabled
		and _label("AutoRepeatPrice") == "160"
		and buy.text.contains(tr("radio.buy"))
		and _button("Reply").text == _game.tr("radio.reply_free")
		and not _label("Hint").contains("→")
	)


func _empty_request() -> bool:
	return (
		_game.state.fear == 0
		and _game.state.semyon.draft.is_empty()
		and _empty_slots()
		and _button("Send").is_visible_in_tree()
		and _button("Send").disabled
		and _button("Radio").is_visible_in_tree()
		and not _button("Radio").text.begins_with("→")
		and not _button("Knock").text.begins_with("→")
	)


func _correct_after_return() -> bool:
	var state := _game.state
	await _tap("Radio")
	await _tap("Knock")
	await _tap("Send")
	if not _empty_request() or state.semyon.mistakes != 1 or _label("Line") != tr("radio.reverse"):
		return false
	await _tap("Knock")
	await _language("English")
	if (
		state.semyon.draft != PackedStringArray(["knock"])
		or not _button("Slot1").text.contains("Knock")
	):
		return false
	await _tap("Leave")
	await _tap("House")
	await _tap("KitchenDoor")
	if state.room != "kitchen" or not state.nina.draft.is_empty():
		return false
	_game.advance(2000)
	await _tap("House")
	await _tap("WorkshopDoor")
	await _tap("Receiver")
	if (
		state.semyon.draft != PackedStringArray(["knock"])
		or not _button("Radio").is_visible_in_tree()
	):
		return false
	await _tap("Radio")
	await _tap("Send")
	if not state.radio_solved or state.radio or state.fear != 3 or state.echo_ms != 2000:
		return false
	return await _replay_and_buy()


func _replay_and_buy() -> bool:
	var state := _game.state
	var before := state.snapshot()
	var stamp := _label("Hint")
	if not stamp.contains("03:17") or not _button("Inspect").is_visible_in_tree():
		return false
	await _tap("Reply")
	await _tap("Knock")
	await _tap("Radio")
	if state.semyon.draft != PackedStringArray(["knock", "radio"]):
		return false
	await _tap("Send")
	if state.snapshot() != before or _label("Hint") != stamp:
		printerr("The repeated answer must not issue another reward")
		return false
	await _tap("House")
	await _tap("KitchenDoor")
	await _tap("Shift")
	await _tap("Assign")
	await _tap("Done")
	await _tap("House")
	await _tap("WorkshopDoor")
	_game.advance(157000)
	await _viewport.get_tree().process_frame
	if state.fear != 160 or state.income() != 1 or state.echo_ms != 2000:
		return false
	await _tap("BuyRadio")
	return (
		state.radio
		and state.radio_solved
		and state.fear == 0
		and state.income() == 5
		and state.radio_ms == 0
		and state.echo_ms == 2000
		and not _button("BuyRadio").is_visible_in_tree()
		and _label("Hint") == stamp
	)
