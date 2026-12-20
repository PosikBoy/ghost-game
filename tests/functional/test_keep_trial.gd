extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/keep_trial.gd")
const ADDRESS := {
	"ru":
	{"workshop": ["У Семёна", "Сохранено у Семёна"], "kitchen": ["Кухня Нины", "Сохранено у Нины"]},
	"en":
	{
		"workshop": ["At Semyon’s", "Saved at Semyon’s"],
		"kitchen": ["Nina’s kitchen", "Saved at Nina’s"]
	}
}

var _variant_b := false
var _first := ""
var _before: Dictionary


func test_saved_address_survives_rehearsals_and_restart(tree: SceneTree) -> bool:
	for variant_b in [false, true]:
		_variant_b = variant_b
		for destination in ["workshop", "kitchen"]:
			_first = destination
			for language in ["ru", "en"]:
				if not await _at_all_sizes(tree, _rehearse.bind(language)):
					printerr("Tea trial failed at ", _first, " ", language, " B = ", _variant_b)
					return false
	return true


func _rehearse(language: String) -> bool:
	Trial.start(_game, _variant_b, language, _first)
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame
	_before = _game.state.snapshot()
	if not _meeting() or _game.options.language != language:
		return false
	await _tap("Journal")
	var other := "kitchen" if _first == "workshop" else "workshop"
	if not _address() or not await _invite(other, false) or not await _invite(_first, true):
		return false
	var next_language := "en" if language == "ru" else "ru"
	await _language("English" if next_language == "en" else "Russian")
	if _game.options.language != next_language or not _address() or not await _invite(other, true):
		return false
	await _tap("Bells")
	if not _button("Call0").is_visible_in_tree() or not _unchanged():
		return false
	await _tap("CasesBack")
	await _tap("JournalBack")
	return _meeting() and await _restart(next_language)


func _unchanged() -> bool:
	return (
		_game.profile.is_empty()
		and _game.session.saves == null
		and _game.state.fear == 360
		and _game.state.tea.destination == _first
		and _game.state.snapshot() == _before
	)


func _meeting() -> bool:
	var trace := _game._night._trace
	return (
		_unchanged()
		and _game.options.large
		and _game.options.reduced
		and not _game._journal.visible
		and _game.state.room == _first
		and _game.line.is_visible_in_tree()
		and _game.line.text == _game.tr("tea.meeting." + _first)
		and trace.is_visible_in_tree()
		and trace._destination == _first
	)


func _address() -> bool:
	var language := _game.options.language
	var address: String = ADDRESS[language][_first][int(_variant_b)]
	var question := "Как ещё позвать на чай?" if language == "ru" else "Another way to tea?"
	var button := _button("TeaReplay")
	return (
		_unchanged()
		and button.is_visible_in_tree()
		and button.text == address + "\n" + question
		and _button("Bells").is_visible_in_tree()
		and _button("JournalBack").is_visible_in_tree()
	)


# The room also contains a hidden TeaPanel. Only the journal owns this rehearsal.
func _trial_button(id: String) -> ActionButton:
	return _game._journal.find_child(id, true, false) as ActionButton


func _trial_tap(id: String) -> void:
	var center := _trial_button(id).get_global_rect().get_center()
	_touch(center, true)
	_touch(center, false)
	await _viewport.get_tree().process_frame


func _preview(destination: String) -> bool:
	var send := _trial_button("TeaSend")
	var feedback := _game._journal.find_child("TeaFeedback", true, false) as Label
	return (
		send.is_visible_in_tree()
		and not send.disabled
		and feedback.text == _game.tr("tea.preview." + destination)
		and _unchanged()
	)


func _invite(destination: String, submit: bool) -> bool:
	await _tap("TeaReplay")
	if not _trial_button("TeaSend").disabled or not _unchanged():
		return false
	if destination == "workshop":
		await _trial_tap("TeaRelay")
	else:
		await _trial_tap("TeaPhoto")
		await _trial_tap("TeaSpoon")
	if not _preview(destination):
		return false
	if submit:
		await _trial_tap("TeaSend")
		var feedback := _game._journal.find_child("TeaFeedback", true, false) as Label
		if (
			feedback.text != _game.tr("tea.meeting." + destination)
			or _trial_button("TeaSend").is_visible_in_tree()
			or _trial_button("TeaVisit").is_visible_in_tree()
			or not _unchanged()
		):
			return false
	elif not _cancel_gestures(destination):
		return false
	await _trial_tap("TeaClose")
	return _address()


func _cancel_gestures(destination: String) -> bool:
	var send := _trial_button("TeaSend")
	var target := send.get_global_rect().get_center()
	var delta := Vector2.UP * (send.size.y / 2 + 5)
	_touch(target, true)
	if not send.is_held():
		return false
	_drag(target + delta, delta)
	_drag(target, -delta)
	_touch(target, false)
	if send.is_held() or not _preview(destination):
		return false
	var clear := _trial_button("TeaClear")
	var origin := clear.get_global_rect().get_center()
	_touch(origin, true)
	_touch(target, true, false, 1)
	_touch(target, false, false, 1)
	var held := clear.is_held()
	_touch(origin, false, true)
	return held and _preview(destination)


func _restart(language: String) -> bool:
	var path := "user://keep-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var restored := GameState.new()
	var saved := SaveGame.new(path).save(_game.state, 1000000)
	var loaded := saved and SaveGame.new(path).load_into(restored, 1000000)
	for suffix in ["", ".tmp", ".bak", ".bak.tmp"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	if not loaded or restored.snapshot() != _before:
		return false
	_game.free()
	_game = MAIN.instantiate() as Main
	_game.profile = ""
	_viewport.add_child(_game)
	_game.set_process(false)
	_game.state = restored
	_game.options.large = true
	_game.options.reduced = true
	_game._journal.show_saved_tea = _variant_b
	_game.set_language(language)
	_game.enter(restored.room)
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame
	if not _meeting():
		return false
	await _tap("Journal")
	return _address()


func test_keep_launchers_restore_locale_and_sound(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var muted := AudioServer.is_bus_mute(0)
	for variant in ["a", "b"]:
		var scene := load("res://tests/playtests/keep_%s.tscn" % variant) as PackedScene
		for room: String in ["workshop", "kitchen"]:
			var trial := scene.instantiate()
			trial.first_room = room
			tree.root.add_child(trial)
			var game := trial.get_node("Main") as Main
			game.set_process(false)
			var ok: bool = (
				game.profile.is_empty()
				and game.session.saves == null
				and game._journal.show_saved_tea == (variant == "b")
				and not game._journal.visible
				and game.state.room == room
				and game.line.text == tr("tea.meeting." + room)
				and AudioServer.is_bus_mute(0)
			)
			game.set_language("ru" if original != "ru" else "en")
			trial.free()
			if (
				not ok
				or TranslationServer.get_locale() != original
				or AudioServer.is_bus_mute(0) != muted
			):
				return false
	return true
