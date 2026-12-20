extends "res://tests/playtests/orchestra_case.gd"

var events := PackedStringArray()


func test_mark_equal_prices_language_cancellation_and_free_case(tree: SceneTree) -> bool:
	return await each_size(tree, _compare)


func test_all_paths_keep_both_concerts_manual(tree: SceneTree) -> bool:
	return await each_size(tree, _paths)


func test_disk_relaunch_freezes_the_exact_wallet_and_drops_the_goal(tree: SceneTree) -> bool:
	return await each_size(tree, _relaunch)


func test_extra_purchases_recalculate_the_remaining_time(tree: SceneTree) -> bool:
	return await each_size(tree, _extras)


func _compare() -> bool:
	for variant in [false, true]:
		await launch(variant, 25830)
		var before := trial.state.snapshot()
		if not fits() or not await _gestures() or not await _case_and_exit():
			return false
		await tap("Goal")
		if (
			not trial.deck.goal
			or not _forecast(variant, "3:00", "3:00")
			or not button("Goal").accessibility_name.contains(trial.tr("orchestra.unmark"))
		):
			return false
		var point := trial.deck._forecast.get_global_rect().get_center()
		for down in [true, false]:
			var event := InputEventScreenTouch.new()
			event.pressed = down
			event.position = point
			viewport.push_input(event, true)
		var other := "en" if language == "ru" else "ru"
		await switch_locale(other)
		advance(3600000)
		if (
			trial.options.language != other
			or not _forecast(variant, "3:00", "3:00")
			or trial.state.snapshot() != before
			or not fits()
		):
			return false
		await tap("Goal")
		if (
			trial.deck.goal
			or trial.deck._heading.is_visible_in_tree()
			or trial.state.snapshot() != before
		):
			return false
	return true


func _gestures() -> bool:
	var before := trial.state.snapshot()
	for id in ["ReelWorkshop", "Goal"]:
		touch(id, true)
		touch(id, false, 0, true)
		touch(id, true)
		var drag := InputEventScreenDrag.new()
		drag.relative = Vector2.RIGHT * 45
		drag.position = button(id).get_global_rect().get_center() + drag.relative
		viewport.push_input(drag, true)
		touch(id, false)
		touch(id, true)
		var other := "Goal" if id == "ReelWorkshop" else "ReelWorkshop"
		touch(other, true, 1)
		touch(other, false, 1)
		touch(id, false)
		touch(id, true)
		trial.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		trial.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		touch(id, false)
	await settle()
	return not trial.deck.goal and trial.state.snapshot() == before


func _case_and_exit() -> bool:
	var before := trial.state.snapshot()
	await tap("Case")
	if not button("Call0").is_visible_in_tree():
		return false
	await tap("BellPhoto")
	await tap("CasesBack")
	await tap("Leave")
	if not button("Resume").is_visible_in_tree() or trial.state.snapshot() != before:
		return false
	await tap("Resume")
	return trial.deck.is_visible_in_tree() and trial.state.snapshot() == before


func _forecast(active: bool, first: String, second := "") -> bool:
	var view := trial.deck
	if not active:
		return not view._times.is_visible_in_tree()
	var expected := (
		trial.tr("orchestra.current" if second.is_empty() else "orchestra.save") + "   " + first
	)
	if not second.is_empty():
		expected += "\n" + trial.tr("orchestra.buy") + "   " + second
	return (
		view._times.is_visible_in_tree()
		and view._heading.text == trial.tr("orchestra.time")
		and view._times.text == expected
		and view._times.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and view._heading.mouse_filter == Control.MOUSE_FILTER_IGNORE
	)


func _paths() -> bool:
	for variant in [false, true]:
		for late in [false, true]:
			for dial in [false, true]:
				await launch(variant, 30000 if late else 360)
				events.clear()
				trial.action.connect(_record)
				if not await _decision(variant, late, dial) or not await _pay(late, dial):
					printerr("R74 B=", variant, " late=", late, " dial=", dial, " events=", events)
					return false
	return true


func _record(kind: String, room: String) -> void:
	events.append(kind + " " + room)


func _decision(variant: bool, late: bool, dial: bool) -> bool:
	await tap("Goal")
	var state := trial.state
	if (
		not button("ReelKitchen").disabled
		or not button("ReelKitchen").text.contains(GameText.balance(36000))
		or not button("ReelWorkshop").text.contains("360")
		or not _forecast(variant, "1:47" if late else "10:31", "1:49" if late else "10:16")
	):
		return false
	if dial:
		await tap("ReelWorkshop")
		advance(499)
		await tap("ReelWorkshop")
		if (
			not _forecast(variant, "1:49" if late else "10:16")
			or state.reels.level("workshop") != 1
			or state.fear != (29640 if late else 0)
			or state.income() != 58.5
			or trial.deck.art._level != 1
			or trial.deck.art._tick != 2
		):
			return false
	await tap("Skip")
	return (
		fits()
		and trial._house.is_visible_in_tree()
		and button("Shelf").is_visible_in_tree()
		and not trial._header.is_visible_in_tree()
		and state.echo == "kitchen"
		and not state.letter
		and not state.radio_letter
		and state.reels.level("kitchen") == 4
	)


func _pay(late: bool, dial: bool) -> bool:
	var state := trial.state
	var expected := (16.5 if dial else 45.5) if late else (36.0 if dial else 11.5)
	if state.fear != 36000 + expected or not trial.deck.goal:
		return false
	await tap("WorkshopDoor")
	if not trial._workshop.is_visible_in_tree() or trial._header.is_visible_in_tree():
		return false
	await tap("Shelf")
	await tap("Goal")
	if trial.deck.goal or state.fear != 36000 + expected or state.reels.level("kitchen") != 4:
		return false
	await tap("ReelKitchen")
	if state.fear != expected or state.reels.level("kitchen") != 5 or not fits():
		return false
	advance(499)
	await tap("ReelKitchen")
	if events[-1] != "buy kitchen":
		return false
	advance(1)
	await tap("ReelKitchen")
	return (
		events[-1] == "listen kitchen"
		and trial.deck.art._level == 5
		and state.reels.selected == "kitchen"
		and state.fear == expected
		and state.echo == "kitchen"
		and not state.letter
	)


func _relaunch() -> bool:
	await launch(true, 30000, true)
	await switch_locale(language)
	await tap("Goal")
	await tap("ReelWorkshop")
	var before := trial.state.snapshot()
	await launch(false, 30000, true)
	if trial.state.fear != 30000 or trial.state.reels.level("workshop") != 0:
		return false
	await launch(true, 30000, true)
	if trial.deck.goal or trial.state.snapshot() != before or trial.options.language != language:
		return false
	await tap("Skip")
	await tap("Shelf")
	await tap("ReelKitchen")
	before = trial.state.snapshot()
	await launch(true, 30000, true)
	if trial.state.snapshot() != before or trial.state.fear != 16.5:
		return false
	await tap("Leave")
	await tap("NewTrial")
	await tap("Start360")
	return (
		trial.state.fear == 360
		and trial.state.reels.level("workshop") == 0
		and trial.state.reels.level("kitchen") == 4
	)


func _extras() -> bool:
	await launch(true, 30000)
	await tap("Goal")
	await tap("ReelWorkshop")
	advance(500)
	await tap("ReelWorkshop")
	if not _forecast(true, "2:05") or trial.state.fear != 28200:
		return false
	var before := trial.state.snapshot()
	await tap("HearWorkshop")
	await tap("Leave")
	await tap("Resume")
	return trial.state.snapshot() == before and not trial.deck.goal


func test_free_concert_and_dial_have_different_audio(tree: SceneTree) -> bool:
	return await each_size(tree, _audio)


func _audio() -> bool:
	await launch(true)
	await tap("ReelWorkshop")
	advance(500)
	await tap("Skip")
	await tap("Shelf")
	await tap("ReelKitchen")
	advance(500)
	if trial.deck._sound.stream != null:
		return false
	var wallet := trial.state.fear
	AudioServer.set_bus_mute(0, false)
	await tap("HearWorkshop")
	var dial := trial.deck._sound.stream as AudioStreamWAV
	await tap("ReelKitchen")
	var concert := trial.deck._sound.stream as AudioStreamWAV
	AudioServer.set_bus_mute(0, true)
	return (
		not trial.deck.goal
		and dial != null
		and concert != null
		and dial.data.size() > 0
		and concert.data.size() > dial.data.size()
		and trial.state.fear == wallet
		and trial.state.reels.selected == "kitchen"
	)
