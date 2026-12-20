extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/dial_trial.gd")
const A := preload("res://tests/playtests/dial_a.tscn")
const B := preload("res://tests/playtests/dial_b.tscn")

var _trial: Trial
var _variant_b := false
var _reduced := false
var _expected_taps: Array[int] = []
var _initial: Dictionary


func test_dial_feedback_and_manual_impulses(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var muted := AudioServer.is_bus_mute(0)
	for size in Snapshot.SIZES:
		for language: String in ["ru", "en"]:
			for variant_b in [false, true]:
				for reduced in [false, true]:
					_variant_b = variant_b
					_reduced = reduced
					var ok := await _launch(tree, size, language)
					_viewport.free()
					if (
						not ok
						or AudioServer.is_bus_mute(0) != muted
						or TranslationServer.get_locale() != original
					):
						printerr(
							"Dial trial ",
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


func _launch(tree: SceneTree, size: Vector2i, language: String) -> bool:
	_viewport = SubViewport.new()
	_viewport.size = size
	tree.root.add_child(_viewport)
	_trial = (B if _variant_b else A).instantiate()
	_viewport.add_child(_trial)
	_trial.set_process(false)
	_game = _trial.game
	_game.set_language(language)
	if _game.options.reduced or _game.is_processing():
		return false
	_game.options.reduced = _reduced
	_game.refresh()
	await tree.process_frame
	await tree.process_frame
	_expected_taps.clear()
	_initial = _game.state.snapshot()
	if not _start() or not _sample() or not await _phases():
		return false
	if not await _restart_timer(language) or not _hold():
		return false
	return await _leave_and_return()


func _start() -> bool:
	return (
		_game.profile.is_empty()
		and _game.session.saves == null
		and _game.options.large
		and AudioServer.is_bus_mute(0)
		and _game.state.room == "workshop"
		and _game.state.radio_solved
		and _game.state.radio
		and _game.state.income() == 5.0
		and _trial.palm.mouse_filter == Control.MOUSE_FILTER_IGNORE
		and _game.state.elapsed_ms == 0
		and _at(0, false)
	)


# The sample and hold repeats earn normal impulses, but neither counts as another tap.
func _at(ms: int, manual: bool, hold_repeats := 0, held_tuning := false) -> bool:
	var state := _game.state
	if state.elapsed_ms < ms:
		_trial.advance(ms - state.elapsed_ms)
	var automatic := not _reduced and ms % 2000 < 500
	var impulses := int(ms >= 2050) + _expected_taps.size() + hold_repeats
	var balance := 5.0 * ms / 1000.0 + 1.25 * impulses
	var ok := (
		state.elapsed_ms == ms
		and is_equal_approx(state.fear, balance)
		and _game.workshop._lit == (automatic or manual or held_tuning)
		and _trial.palm.visible == (_variant_b and manual)
		and _trial.sample_at == (2050 if ms >= 2050 else -1)
		and _trial.taps == _expected_taps
	)
	if not ok:
		printerr(
			"Dial t=",
			ms,
			" balance=",
			state.fear,
			" lit=",
			_game.workshop._lit,
			" palm=",
			_trial.palm.visible,
			" sample=",
			_trial.sample_at,
			" taps=",
			_trial.taps
		)
	return ok


func _sample() -> bool:
	for ms in [499, 500, 1999, 2000, 2049]:
		if not _at(ms, false):
			return false
	return _at(2050, true) and _at(2449, true) and _at(2450, false) and _at(2500, false)


func _tune() -> void:
	_expected_taps.append(_game.state.elapsed_ms)
	await _tap("Flash")


func _phases() -> bool:
	for ms in [4050, 6100, 8800]:
		if not _at(ms, false):
			return false
		await _tune()
		if not _at(ms, true) or not _at(ms + 399, true) or not _at(ms + 400, false):
			return false
	return true


func _restart_timer(language: String) -> bool:
	_trial.advance(100)
	await _tune()
	if not _at(9500, true):
		return false
	await _tune()
	if not _at(9700, true) or not _at(9899, true) or not _at(9900, false):
		return false
	var before := _game.state.snapshot()
	await _language("English" if language == "ru" else "Russian")
	return (
		_game.options.language != language and before == _game.state.snapshot() and _at(9900, false)
	)


func _hold() -> bool:
	if not _at(10050, false):
		return false
	var point := _button("Flash").get_global_rect().get_center()
	_expected_taps.append(10050)
	_touch(point, true)
	if not _at(10350, true):
		return false
	_touch(point, true, false, 1)
	_touch(point, false, false, 1)
	if not _at(10449, true) or not _at(10450, false) or not _at(10550, false):
		return false
	# Main awards the next impulse only after crossing the 500 ms interval.
	if not _at(10551, false, 1, true):
		return false
	_touch(point, false)
	return _at(10951, false, 1)


func _leave_and_return() -> bool:
	if not _at(11000, false, 1):
		return false
	await _tune()
	if not _at(11000, true, 1):
		return false
	await _tap("House")
	await _tap("KitchenDoor")
	if _game.state.room != "kitchen" or _trial.palm.is_visible_in_tree():
		return false
	await _tap("House")
	await _tap("WorkshopDoor")
	if _game.state.room != "workshop" or not _at(11000, false, 1):
		return false
	var expected := _initial.duplicate(true)
	expected.elapsed_ms = 11000
	expected.fear = 55.0 + 1.25 * (_expected_taps.size() + 2)
	return _game.state.snapshot() == expected and await _receiver()


func _receiver() -> bool:
	# Touch the receiver during a fresh manual response, while B actually draws the palm.
	_trial.advance(100)
	await _tune()
	if not _at(11100, true, 1):
		return false
	var before := _game.state.fear
	await _tap("Receiver")
	return (
		_game.state.answering
		and _empty_slots()
		and _button("Send").disabled
		and _game.state.semyon.draft.is_empty()
		and _game.state.fear == before
		and not _trial.palm.visible
		and _trial.taps == _expected_taps
	)
