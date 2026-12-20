extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/fitted_trial.gd")
const TARGETS := ["Whisk", "Tongs", "InstallTool", "VisitNina", "LeaveBench", "Settings", "Journal"]

var _variant_b := false
var _layouts := {}


func test_fitted_tool_round_trip(tree: SceneTree) -> bool:
	for variant_b in [false, true]:
		_variant_b = variant_b
		for language in ["ru", "en"]:
			if not await _at_all_sizes(tree, _round_trip.bind(language)):
				printerr("Fitted trial failed in ", language, ", variant B = ", variant_b)
				return false
	return true


func _round_trip(language: String) -> bool:
	Trial.start(_game, _variant_b, language)
	await _game.get_tree().process_frame
	if (
		not _game.options.large
		or not _game.options.reduced
		or _game.options.language != language
		or _game._bench.use_word != _variant_b
		or not _bench_shows("whisk", "tongs")
	):
		return false
	var before := _game.state.snapshot()
	if not await _swap("whisk", "tongs") or not await _swap("tongs", "whisk"):
		return false
	await _tap("Tongs")
	return _bench_shows("whisk", "tongs") and _game.state.snapshot() == before


func _swap(fitted: String, next: String) -> bool:
	await _tap(fitted.capitalize())
	if not _bench_shows(fitted, fitted):
		return false
	await _tap(next.capitalize())
	if not _bench_shows(fitted, next) or not _cancel_install(fitted):
		return false
	var other := "en" if _game.options.language == "ru" else "ru"
	await _language("English" if other == "en" else "Russian")
	if _game.options.language != other or not _bench_shows(fitted, next):
		return false
	await _tap("LeaveBench")
	if not _button("Workbench").is_visible_in_tree():
		return false
	await _tap("Workbench")
	if not _bench_shows(fitted, next) or not await _visit(fitted, next):
		return false
	await _tap("InstallTool")
	return _bench_shows(next, next) and await _visit(next, next)


func _visit(fitted: String, selected: String) -> bool:
	var before := _game.state.snapshot()
	await _tap("VisitNina")
	if _game.state.fear != 0 or not _kitchen_shows(fitted):
		return false
	for id in ["House", "WorkshopDoor", "Workbench"]:
		await _tap(id)
	return _game.state.snapshot() == before and _bench_shows(fitted, selected)


func _kitchen_shows(fitted: String) -> bool:
	var hand := _game._bench._kitchen
	var key := "hand.nina." + fitted
	var message := _game.tr(key)
	if (
		_game.state.room != "kitchen"
		or not hand.is_visible_in_tree()
		or hand._tool != fitted
		or _game.state.hand.installed != fitted
		or _game.state.income() != 1
		or message == key
		or message.is_empty()
		or not _game.line.is_visible_in_tree()
		or _label("Line") != message
	):
		printerr("Expected ", fitted, " at Nina's, found ", hand._tool, " / ", _label("Line"))
		return false
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	for id in ["QuickSpoon", "QuickBulb", "Flash", "Inspect", "House", "Journal"]:
		var item := _button(id)
		if not item.is_visible_in_tree() or not bounds.encloses(item.get_global_rect()):
			printerr("Inaccessible kitchen action: ", id, " ", item.get_global_rect())
			return false
	return _game.size == bounds.size and bounds.encloses(_game.line.get_global_rect())


func _bench_shows(fitted: String, selected: String) -> bool:
	var state := _game.state
	var install := _button("InstallTool")
	var same := fitted == selected
	if (
		state.room != "workshop"
		or state.fear != 0
		or state.hand.installed != fitted
		or state.hand.selected != selected
		or _game._bench._drawing._tool != selected
		or _game._bench._caption.text != _game.tr("hand.delivered" if same else "hand.ready")
		or install.disabled != same
		or install.text != _game.tr("hand.fitted" if same else "hand.install")
	):
		printerr(
			"Expected installed ", fitted, " selected ", selected, " got ", state.hand.snapshot()
		)
		return false
	var word := "У Нины" if _game.options.language == "ru" else "In use"
	if _variant_b and _game.tr("hand.in_use").replace("\u00a0", " ") != word:
		return false
	for id: String in ["whisk", "tongs"]:
		var title := _button(id.capitalize()).text.replace("\u00a0", " ")
		if (
			state.hand.steps(id) != 12
			or not title.contains(_game.tr("hand." + id))
			or not title.contains("12 / 12")
			or title.contains(word) != (_variant_b and id == fitted)
			or title.contains("✓") != (not _variant_b and id == fitted)
		):
			printerr("Unexpected tool label ", title, " for ", fitted)
			return false
	return _targets_fit(fitted, selected)


func _targets_fit(fitted: String, selected: String) -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	for id in TARGETS:
		var button := _button(id)
		var rect := button.get_global_rect()
		if (
			not button.is_visible_in_tree()
			or not bounds.encloses(rect)
			or rect.size.x < 48
			or rect.size.y < 48
		):
			printerr("Unreachable target ", id, " at ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr("Insufficient gap around ", id, " at ", rect, " near ", other)
				return false
		areas.append(rect)
	var key := "%s/%s/%s/%s" % [_viewport.size, _game.options.language, fitted, selected]
	if not _variant_b:
		_layouts[key] = areas
	if areas != _layouts[key]:
		printerr("Target positions differ in ", key, ": ", areas, " vs ", _layouts[key])
		return false
	return _game.size == bounds.size


func _cancel_install(fitted: String) -> bool:
	var before := _game.state.snapshot()
	var install := _button("InstallTool") as ActionButton
	var point := install.get_global_rect().get_center()
	_touch(point, true)
	if not install.is_held():
		return false
	_touch(point, false, true)
	if install.is_held() or _game.state.snapshot() != before:
		return false
	_touch(point, true)
	var delta := Vector2.UP * (install.size.y / 2 + 2)
	_drag(point + delta, delta)
	_drag(point, -delta)
	_touch(point, false)
	if _game.state.snapshot() != before:
		return false
	for first in ["InstallTool", fitted.capitalize(), "Settings"]:
		for drag in [false, true]:
			if not _second_touch(first, drag) or _game.state.snapshot() != before:
				printerr("Install during competing touch on ", first, ", drag = ", drag)
				return false
	return true


func _second_touch(first: String, drag: bool) -> bool:
	var button := _button(first) as ActionButton
	var origin := button.get_global_rect().get_center()
	var install := _button("InstallTool").get_global_rect().get_center()
	_touch(origin, true)
	if not button.is_held():
		return false
	if drag:
		var delta := Vector2.DOWN * (button.size.y / 2 + 2)
		_drag(origin + delta, delta)
	_touch(install, true, false, 1)
	_touch(install, false, false, 1)
	var expected_hold := button.is_held() != drag
	if drag:
		_touch(origin, false)
	else:
		_touch(origin, false, true)
	return expected_hold and not button.is_held()


func test_kitchen_before_the_break_and_saved_selection(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _assemble_and_save)


func _assemble_and_save() -> bool:
	Trial.start(_game, true, "ru", true)
	await _game.get_tree().process_frame
	var state := _game.state
	if state.hand.steps("tongs") != 0 or not _kitchen_shows("whisk"):
		return false
	var before := state.snapshot()
	var russian := _label("Line")
	await _language("English")
	if not _kitchen_shows("whisk") or _label("Line") == russian or state.snapshot() != before:
		return false
	for id in ["House", "WorkshopDoor", "Workbench", "Tongs"]:
		await _tap(id)
	for i in 12:
		await _tap("Assemble")
	var expected := state.hand.snapshot()
	if expected != {"whisk": 12, "tongs": 12, "selected": "tongs", "installed": "whisk"}:
		return false
	var path := "user://fitted-%d-%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var save := SaveGame.new(path)
	var restored := GameState.new()
	var loaded := save.save(state, 100000) and save.load_into(restored, 160000)
	for suffix in ["", ".bak"]:
		if FileAccess.file_exists(path + suffix) and DirAccess.remove_absolute(path + suffix) != OK:
			return false
	if not loaded or restored.hand.snapshot() != expected or save.offline_gain != 60:
		return false
	return await _visit_after_break(restored)


func _visit_after_break(restored: GameState) -> bool:
	var state := _game.state
	_game.state = restored
	_game.enter("workshop")
	_game._bench._open()
	await _game.get_tree().process_frame
	var preserved := (
		_button("Whisk").text.contains("In use")
		and not _button("Tongs").text.contains("In use")
		and not _button("InstallTool").disabled
		and restored.income() == state.income()
		and restored.fear == state.fear + 60
	)
	await _tap("VisitNina")
	if not preserved or not _kitchen_shows("whisk") or restored.fear != state.fear + 60:
		return false
	await _tap("Flash")
	return restored.fear == state.fear + 61 and restored.hand.snapshot() == state.hand.snapshot()


func test_fitted_scenes_keep_the_player_profile_separate(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var muted := AudioServer.is_bus_mute(0)
	for id in ["a", "b"]:
		var scene := load("res://tests/playtests/fitted_%s.tscn" % id) as PackedScene
		var trial := scene.instantiate()
		tree.root.add_child(trial)
		var game := trial.get_node("Main") as Main
		var valid: bool = (
			game.profile.is_empty()
			and game.session.saves == null
			and game._bench.active
			and game._bench.use_word == (id == "b")
			and game.has_node("Grayscale")
			and AudioServer.is_bus_mute(0)
		)
		trial.free()
		if (
			not valid
			or TranslationServer.get_locale() != original
			or AudioServer.is_bus_mute(0) != muted
		):
			return false
	return true
