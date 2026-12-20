extends "res://tests/functional/episode_case.gd"


func test_unlock_hand_bench_and_work_at_zero(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _ordinary)


func test_hand_progress_loads_and_letters_stay_available(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _load_and_finish)


func test_workbench_entry_blocks_second_finger_radio_purchase(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _hold_workbench)


func _hold_workbench() -> bool:
	for locale in ["ru", "en"]:
		var state := GameState.new()
		state.stage = GameState.AUTOMATED
		state.solved = true
		state.workshop_unlocked = true
		state.radio_solved = true
		state.add_fear(160)
		_game.state = state
		_game.options.hand = true
		_game.set_language(locale)
		_game.enter("workshop")
		await _viewport.get_tree().process_frame
		var entry := _button("Workbench") as ActionButton
		var radio := _button("BuyRadio")
		if not entry.is_visible_in_tree() or not radio.is_visible_in_tree() or radio.disabled:
			return false
		var first := entry.get_global_rect().get_center()
		var second := radio.get_global_rect().get_center()
		_touch(first, true)
		if not entry.is_held():
			return false
		_touch(second, true, false, 1)
		_touch(second, false, false, 1)
		_touch(first, false)
		await _viewport.get_tree().process_frame
		if state.radio or state.fear != 160 or not _button("Assemble").is_visible_in_tree():
			printerr("Workbench and radio ", locale, " ", state.snapshot())
			return false
		await _tap("LeaveBench")
		await _tap("BuyRadio")
		if not state.radio or state.fear != 0:
			return false
	return true


func _ordinary() -> bool:
	for locale in ["ru", "en"]:
		_game.state = GameState.new()
		_game.options.large = true
		_game.options.hand = false
		_game.options.reduced = locale == "ru"
		_game.set_language(locale)
		await _viewport.get_tree().process_frame
		if not await _through_workshop() or not await _first_parts():
			printerr("R11 entry ", locale, " ", _game.state.snapshot())
			return false
	return true


func _through_workshop() -> bool:
	var state := _game.state
	for id in ["Settings", "ExtrasTab", "HandMode", "Back"]:
		await _tap(id)
	_hold("Flash", 6000)
	for id in ["BuyLamp", "Reply", "Light", "Knock", "Send"]:
		await _tap(id)
	_game.advance(120000)
	await _viewport.get_tree().process_frame
	await _tap("Reflection")
	await _tap("GoUp")
	if state.room != "workshop" or _button("Workbench").is_visible_in_tree():
		return false
	for id in ["Reply", "Knock", "Radio", "Send"]:
		await _tap(id)
	return state.radio_solved and state.fear == 0 and _fits(["Workbench", "House", "Shop"])


func _first_parts() -> bool:
	var state := _game.state
	if not await _read_orders():
		return false
	var select := _button("Tongs").get_global_rect().get_center()
	_touch(select, true)
	var build := _button("Assemble").get_global_rect().get_center()
	_touch(build, true, false, 1)
	_touch(build, false, false, 1)
	_touch(select, false, true)
	if state.fear != 0 or not _order("whisk", 0, 0):
		return false
	_touch(build, true)
	_touch(select, true, false, 1)
	_touch(select, false, false, 1)
	_game.advance(2000)
	_touch(build, false)
	if state.fear != 6 or not _order("whisk", 4, 0):
		return false
	await _tap("Tongs")
	_hold("Assemble", 2500)
	await _tap("Whisk")
	if not _order("whisk", 4, 5):
		return false
	await _tap("LeaveBench")
	await _tap("Flash")
	_game.advance(1000)
	print("R11 fresh ", _viewport.size, " ", _game.options.language, " 126s clue, 2s + 2.5s, 4/5")
	return state.fear == 15.5 and await _resume_orders()


func _read_orders() -> bool:
	var english := _game.options.language == "en"
	await _tap("Workbench")
	if not _order("whisk", 0, 0):
		return false
	await _tap("Tongs")
	if not _order("tongs", 0, 0):
		return false
	await _language("Russian" if english else "English")
	if TranslationServer.get_locale() != ("ru" if english else "en") or not _order("tongs", 0, 0):
		return false
	await _tap("Whisk")
	await _language("English" if english else "Russian")
	await _tap("LeaveBench")
	if not _button("Workbench").is_visible_in_tree() or _game.state.fear != 0:
		return false
	await _tap("Workbench")
	var point := _button("Tongs").get_global_rect().get_center()
	_touch(point, true)
	_drag(point + Vector2.UP * 20, Vector2.UP * 20)
	var build := _button("Assemble").get_global_rect().get_center()
	_touch(build, true, false, 1)
	_touch(build, false, false, 1)
	_touch(point, false)
	return _order("whisk", 0, 0) and _game.state.fear == 0


func _resume_orders() -> bool:
	await _tap("Workbench")
	if not _game.options.reduced:
		for id in ["Settings", "Reduced", "Back"]:
			await _tap(id)
	if not _order("whisk", 4, 5):
		return false
	await _tap("Tongs")
	_hold("Assemble", 1500)
	await _tap("LeaveBench")
	await _tap("Workbench")
	if not _order("tongs", 4, 8):
		return false
	# Assembly credits the first impulse on touch-down. Canceling stops repeats.
	var point := _button("Assemble").get_global_rect().get_center()
	var other := _button("Whisk").get_global_rect().get_center()
	_touch(point, true)
	_drag(other, other - point)
	_game.advance(1000)
	_touch(other, false)
	if not _order("tongs", 4, 9):
		return false
	_touch(point, true)
	_touch(point, false, true)
	_game.advance(1000)
	if not _order("tongs", 4, 10):
		return false
	await _tap("Assemble")
	await _tap("LeaveBench")
	await _tap("Workbench")
	var ok := _order("tongs", 4, 11)
	await _tap("LeaveBench")
	var state := _game.state
	return ok and state.fear == 25 and state.income() == 1 and state.hand.installed.is_empty()


func _order(tool: String, whisk: int, tongs: int) -> bool:
	var hand := _game.state.hand
	var pending := hand.steps(tool) < 12
	if (
		hand.selected != tool
		or hand.steps("whisk") != whisk
		or hand.steps("tongs") != tongs
		or not _button("Whisk").text.contains("%d / 12" % whisk)
		or not _button("Tongs").text.contains("%d / 12" % tongs)
	):
		printerr("Incorrect tool progress: ", hand.snapshot())
		return false
	if not _order_label("OrderAddress", "hand.order.address", pending):
		return false
	if not _order_label("OrderLine", "hand.order." + tool, pending):
		return false
	if not pending:
		return (
			_button("InstallTool").is_visible_in_tree()
			and not _button("Assemble").is_visible_in_tree()
		)
	var hint: String = _game.tr("hand.hold") % (12 - hand.steps(tool))
	var bench := _game.find_child("HandBench", true, false)
	for label: Label in bench.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and label.text == hint:
			return _bench_fits()
	printerr("Missing gesture hint: ", hint)
	return false


func _order_label(id: String, key: String, pending: bool) -> bool:
	var label := _game.find_child(id, true, false) as Label
	if label == null or label.is_visible_in_tree() != pending:
		printerr("Incorrect order visibility: ", id, " expected ", pending)
		return false
	if not pending:
		return true
	var message := _game.tr(key)
	if message == key or message.is_empty() or label.tr(label.text) != message:
		printerr("Expected ", key, " got ", label.text)
		return false
	return true


func _hold(id: String, ms: int) -> void:
	var point := _button(id).get_global_rect().get_center()
	_touch(point, true)
	_game.advance(ms)
	_touch(point, false)


func _bench_fits() -> bool:
	return _fits(["Whisk", "Tongs", "Assemble", "LeaveBench", "Journal", "Settings"])


func _fits(ids: Array) -> bool:
	var areas: Array[Rect2] = []
	var bounds := Rect2(Vector2.ZERO, _viewport.size)
	for id: String in ids:
		var button := _button(id)
		var rect := button.get_global_rect()
		if (
			not button.is_visible_in_tree()
			or not bounds.encloses(rect)
			or _game.size != bounds.size
			or rect.size.x < 48
			or rect.size.y < 48
		):
			printerr("R11 bounds ", id, " ", rect, " game ", _game.size)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr("R11 gap ", id, " ", rect, " ", other)
				return false
		areas.append(rect)
	return true


func _load_and_finish() -> bool:
	var path := "user://hand_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var ok := await _test_slot(path)
	_game.free()
	for suffix in [".json", ".json.bak", ".cfg"]:
		if FileAccess.file_exists(path + suffix):
			if DirAccess.remove_absolute(path + suffix) != OK:
				return false
	return ok


func _restart(path: String) -> void:
	_game.free()
	_game = MAIN.instantiate() as Main
	_game.profile = path
	_game.time_source = func() -> int: return 100000
	_viewport.add_child(_game)
	_game.set_process(false)
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame


func _test_slot(path: String) -> bool:
	var state := _game.state
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	state.radio = true
	state.spoon = true
	state.open_room("workshop")
	state.assign_echo("workshop")
	state.advance(894000)
	var legacy := state.snapshot()
	legacy.erase("hand")
	legacy["saved_at_ms"] = 100000
	var file := FileAccess.open(path + ".json", FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	await _restart(path)
	state = _game.state
	if _button("Workbench").is_visible_in_tree() or not state.radio_solved:
		return false
	for id in [
		"Settings", "English", "Large", "Reduced", "ExtrasTab", "HandMode", "Back", "Workbench"
	]:
		await _tap(id)
	if not _bench_fits() or not state.hand.installed.is_empty() or state.income() != 9:
		return false
	var start := state.fear
	_hold("Assemble", 5500)
	if state.hand.steps("whisk") != 11:
		return false
	await _restart(path)
	return await _finish_whisk(start) and await _swap_tools(path)


func _finish_whisk(start: float) -> bool:
	var state := _game.state
	await _tap("Workbench")
	if not _order("whisk", 11, 0):
		return false
	await _language("Russian")
	if not _order("whisk", 11, 0):
		return false
	await _tap("Assemble")
	var credit := _game.find_child("Manual", true, false) as Label
	if not _order("whisk", 12, 0) or not credit.is_visible_in_tree() or credit.text != "+2,25":
		printerr("R11 missing impulse ", credit.text)
		return false
	_game.advance(500)
	if state.fear - start != 81 or state.hand.installed != "whisk" or not state.radio_letter:
		printerr("R11 reload ", state.snapshot())
		return false
	await _tap("Journal")
	await _tap("JournalBack")
	return state.radio_letter_read and _button("InstallTool").disabled


func _swap_tools(path: String) -> bool:
	var state := _game.state
	await _tap("Tongs")
	if not _order("tongs", 12, 0):
		return false
	var start := state.fear
	var last := _button("Assemble").get_global_rect().get_center()
	_hold("Assemble", 6000)
	await _viewport.get_tree().process_frame
	_touch(last, true)
	_touch(last, false)
	if state.fear - start != 81 or state.hand.installed != "whisk" or not _order("tongs", 12, 12):
		return false
	if not _fits(["Whisk", "Tongs", "InstallTool", "LeaveBench", "VisitNina"]):
		return false
	print("R11 restored ", _viewport.size, " 9/s, 6s hold = ", state.fear - start)
	start = state.fear
	for id in ["InstallTool", "Whisk", "InstallTool", "Tongs", "InstallTool", "VisitNina"]:
		await _tap(id)
	if (
		state.fear != start
		or state.room != "kitchen"
		or _label("Line") != _game.tr("hand.nina.tongs")
	):
		return false
	await _restart(path)
	state = _game.state
	return (
		state.hand.installed == "tongs"
		and state.fear == start
		and state.income() == 9
		and state.echo == "workshop"
		and state.radio_letter_read
		and _game.options.hand
		and _label("Line") == _game.tr("hand.nina.tongs")
		and await _read_letter_and_disable()
	)


func _read_letter_and_disable() -> bool:
	var before := _game.state.snapshot()
	await _tap("Journal")
	if not _button("SemyonLetter").is_visible_in_tree() or _button("SemyonLetter").disabled:
		return false
	await _tap("SemyonLetter")
	if _label("LetterBody") != _game.tr("journal.radio_letter"):
		return false
	await _tap("JournalBack")
	if _label("Line") != _game.tr("hand.nina.tongs") or _game.state.snapshot() != before:
		return false
	for id in ["Settings", "ExtrasTab", "HandMode", "Back"]:
		await _tap(id)
	return (
		not _game.options.hand
		and not _game._bench._kitchen.is_visible_in_tree()
		and not _game._bench.reaction_icon.visible
		and _label("Line") == _game.tr("game.solved_line")
		and _game.state.snapshot() == before
		and _game.state.income() == 9
	)


func test_tongs_resume_after_pause_and_restart(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _tongs_slot)


func _tongs_slot() -> bool:
	var path := "user://tongs_test_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	await _restart(path)
	var state := _game.state
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	_game.enter("workshop")
	for id in ["Settings", "Russian", "ExtrasTab", "HandMode", "Back", "Workbench", "Tongs"]:
		await _tap(id)
	_hold("Assemble", 5500)
	_game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_game.time_source = func() -> int: return 160000
	_game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	_game.advance(7000)
	await _tap("LeaveBench")
	_game.advance(1000)
	var notice := _game.find_child("ReturnNotice", true, false) as Label
	var ok := notice.is_visible_in_tree() and notice.text.contains("60")
	await _restart(path)
	state = _game.state
	await _language("English")
	await _tap("Workbench")
	ok = ok and _button("Assemble").text.contains("Sugar tongs") and _order("tongs", 0, 11)
	await _tap("Assemble")
	ok = ok and state.hand.installed == "tongs" and _order("tongs", 0, 12)
	ok = ok and await _whisk_second()
	_game.free()
	for suffix in [".json", ".json.bak", ".cfg"]:
		if FileAccess.file_exists(path + suffix):
			if DirAccess.remove_absolute(path + suffix) != OK:
				return false
	return ok


func _whisk_second() -> bool:
	await _tap("Whisk")
	_hold("Assemble", 6000)
	await _viewport.get_tree().process_frame
	var state := _game.state
	if not _order("whisk", 12, 12) or state.hand.installed != "tongs":
		return false
	var start := state.fear
	await _tap("VisitNina")
	var price := _button("QuickSpoon").get_global_rect().get_center()
	_touch(price, true)
	if _game._bench.reaction_icon.visible or _label("Line") == _game.tr("hand.nina.tongs"):
		return false
	_touch(price, false, true)
	if not _game._bench.reaction_icon.is_visible_in_tree():
		return false
	if _label("Line") != _game.tr("hand.nina.tongs") or _game._bench._kitchen._tool != "tongs":
		return false
	for id in ["House", "WorkshopDoor", "Workbench", "InstallTool", "VisitNina"]:
		await _tap(id)
	return (
		state.hand.installed == "whisk"
		and _game._bench._kitchen._tool == "whisk"
		and _label("Line") == _game.tr("hand.nina.whisk")
		and state.fear == start
		and state.income() == 1
	)


func test_hand_visit_preserves_kitchen_meeting(tree: SceneTree) -> bool:
	for locale in ["ru", "en"]:
		if not await _at_all_sizes(tree, _after_tea.bind(locale)):
			return false
	return true


func _after_tea(locale: String) -> bool:
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language(locale)
	var state := _game.state
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	_game.options.hand = true
	_game.enter("workshop")
	await _viewport.get_tree().process_frame
	for order in [["photo", "spoon"], ["photo"], ["photo", "spoon"]]:
		for item: String in order:
			state.tea.choose(item)
		if not state.tea.submit():
			return false
	_game.refresh()
	await _viewport.get_tree().process_frame
	await _tap("Workbench")
	_hold("Assemble", 6000)
	await _viewport.get_tree().process_frame
	await _tap("VisitNina")
	var before := state.snapshot()
	if not await _inspect_and_return("hand.nina.whisk"):
		return false
	await _tap("House")
	await _tap("KitchenDoor")
	if not await _inspect_and_return("tea.meeting.kitchen"):
		return false
	for id in ["House", "WorkshopDoor", "Workbench", "VisitNina"]:
		await _tap(id)
	if _label("Line") != tr("hand.nina.whisk") or state.snapshot() != before:
		return false
	await _tap("Tea")
	await _tap("TeaVisit")
	if state.tea.destination != "kitchen" or _label("Line") != tr("tea.meeting.kitchen"):
		return false
	return await _return_via_reels() and await _visit_with_flour()


func _inspect_and_return(key: String) -> bool:
	var icon := _game._bench.reaction_icon
	var rate := _game.state.income()
	var expected := key == "hand.nina.whisk"
	if _label("Line") != _game.tr(key) or icon.is_visible_in_tree() != expected:
		return false
	await _tap("Inspect")
	if _label("Line") != _game.tr("knock.clue") or icon.is_visible_in_tree():
		return false
	await _tap("Inspect")
	return (
		_label("Line") == _game.tr(key)
		and icon.is_visible_in_tree() == expected
		and _game.state.income() == rate
	)


func _return_via_reels() -> bool:
	var state := _game.state
	state.radio = true
	state.reels.install("kitchen")
	state.reels.install("workshop")
	_game.refresh()
	await _viewport.get_tree().process_frame
	for id in ["House", "WorkshopDoor", "Workbench", "VisitNina"]:
		await _tap(id)
	if _label("Line") != tr("hand.nina.whisk"):
		return false
	await _tap("Reels")
	await _tap("HearWorkshop")
	if state.room != "workshop":
		return false
	await _tap("HearKitchen")
	await _tap("CloseReels")
	if state.room != "kitchen" or not _game.speech.is_visible_in_tree():
		return false
	return state.tea.destination == "kitchen" and _label("Line") == tr("tea.meeting.kitchen")


func _visit_with_flour() -> bool:
	_game.options.flour = true
	var trail := _game.state.flour
	trail.choose("bowl")
	trail.blink(3)
	_game.refresh()
	var saved := _game.state.snapshot()
	for id in ["House", "WorkshopDoor", "Workbench", "VisitNina"]:
		await _tap(id)
	if not _game._bench.reaction_icon.is_visible_in_tree() or _game._flour.biscuit.visible:
		printerr("Flour hid Nina's reaction")
		return false
	if not await _inspect_and_return("hand.nina.whisk"):
		return false
	await _tap("House")
	await _tap("KitchenDoor")
	return _game._flour.biscuit.is_visible_in_tree() and _game.state.snapshot() == saved
