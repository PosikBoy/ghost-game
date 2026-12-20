extends "res://tests/playtests/circuit/circuit_case.gd"

var _path := "user://test_r13_%d_%d.json" % [OS.get_process_id(), Time.get_ticks_usec()]
var _epoch := 1000000


func test_mode_choice_touch_hold_and_reload(tree: SceneTree) -> bool:
	return await at_all_sizes(tree, _play)


func _play() -> bool:
	if not await _switch_on_turn():
		return false
	var demo := trial.model
	var before := demo.units
	for i in 4:
		if i:
			trial.advance(150)
		await tap("Lamp" if i % 2 == 0 else "Radio")
	if demo.units - before != 248250:
		return false
	trial.advance(50)
	before = demo.units
	touch("Lamp", true)
	touch("Radio", true, 1)
	touch("Radio", false, 1)
	trial.advance(6000)
	touch("Lamp", false)
	if demo.units - before != 1593000:
		return false
	touch("Lamp", true)
	await tap("Reload")
	trial.advance(1000)
	touch("Lamp", false)
	if trial.model.units - demo.units != 165000:
		return false
	return await _purchase_and_absence()


func _switch_on_turn() -> bool:
	trial.advance(2900)
	await tap("Auto")
	if not trial.model.pending.is_empty() or trial.model.mode != "off":
		return false
	await tap("Confirm")
	await tap("Cancel")
	if not trial.model.pending.is_empty():
		return false
	await tap("Auto")
	await tap("Confirm")
	await tap("Hand")
	await tap("Confirm")
	await tap("Reload")
	await tap("Language")
	var ok := trial.model.pending == "hand" and trial.model.remaining_ms() == 100
	await tap("Language")
	trial.advance(99)
	if not ok or trial.model.mode != "off" or trial.model.units != 494835:
		return false
	trial.advance(1)
	return trial.model.mode == "hand" and trial.model.units == 495000


func _purchase_and_absence() -> bool:
	await tap("Compare")
	if text("Cell21") != GameText.number(218.25) or text("Cell32") != GameText.number(265.5):
		return false
	await tap("Single")
	if trial.model.paired() or button("Auto").is_visible_in_tree():
		return false
	await tap("Compare")
	await tap("Boost")
	await tap("Buy")
	if trial.model.workshop() != 6 or not button("Buy").disabled:
		return false
	await tap("Compare")
	await tap("Boost")
	await tap("Buy")
	if trial.model.workshop() != 10 or not button("Auto").text.contains(GameText.rate(21.9)):
		return false
	await tap("Compare")
	await tap("Maximum")
	await tap("Compare")
	await tap("Leave")
	if not text("Wallet").begins_with("5175360") or not text("Position").contains("5175360"):
		return false
	await tap("Reload")
	return trial.model.units == 51753600000 and trial.model.rate() == 179.7


func test_restart_before_rollover_and_offline_credit_once(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	TranslationServer.set_locale("ru")
	viewport = SubViewport.new()
	viewport.size = Vector2i(320, 640)
	tree.root.add_child(viewport)
	var ok := await _restart()
	viewport.free()
	TranslationServer.set_locale(original)
	return (
		FileAccess.file_exists(_path) and DirAccess.remove_absolute(_path) == OK and ok and passed
	)


func _load_trial() -> void:
	trial = TRIAL.instantiate()
	trial.profile = _path
	trial.manual = true
	trial.wall_clock = func() -> int: return _epoch
	viewport.add_child(trial)
	await settle()


func _restart() -> bool:
	await _load_trial()
	trial.advance(2900)
	await tap("Hand")
	await tap("Confirm")
	await tap("Language")
	trial.free()
	_epoch += 99
	await _load_trial()
	if (
		TranslationServer.get_locale() != "en"
		or trial.model.elapsed_ms != 2999
		or trial.model.mode != "off"
		or trial.model.pending != "hand"
		or trial.model.units != 494835
	):
		return false
	trial.advance(1)
	if trial.model.mode != "hand" or trial.model.units != 495000:
		return false
	await tap("Compare")
	await tap("Maximum")
	trial.free()
	_epoch += 10 * 3600000
	await _load_trial()
	var credit := trial.model.units
	trial.free()
	await _load_trial()
	print("R13 saved at 2900 ms, resumed at 2999 ms, 10h paid once: ", credit / 10000.0)
	return credit == 51753600000 and trial.model.units == credit and trial.model.mode == "auto"
