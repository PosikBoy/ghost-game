extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/line_trial.gd")

var _variant_b := false
var _before: Dictionary
var _income: float


func test_spoon_moves_the_marker_before_the_indicator(tree: SceneTree) -> bool:
	return await _both_variants(tree, _direct)


func test_manual_selection_undo_language_and_other_route(tree: SceneTree) -> bool:
	return await _both_variants(tree, _reroute)


func _both_variants(tree: SceneTree, scenario: Callable) -> bool:
	for variant_b in [false, true]:
		_variant_b = variant_b
		for language in ["ru", "en"]:
			if not await _at_all_sizes(tree, _start.bind(language, scenario)):
				printerr("Line trial ", scenario.get_method(), " ", language, " B = ", variant_b)
				return false
	return true


func _start(language: String, scenario: Callable) -> bool:
	Trial.start(_game, _variant_b, language)
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame
	_before = _game.state.snapshot()
	_before.erase("doors")
	_income = _game.state.income()
	if (
		not _game.options.large
		or not _game.options.reduced
		or _game.options.language != language
		or _game.state.tea.destination.is_empty()
		or not _draft(["photo"], [], 0)
		or _button("BellSpoon").disabled
		or not _button("BellIndicator").disabled
	):
		return false
	await _tap("BellSpoon")
	if not _after_spoon():
		return false
	return await scenario.call(language)


func _unchanged() -> bool:
	var state := _game.state.snapshot()
	state.erase("doors")
	return (
		_game.profile.is_empty()
		and _game.session.saves == null
		and _game.state.income() == _income
		and state == _before
	)


func _marked(active: int) -> bool:
	var marker := "→ "
	if _variant_b:
		marker = "Сейчас " if _game.options.language == "ru" else "Now "
	for i in 2:
		var button := _button("Call%d" % i)
		var prefix := (marker if i == active else "") + str(i + 1)
		if not button or not button.is_visible_in_tree() or not button.text.begins_with(prefix):
			printerr("Expected row ", i, " to start with ", prefix)
			return false
	return true


func _draft(first: Array, second: Array, active: int, preview := "") -> bool:
	var summary := "bells.goal" if preview.is_empty() else "bells.order." + preview
	return (
		_marked(active)
		and _game.state.doors.snapshot() == {"rows": [first, second], "seen": []}
		and _button("Ring").is_visible_in_tree()
		and _button("Ring").disabled == preview.is_empty()
		and _label("DoorPreview") == _game.tr(summary)
		and _unchanged()
	)


func _after_spoon() -> bool:
	var route := _game.tr("tea.photo") + " → " + _game.tr("tea.spoon")
	return (
		_draft(["photo", "spoon"], [], 1)
		and _button("Call0").text.contains(route)
		and not _button("BellIndicator").disabled
		and _button("BellSpoon").disabled
		and _button("BellRelay").disabled
	)


func _direct(_language_code: String) -> bool:
	await _tap("BellIndicator")
	if not _draft(["photo", "spoon"], ["indicator"], 1) or _button("BellRelay").disabled:
		return false
	await _tap("BellRelay")
	if not _draft(["photo", "spoon"], ["indicator", "relay"], 1, "lawyer"):
		return false
	var route := _game.tr("bells.indicator") + " → " + _game.tr("tea.relay")
	if not _button("Call1").text.contains(route):
		return false
	return await _ring("lawyer")


func _reroute(language: String) -> bool:
	await _tap("Call1")
	if not _after_spoon():
		return false
	await _tap("Call0")
	if not _draft(["photo", "spoon"], [], 0) or not _button("BellIndicator").disabled:
		return false
	await _tap("Undo0")
	if not _draft(["photo"], [], 0) or _button("BellSpoon").disabled:
		return false
	await _tap("BellSpoon")
	if not _after_spoon():
		return false
	var other := "en" if language == "ru" else "ru"
	await _language("English" if other == "en" else "Russian")
	if _game.options.language != other or not _after_spoon():
		return false
	return await _leave_and_change()


func _leave_and_change() -> bool:
	await _tap("CasesBack")
	if not _button("Bells").is_visible_in_tree() or not _unchanged():
		return false
	await _tap("Bells")
	if not _after_spoon():
		return false
	await _tap("BellIndicator")
	if not _draft(["photo", "spoon"], ["indicator"], 1):
		return false
	await _tap("Undo1")
	await _tap("Undo0")
	if not _draft(["photo"], [], 0):
		return false
	await _tap("Undo0")
	await _tap("BellRelay")
	if not _draft(["relay"], [], 1) or not _button("BellIndicator").disabled:
		return false
	await _tap("BellSpoon")
	return _draft(["relay"], ["spoon"], 1, "slippers") and await _ring("slippers")


func _ring(scene: String) -> bool:
	await _tap("Ring")
	return (
		_game.state.doors.snapshot() == {"rows": [[], []], "seen": [scene]}
		and _label("DoorPreview") == _game.tr("bells.end." + scene)
		and not _button("Ring").is_visible_in_tree()
		and _button("SwitchOrder").is_visible_in_tree()
		and _unchanged()
	)


func test_trial_scenes_isolate_progress_and_restore_sound(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var muted := AudioServer.is_bus_mute(0)
	for variant in ["a", "b"]:
		var scene := load("res://tests/playtests/line_%s.tscn" % variant) as PackedScene
		var trial := scene.instantiate()
		tree.root.add_child(trial)
		_game = trial.get_node("Main") as Main
		_game.set_process(false)
		_variant_b = variant == "b"
		var valid := (
			_game.profile.is_empty()
			and _game.session.saves == null
			and _game.options.large
			and _game.options.reduced
			and AudioServer.is_bus_mute(0)
			and _marked(0)
			and _game.state.doors.snapshot() == {"rows": [["photo"], []], "seen": []}
		)
		_game.set_language("ru" if original != "ru" else "en")
		trial.free()
		if TranslationServer.get_locale() != original:
			TranslationServer.set_locale(original)
			return false
		if not valid or AudioServer.is_bus_mute(0) != muted:
			return false
	return true
