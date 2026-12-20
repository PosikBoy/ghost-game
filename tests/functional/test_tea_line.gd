extends "res://tests/functional/episode_case.gd"


func test_free_tea_and_rehearsal(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _free)


func test_income_and_mail_during_tea(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _income)


func _start() -> void:
	var state := _game.state
	_game.time_source = func() -> int: return 1000000
	_game.options.large = true
	state.stage = 3
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	_game.enter("workshop")
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame


func _free() -> bool:
	await _start()
	var state := _game.state
	var glass := _button("Tea").get_global_rect()
	var deck := _button("Reels").get_global_rect()
	if glass.size.y < 48 or glass.size.x < 48 or glass.grow(8).intersects(deck):
		return false
	_touch(glass.get_center(), true)
	_touch(deck.get_center(), true, false, 1)
	_touch(deck.get_center(), false, false, 1)
	_touch(glass.get_center(), false)
	await _viewport.get_tree().process_frame
	await _tap("TeaSpoon")
	if state.tea.signal_id() != "light" or state.tea.rejected != "spoon":
		return false
	await _tap("TeaPhoto")
	if not await _resume("English"):
		return false
	await _tap("TeaUndo")
	if not _game.state.tea.draft.is_empty():
		return false
	await _tap("TeaPhoto")
	await _tap("TeaSpoon")
	await _tap("TeaSend")
	if _game.state.tea.stage != 1 or _game.state.fear != 0:
		return false
	return await _quiet()


func _resume(locale: String) -> bool:
	var state := _game.state
	var expected := state.tea.snapshot()
	_game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	await _language(locale)
	await _tap("TeaClose")
	var path := (
		"user://tea-test-%d-%d-%d.json"
		% [OS.get_process_id(), Time.get_ticks_usec(), state.tea.stage]
	)
	var save := SaveGame.new(path)
	if not save.save(state, 1000000):
		return false
	var restored := GameState.new()
	var loaded := save.load_into(restored, 1000000)
	DirAccess.remove_absolute(path)
	if not loaded or expected != restored.tea.snapshot():
		return false
	_game.state = restored
	_game.refresh()
	await _viewport.get_tree().process_frame
	await _tap("Tea")
	return _button("TeaClose").is_visible_in_tree() and restored.tea.snapshot() == expected


func _quiet() -> bool:
	var state := _game.state
	for i in 2:
		await _tap("TeaRelay")
		await _tap("TeaMic")
		if not _button("TeaSend").disabled or _label("TeaFeedback") != tr("tea.loud"):
			return false
		await _tap("TeaSend")
		if state.tea.stage != 1:
			return false
		await _tap("TeaClear")
	if not _button("TeaPhoto").text.begins_with("→"):
		return false
	await _tap("TeaPhoto")
	await _tap("TeaClose")
	await _tap("House")
	await _tap("KitchenDoor")
	await _tap("Flash")
	await _tap("Tea")
	if state.fear != 1 or state.room != "kitchen" or state.tea.signal_id() != "radio":
		return false
	if not await _resume("Russian"):
		return false
	await _tap("TeaSend")
	return await _invite()


func _invite() -> bool:
	await _tap("TeaRelay")
	if _label("TeaFeedback") != tr("tea.preview.workshop") or not await _resume("English"):
		return false
	await _tap("TeaSend")
	if not await _resume("Russian"):
		return false
	var state := _game.state
	await _tap("TeaVisit")
	if state.room != "workshop" or state.tea.destination != "workshop" or state.fear != 1:
		return false
	if _label("Line") != tr("tea.meeting.workshop") or _label("Name") != tr("game.nina"):
		return false
	await _tap("Journal")
	await _tap("TeaReplay")
	await _trial_tap("TeaPhoto")
	await _trial_tap("TeaSpoon")
	await _trial_tap("TeaSend")
	var journal := _game.find_child("JournalView", true, false)
	var feedback := journal.find_child("TeaFeedback", true, false) as Label
	var alternative := feedback.text == tr("tea.meeting.kitchen")
	await _trial_tap("TeaClose")
	if not _button("TeaReplay").text.contains(tr("tea.place.workshop")):
		return false
	await _tap("JournalBack")
	return alternative and state.tea.destination == "workshop" and state.fear == 1


func _trial_tap(id: String) -> void:
	var journal := _game.find_child("JournalView", true, false)
	var button := journal.find_child(id, true, false) as Button
	var point := button.get_global_rect().get_center()
	_touch(point, true)
	_touch(point, false)
	await _viewport.get_tree().process_frame


func _income() -> bool:
	await _start()
	var state := _game.state
	state.spoon = true
	state.radio = true
	state.assign_echo("workshop")
	state.elapsed_ms = 899000
	state.radio_ms = 899000
	_game.refresh()
	await _viewport.get_tree().process_frame
	await _tap("Tea")
	await _tap("TeaReveal")
	await _tap("TeaSend")
	await _tap("TeaPhoto")
	var offer := _game.find_child("TeaOffer", true, false) as Label
	if offer.is_visible_in_tree() or state.fear != 0:
		return false
	_game.advance(60000)
	if state.fear != 540 or not state.radio_letter or not offer.is_visible_in_tree():
		return false
	await _tap("Journal")
	await _tap("JournalBack")
	if (
		state.tea.draft != PackedStringArray(["photo"])
		or not _button("TeaSend").is_visible_in_tree()
	):
		return false
	await _tap("TeaSend")
	await _tap("TeaPhoto")
	await _tap("TeaSpoon")
	if _label("TeaFeedback") != tr("tea.preview.kitchen"):
		return false
	await _tap("TeaSend")
	await _tap("TeaVisit")
	return (
		state.room == "kitchen"
		and state.tea.destination == "kitchen"
		and state.fear == 540
		and _label("Line") == tr("tea.meeting.kitchen")
	)
