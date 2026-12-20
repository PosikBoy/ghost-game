extends "res://tests/functional/episode_case.gd"


func test_free_tea_and_rehearsal(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _free)


func test_income_and_mail_during_tea(tree: SceneTree) -> bool:
	for language in ["ru", "en"]:
		for radio in [false, true]:
			if not await _at_all_sizes(tree, _income.bind(language, radio)):
				printerr("Tea route failed in ", language, ", radio installed: ", radio)
				return false
	return true


func _start() -> void:
	var state := _game.state
	_game.time_source = func() -> int: return 1000000
	_game.options.large = true
	_game.options.reduced = true
	state.stage = 3
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	_game.enter("workshop")
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame


func test_tea_explains_the_first_light_once(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _first_light)


func _first_light() -> bool:
	await _start()
	_game.set_language("ru")
	await _tap("Tea")
	if (
		_label("TeaFree") != tr("tea.free")
		or _label("TeaFeedback") != tr("tea.first_light")
		or _button("TeaPhoto").disabled
		or _button("TeaSpoon").disabled
		or not _game.state.tea.draft.is_empty()
	):
		return false
	_game.set_language("en")
	if _label("TeaFeedback") != tr("tea.first_light") or not await _resume("Russian"):
		return false
	if _label("TeaFeedback") != tr("tea.call_hint"):
		return false
	await _tap("TeaPhoto")
	if _label("TeaFeedback") != tr("tea.radio"):
		return false
	await _tap("TeaSpoon")
	await _tap("TeaSend")
	return _game.state.tea.stage == TeaRoute.Stage.QUIET and _game.state.fear == 0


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
	if (
		not state.tea.rejected.is_empty()
		or state.tea.signal_id() != "radio"
		or _label("TeaFeedback") != tr("tea.to_knock")
		or not await _resume("English")
		or _label("TeaFeedback") != tr("tea.radio")
	):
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
	if (
		_game.options.language != ("en" if locale == "English" else "ru")
		or state.tea.snapshot() != expected
	):
		return false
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


func _income(language: String, radio: bool) -> bool:
	await _start()
	var state := _game.state
	# Without radio the lamp earns 1/s. With radio the kitchen earns 3/s and the workshop 6/s.
	state.spoon = radio
	state.radio = radio
	state.assign_echo("workshop")
	state.elapsed_ms = 899000
	state.radio_ms = 899000
	_game.set_language(language)
	await _viewport.get_tree().process_frame
	await _tap("Tea")
	await _tap("TeaReveal")
	await _tap("TeaSend")
	await _tap("TeaPhoto")
	if state.fear != 0 or not await _cross_price(radio):
		return false
	_game.advance(20000)
	if not state.radio_letter:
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
	if _label("TeaFeedback") != tr("tea.preview.kitchen") or not _guard_invitation():
		return false
	await _tap("TeaSend")
	await _tap("TeaVisit")
	return (
		state.room == "kitchen"
		and state.tea.destination == "kitchen"
		and state.fear == (540 if radio else 180)
		and _label("Line") == tr("tea.meeting.kitchen")
	)


func _cross_price(radio: bool) -> bool:
	var state := _game.state
	var route := state.tea.snapshot()
	var price := 360 if radio else 160
	_game.advance(39999 if radio else 159999)
	if floori(state.fear) != price - 1 or state.tea.snapshot() != route:
		return false
	_game.advance(1)
	await _viewport.get_tree().process_frame
	if (
		state.fear != price
		or state.tea.snapshot() != route
		or _button("TeaSend").disabled
		or _label("TeaFree") != tr("tea.free")
		or _game.find_child("TeaOffer", true, false) != null
	):
		return false
	var before := state.snapshot()
	await _tap("TeaClose")
	await _tap("Reels")
	var offer := _button("ReelWorkshop")
	var tag := offer.find_child("Price", true, false) as Label
	if not tag.is_visible_in_tree() or tag.text != str(price) or offer.disabled:
		return false
	await _tap("CloseReels")
	await _tap("Tea")
	return state.snapshot() == before and _button("TeaSend").is_visible_in_tree()


func _guard_invitation() -> bool:
	# Revealing the invitation would replace the kitchen route with the workshop route.
	var before := _game.state.snapshot()
	for id in ["TeaSend", "TeaClear", "TeaUndo", "TeaReveal"]:
		var other := "TeaClear" if id == "TeaSend" else "TeaSend"
		if not _second_touch(other, id) or not _drag_out(id) or _game.state.snapshot() != before:
			printerr("Tea invitation changed after a canceled gesture on ", id)
			return false
	for id in ["TeaClear", "TeaSend"]:
		var button := _button("TeaSend")
		var point := button.get_global_rect().get_center()
		var delta := Vector2.UP * 60
		_touch(point, true)
		_drag(point + delta, delta)
		var second := _button(id).get_global_rect().get_center()
		_touch(second, true, false, 1)
		_touch(second, false, false, 1)
		_touch(point + delta, false)
		if _game.state.snapshot() != before:
			printerr("Second finger changed a draft during a drag on ", id)
			return false
	for id in ["Settings", "Journal"]:
		if not _second_touch(id, "TeaSend") or _game.state.snapshot() != before:
			printerr("TeaSend ignored a held ", id)
			return false
	return true


func _second_touch(first: String, second: String) -> bool:
	var button := _button(first) as ActionButton
	var origin := button.get_global_rect().get_center()
	var target := _button(second).get_global_rect().get_center()
	_touch(origin, true)
	_touch(target, true, false, 1)
	_touch(target, false, false, 1)
	var held := button.is_held()
	_touch(origin, false, true)
	return held


func _drag_out(id: String) -> bool:
	var button := _button(id) as ActionButton
	var point := button.get_global_rect().get_center()
	var delta := Vector2.UP * (button.size.y / 2 + 2)
	_touch(point, true)
	var held := button.is_held()
	_drag(point + delta, delta)
	_drag(point, -delta)
	_touch(point, false)
	return held and not button.is_held()
