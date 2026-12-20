extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/wait_trial.gd")
const A := preload("res://tests/playtests/wait_a.tscn")
const B := preload("res://tests/playtests/wait_b.tscn")

var _trial: Trial
var _variant_b := false
var _language_code := ""
var _folder := ""


func test_transfer_before_delivery_and_return_to_semyon(tree: SceneTree) -> bool:
	return await _each(tree, _transfer_first)


func test_wait_for_letter_read_and_transfer_after_restart(tree: SceneTree) -> bool:
	return await _each(tree, _wait_first, true)


func test_leave_goods_without_buying_still_delivers(tree: SceneTree) -> bool:
	return await _each(tree, _skip_bulb)


func _each(tree: SceneTree, scenario: Callable, persist := false) -> bool:
	var original := TranslationServer.get_locale()
	var muted := AudioServer.is_bus_mute(0)
	for size in Snapshot.SIZES:
		for language: String in ["ru", "en"]:
			_language_code = language
			for variant in [false, true]:
				_variant_b = variant
				if persist:
					_folder = (
						"user://wait-test-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
					)
					if DirAccess.make_dir_absolute(_folder) != OK:
						return false
				_viewport = SubViewport.new()
				_viewport.size = size
				tree.root.add_child(_viewport)
				await _launch()
				var ok: bool = _initial() and await scenario.call()
				_viewport.free()
				if persist:
					for file in DirAccess.get_files_at(_folder):
						DirAccess.remove_absolute(_folder.path_join(file))
					DirAccess.remove_absolute(_folder)
					_folder = ""
				if (
					not ok
					or AudioServer.is_bus_mute(0) != muted
					or TranslationServer.get_locale() != original
				):
					printerr(
						"Wait trial ",
						scenario.get_method(),
						" ",
						size,
						" ",
						language,
						" B=",
						variant
					)
					return false
	return true


func _launch() -> void:
	_trial = (B if _variant_b else A).instantiate()
	_trial.prefix = "" if _folder.is_empty() else _folder.path_join("test")
	_trial.time_source = func() -> int: return 100000
	_viewport.add_child(_trial)
	_trial.set_process(false)
	_game = _trial.game
	_game.set_language(_language_code)
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame


func _initial() -> bool:
	var state := _game.state
	var before := state.snapshot()
	_trial.advance(7500)
	return (
		before == state.snapshot()
		and AudioServer.is_bus_mute(0)
		and _game.options.large
		and _game.options.reduced
		and _game.options.language == _language_code
		and _game.profile.is_empty() == _folder.is_empty()
		and state.room == "kitchen"
		and state.echo == "workshop"
		and state.spoon
		and state.radio
		and state.radio_solved
		and not state.bulb
		and state.fear == 60
		and state.income() == 9
		and state.radio_ms == 880000
		and state.echo_ms == 0
		and not state.radio_letter
		and not state.letter
		and _button("Bulb").is_visible_in_tree()
		and not _button("Bulb").disabled
		and not _trial.note.is_visible_in_tree()
	)


func _note(seconds: int, gain: String) -> bool:
	if not _variant_b:
		return not _trial.note.is_visible_in_tree()
	var expected := "Semyon’s letter in %d s. Nina earns %s more in that time" % [seconds, gain]
	if _game.options.language == "ru":
		expected = (
			"До письма Семёна %d с. У Нины за это время на %s больше"
			% [seconds, gain.replace(".", ",")]
		)
	var actual := _trial.note.text.replace("\n", " ").replace("\u00a0", " ").trim_suffix(".")
	if not _trial.note.is_visible_in_tree() or actual != expected:
		printerr(
			"Expected ", expected, " got ", actual, " visible=", _trial.note.is_visible_in_tree()
		)
		return false
	return true


func _buy() -> bool:
	await _tap("Bulb")
	var state := _game.state
	return (
		state.bulb
		and state.fear == 0
		and state.income() == 11
		and state.radio_ms == 880000
		and state.echo == "workshop"
		and _note(20, "10")
	)


func _competing(first: String, second: String) -> bool:
	var before := _game.state.snapshot()
	var a := _button(first).get_global_rect().get_center()
	var b := _button(second).get_global_rect().get_center()
	_touch(a, true)
	_touch(b, true, false, 1)
	_touch(b, false, false, 1)
	_touch(a, false)
	await _viewport.get_tree().process_frame
	return _game.state.snapshot() == before and _button(first).is_visible_in_tree()


func _transfer_first() -> bool:
	if not await _competing("Bulb", "EchoTab") or not await _competing("EchoTab", "Bulb"):
		return false
	if not _initial() or not await _buy():
		return false
	var state := _game.state
	_trial.advance(5000)
	if state.fear != 55 or state.radio_ms != 885000 or not _note(15, "7.5"):
		return false
	await _tap("EchoTab")
	if not _note(15, "7.5") or not await _competing("Assign", "AssignOther"):
		return false
	await _tap("Assign")
	if state.echo != "kitchen" or state.income() != 11.5 or _trial.note.is_visible_in_tree():
		return false
	_trial.advance(15000)
	return (
		state.fear == 227.5
		and state.radio_ms == 885000
		and state.echo_ms == 15000
		and not state.radio_letter
		and not _trial.note.is_visible_in_tree()
		and await _return_to_semyon()
	)


func _return_to_semyon() -> bool:
	var state := _game.state
	await _tap("AssignOther")
	if state.echo != "workshop" or state.income() != 11 or state.fear != 227.5:
		return false
	_trial.advance(14999)
	if state.radio_ms != 899999 or state.radio_letter:
		return false
	_trial.advance(1)
	if not _delivered(392.5):
		return false
	var stamp := state.radio_letter_at_ms
	_trial.advance(2000)
	return (
		state.radio_letter_at_ms == stamp
		and state.radio_ms == 900000
		and state.fear == 414.5
		and state.echo_ms == 15000
		and not state.letter
	)


func _delivered(balance: float) -> bool:
	var state := _game.state
	return (
		state.fear == balance
		and state.radio_letter
		and not state.radio_letter_read
		and state.radio_letter_at_ms == state.elapsed_ms
		and state.radio_ms == 900000
		and state.echo == "workshop"
		and not state.letter
		and not _trial.note.is_visible_in_tree()
	)


func _wait_first() -> bool:
	if not await _buy():
		return false
	_trial.advance(5000)
	var before := _game.state.snapshot()
	var other := "en" if _language_code == "ru" else "ru"
	await _language("English" if other == "en" else "Russian")
	if _game.options.language != other or _game.state.snapshot() != before or not _note(15, "7.5"):
		return false
	_trial.advance(200)
	if not _note(15, "7.4"):
		return false
	_trial.advance(14799)
	if _game.state.radio_letter or _game.state.radio_ms != 899999:
		return false
	_trial.advance(1)
	return _delivered(220) and await _restart() and await _read_and_move()


func _restart() -> bool:
	var expected := _game.state.snapshot()
	var profile := _folder.path_join("test_b" if _variant_b else "test_a")
	if _game.profile != profile:
		return false
	_trial.free()
	if not FileAccess.file_exists(profile + ".json"):
		return false
	await _launch()
	return (
		_game.state.snapshot() == expected
		and _game.state.bulb
		and not _trial.note.is_visible_in_tree()
	)


func _read_and_move() -> bool:
	var state := _game.state
	var expected := state.snapshot()
	expected.radio_letter_read = true
	await _tap("Journal")
	if state.snapshot() != expected or _label("LetterBody") != _game.tr("journal.radio_letter"):
		return false
	await _tap("JournalBack")
	if _button("EchoTab").is_visible_in_tree():
		await _tap("EchoTab")
	else:
		await _tap("Shift")
	await _tap("Assign")
	if state.echo != "kitchen" or state.income() != 11.5 or state.fear != 220:
		return false
	_trial.advance(1000)
	if state.fear != 231.5 or state.echo_ms != 1000 or not await _restart():
		return false
	var after := _game.state.snapshot()
	await _tap("Journal")
	if not _button("SemyonLetter").is_visible_in_tree() or _button("SemyonLetter").disabled:
		return false
	await _tap("SemyonLetter")
	return (
		_game.state.snapshot() == after and _label("LetterBody") == _game.tr("journal.radio_letter")
	)


func _skip_bulb() -> bool:
	for exit in ["EchoTab", "Done"]:
		if exit == "Done":
			_trial.free()
			await _launch()
			if not _initial():
				return false
		await _tap(exit)
		_trial.advance(19999)
		if _game.state.radio_letter or _game.state.bulb or _trial.note.is_visible_in_tree():
			return false
		_trial.advance(1)
		if not _delivered(240) or _game.state.income() != 9:
			return false
	return true
