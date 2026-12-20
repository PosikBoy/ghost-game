extends "res://tests/playtests/both_case.gd"

var events := PackedStringArray()


func test_single_price_threshold_and_free_reading(tree: SceneTree) -> bool:
	return await each_size(tree, _threshold)


func test_guard_each_order_and_manual_concerts(tree: SceneTree) -> bool:
	return await each_size(tree, _orders)


func test_relaunch_credits_time_once_and_preserves_choice(tree: SceneTree) -> bool:
	return await each_size(tree, _persistence)


func _threshold() -> bool:
	for variant in [false, true]:
		await launch(variant)
		var state := trial.state
		if (
			not fits()
			or state.fear != 77850
			or state.income() != 86.5
			or not state.letter
			or state.letter_read
			or not _offer("Kitchen", 134.5)
			or not _offer("Workshop", 118.5)
			or not _total(variant)
		):
			return false
		state.fear = 71999.5
		trial._present()
		if not _total(false):
			return false
		advance(6)
		if not _total(variant):
			return false
		state.fear = 72000
		trial._present()
		if not _total(variant):
			return false
		if not await _read_and_exit(state):
			return false
	return true


func _read_and_exit(state: GameState) -> bool:
	await settle()
	var before := state.snapshot()
	var point := trial._total.get_global_rect().get_center()
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.pressed = down
		event.position = point
		viewport.push_input(event, true)
	if state.snapshot() != before or not trial.deck.is_visible_in_tree():
		return false
	await tap("Journal")
	before.letter_read = true
	if not _reading() or state.snapshot() != before:
		return false
	await tap("JournalBack")
	await tap("LeaveShelf")
	if not _left() or state.snapshot() != before:
		return false
	return true


func _offer(room: String, future: float) -> bool:
	var offer := button("Reel" + room)
	return (
		not offer.disabled
		and offer.is_visible_in_tree()
		and offer.get_node("Price").text == "36000"
		and (
			offer.get_node("Forecast").text.replace("\n", " ")
			== GameText.rate(trial.state.income()) + " → " + GameText.rate(future)
		)
	)


func _total(expected: bool) -> bool:
	var label := trial._total
	if not expected:
		return label.text.is_empty() or not label.is_visible_in_tree()
	var box := label.get_global_rect()
	return (
		label.is_visible_in_tree()
		and label.text == trial.tr("both.total")
		and label.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and button("ReelKitchen").get_global_rect().end.y <= box.position.y
		and button("ReelWorkshop").get_global_rect().position.y >= box.end.y
	)


func _orders() -> bool:
	for variant in [false, true]:
		for kitchen in [false, true]:
			await launch(variant)
			events.clear()
			trial.action.connect(_record)
			if not await _gestures() or not await _concerts(kitchen):
				printerr("R65 failed ", variant, " kitchen first ", kitchen, " ", events)
				return false
	return true


func _record(kind: String, room: String) -> void:
	events.append(kind + " " + room)


func _gestures() -> bool:
	var before := trial.state.snapshot()
	for id in ["ReelKitchen", "ReelWorkshop"]:
		touch(id, true)
		if not button(id).is_held():
			return false
		touch(id, false, 0, true)
		touch(id, true)
		var drag := InputEventScreenDrag.new()
		drag.relative = Vector2.DOWN * 60
		drag.position = button(id).get_global_rect().get_center() + drag.relative
		viewport.push_input(drag, true)
		touch(id, false)
		touch(id, true)
		touch("ReelKitchen", true, 1)
		touch("ReelKitchen", false, 1)
		touch(id, false)
		touch(id, true)
		trial.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		trial.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		touch(id, false)
	await settle()
	return events.is_empty() and trial.state.snapshot() == before


func _concerts(kitchen: bool) -> bool:
	var first := "kitchen" if kitchen else "workshop"
	var last := "workshop" if kitchen else "kitchen"
	var state := trial.state
	await tap("Reel" + first.capitalize())
	if (
		state.fear != 41850
		or state.income() != (134.5 if kitchen else 118.5)
		or not _channel(first)
		or not _offer(last.capitalize(), 166.5)
		or not _total(false)
	):
		return false
	await tap("Reel" + first.capitalize())
	await tap("Reel" + last.capitalize())
	advance(499)
	await tap("Reel" + last.capitalize())
	if state.reels.level(last) != 4 or events != PackedStringArray(["buy " + first]):
		return false
	advance(9501)
	await tap("Reel" + last.capitalize())
	if state.fear != (7195 if kitchen else 7035) or state.income() != 166.5 or not _channel(last):
		return false
	advance(500)
	var before := state.fear
	for channel in [first, last]:
		await tap("Reel" + channel.capitalize())
		if not _channel(channel) or state.fear != before or not fits():
			return false
	await tap("CloseReels")
	if not _room(last) or not fits():
		return false
	await tap("LeaveRoom")
	return (
		_left()
		and state.fear == before
		and (
			events
			== PackedStringArray(
				["buy " + first, "buy " + last, "listen " + first, "listen " + last]
			)
		)
	)


func _channel(room: String) -> bool:
	var item := button("Reel" + room.capitalize())
	return (
		trial.state.reels.selected == room
		and trial.state.room == room
		and trial.state.reels.level(room) == 5
		and not item.get_node("Price").visible
		and item.get_node("Item").text == trial.tr("reel.listen")
		and trial._channel.text == trial.tr("both.channel." + room)
		and trial.deck.art._room == room
		and trial.deck.art._level == 5
		and trial.deck.art._tick == 2
	)


func _room(room: String) -> bool:
	return (
		not trial._header.is_visible_in_tree()
		and not trial.deck.is_visible_in_tree()
		and trial._channel.is_visible_in_tree()
		and _channel(room)
		and button("Shelf").is_visible_in_tree()
		and button("LeaveRoom").is_visible_in_tree()
	)


func _left() -> bool:
	return (
		not trial._main.visible
		and button("NewTrial").is_visible_in_tree()
		and button("Resume").is_visible_in_tree()
		and not trial.deck._sound.playing
	)


func _reading() -> bool:
	return (
		trial.state.letter_read
		and trial._letter._body.is_visible_in_tree()
		and trial._letter._body.text == trial.tr("game.letter_line")
	)


func _persistence() -> bool:
	await launch(true, true)
	await tap("Settings")
	await tap("Reduced")
	await tap("Back")
	await switch_locale(language)
	await tap("ReelWorkshop")
	var state := trial.state
	if not _channel("workshop"):
		return false
	var other := "en" if language == "ru" else "ru"
	await switch_locale(other)
	if not _channel("workshop") or state.fear != 41850 or trial.options.language != other:
		return false
	trial.free()
	now += 10000
	await launch(false, true)
	if trial.state.fear != 77850 or trial.state.reels.level("workshop") != 4 or not _total(false):
		return false
	await launch(true, true)
	if trial.state.fear != 43035 or trial.options.language != other or not _channel("workshop"):
		return false
	await tap("ReelKitchen")
	advance(500)
	await tap("ReelWorkshop")
	await tap("Journal")
	var checkpoint := trial.state.snapshot()
	await launch(true, true)
	if (
		trial.state.snapshot() != checkpoint
		or trial.state.echo != "kitchen"
		or not _channel("workshop")
		or not trial.state.letter_read
		or trial.state.radio_letter
	):
		return false
	return await _restart()


func _restart() -> bool:
	await tap("LeaveShelf")
	await tap("NewTrial")
	await tap("CancelReset")
	now += 10000
	await tap("Resume")
	if trial.state.fear != 7035 + 166.5 * 10.5:
		return false
	await tap("LeaveShelf")
	await tap("NewTrial")
	await tap("Reset")
	await launch(true, true)
	return (
		trial.state.fear == 77850
		and trial.state.reels.selected.is_empty()
		and trial.state.letter
		and not trial.state.letter_read
		and _total(true)
	)


func test_listener_produces_two_different_finals(tree: SceneTree) -> bool:
	return await each_size(tree, _audio)


func _audio() -> bool:
	await launch(true)
	await tap("ReelKitchen")
	advance(500)
	await tap("ReelWorkshop")
	advance(500)
	if trial.deck._sound.stream != null:
		return false
	var before := trial.state.fear
	AudioServer.set_bus_mute(0, false)
	await tap("ReelKitchen")
	var left := trial.deck._sound.stream as AudioStreamWAV
	await tap("ReelWorkshop")
	var right := trial.deck._sound.stream as AudioStreamWAV
	AudioServer.set_bus_mute(0, true)
	return (
		left != null
		and right != null
		and left.data.size() > 0
		and left.data != right.data
		and trial.state.fear == before
		and trial.state.reels.selected == "workshop"
	)
