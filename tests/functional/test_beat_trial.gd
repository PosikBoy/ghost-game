extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/beat_trial.gd")
const A := preload("res://tests/playtests/beat_a.tscn")
const B := preload("res://tests/playtests/beat_b.tscn")

var _trial: Trial
var _variant_b := false
var _expected: Dictionary
var _events: Array[Dictionary] = []


func test_beat_trial_listening_and_timing(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var muted := AudioServer.is_bus_mute(0)
	for size in Snapshot.SIZES:
		for language: String in ["ru", "en"]:
			for variant_b in [false, true]:
				for reduced in [false, true]:
					_variant_b = variant_b
					var ok := await _run_trial(tree, size, language, reduced)
					_viewport.free()
					if (
						not ok
						or AudioServer.is_bus_mute(0) != muted
						or TranslationServer.get_locale() != original
					):
						printerr(
							"Beat trial ",
							size,
							" ",
							language,
							" B=",
							variant_b,
							" reduced=",
							reduced
						)
						return false
	return true


func _run_trial(tree: SceneTree, size: Vector2i, language: String, reduced: bool) -> bool:
	_viewport = SubViewport.new()
	_viewport.size = size
	tree.root.add_child(_viewport)
	_trial = (B if _variant_b else A).instantiate()
	_trial.language = language
	_trial.reduced = reduced
	_viewport.add_child(_trial)
	_trial.set_process(false)
	await tree.process_frame
	await tree.process_frame
	_events.clear()
	_expected = _trial.state.snapshot()
	_expected.fear = 0.0
	_expected.room = "workshop"
	_expected.reels = {"kitchen": 5, "workshop": 5, "selected": ""}
	if not _localized(language) or not _at(0, false):
		return false
	if not _listen(0, -1) or not _cancellations() or not _listen(600, 1):
		return false
	_tap_control("Language")
	await tree.process_frame
	if not _localized("en" if language == "ru" else "ru") or not _at(600, true, 1):
		return false
	if not _listen(1200, -1):
		return false
	# Neither of the first two deadlines should interrupt the third trace.
	for ms in [1799, 1800, 2399, 2400, 2999]:
		if not _at(ms, true, -1):
			return false
	return _at(3000, false) and _return_to_workshop() and _hold() and _close()


func _localized(language: String) -> bool:
	if (
		not TranslationServer.get_locale().begins_with(language)
		or _trial.deck._title.is_visible_in_tree()
	):
		return false
	for room: String in ReelDeck.ROOMS:
		var row := _trial.deck._offers[room]
		var key := "beat." + room
		var text := _trial.tr(key)
		var caption := row.get_node("Room") as Label
		if text == key or caption.text != text or not row.accessibility_name.contains(text):
			return false
	return true


func _center(id: String) -> Vector2:
	var button := _trial.find_child(id, true, false) as Button
	return button.get_global_rect().get_center()


func _tap_control(id: String) -> void:
	var point := _center(id)
	_touch(point, true)
	_touch(point, false)


func _at(ms: int, highlighted: bool, side := 0) -> bool:
	if _trial.state.elapsed_ms < ms:
		_trial.advance(ms - _trial.state.elapsed_ms)
	_expected.elapsed_ms = ms
	var art := _trial.art
	var ok: bool = (
		not _trial.finished
		and AudioServer.is_bus_mute(0)
		and _trial.state.snapshot() == _expected
		and _trial.events == _events
		and art.is_visible_in_tree()
		and art._room == _expected.room
		and art._highlighted == highlighted
		and art.side == (side if _variant_b else 0)
		and art._tick == (2 if _trial.reduced else floori(ms / 100.0))
	)
	if not ok:
		printerr(
			"Beat t=",
			ms,
			" side=",
			art.side,
			" trace=",
			art._highlighted,
			" events=",
			_trial.events
		)
	return ok


func _listen(ms: int, side: int, room := "workshop") -> bool:
	if _trial.state.elapsed_ms < ms:
		_trial.advance(ms - _trial.state.elapsed_ms)
	_tap_control("Reel" + room.capitalize())
	return _played(ms, side, room)


func _played(ms: int, side: int, room: String) -> bool:
	_events.append({"room": room, "ms": ms})
	_expected.room = room
	_expected.reels.selected = room
	return _at(ms, true, side)


func _cancellations() -> bool:
	if not _at(300, true, -1):
		return false
	var point := _center("ReelWorkshop")
	_touch(point, true)
	_touch(point, false, true)
	if not _at(300, true, -1):
		return false
	var offset := Vector2(26, 0)
	_touch(point, true)
	_drag(point + offset, offset)
	_drag(point, -offset)
	_touch(point, false)
	return _at(300, true, -1)


func _return_to_workshop() -> bool:
	return (
		_listen(3200, 0, "kitchen")
		and _at(3600, true)
		and _listen(3700, 1)
		and _listen(4100, -1)
		and _listen(4600, 1)
	)


func _hold() -> bool:
	var point := _center("ReelWorkshop")
	var other := _center("ReelKitchen")
	_touch(point, true)
	_touch(other, true, false, 1)
	_touch(other, false, false, 1)
	_touch(point, false)
	if not _at(5200, true, 1):
		return false
	_touch(point, true)
	if not _at(6400, false) or not _at(7000, false):
		return false
	_touch(point, false)
	return _played(7000, -1, "workshop")


func _close() -> bool:
	var point := _center("ReelKitchen")
	_tap_control("CloseReels")
	_trial.advance(2000)
	_touch(point, true)
	_touch(point, false)
	return _trial.finished and _trial.events == _events and _trial.state.snapshot() == _expected
