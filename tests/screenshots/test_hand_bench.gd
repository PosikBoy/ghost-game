extends "res://tests/functional/episode_case.gd"


func test_workbench_and_ninas_attachments(tree: SceneTree) -> bool:
	var muted := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var passed := await _at_all_sizes(tree, _both, true)
	AudioServer.set_bus_mute(0, muted)
	return passed


func _both() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	_game.options.hand = true
	for locale in ["ru", "en"]:
		var state := GameState.new()
		_game.state = state
		state.stage = GameState.AUTOMATED
		state.solved = true
		state.workshop_unlocked = true
		state.radio_solved = true
		state.open_room("workshop")
		_game.set_language(locale)
		if not await _frame("bench_entry_" + locale):
			return false
		if not await _plans(locale):
			return false
		for steps in [4, 8, 12]:
			var point := _button("Assemble").get_global_rect().get_center()
			_touch(point, true)
			_game.advance(2000)
			_touch(point, false)
			if not await _frame("bench_%d_%s" % [steps, locale]):
				return false
		state.assign_echo("kitchen")
		_game.advance(900000)
		await _tap("VisitNina")
		if not state.letter or not await _frame("tea_swirl_" + locale):
			return false
		if not await _tongs(locale):
			return false
	return true


func _plans(locale: String) -> bool:
	await _tap("Workbench")
	await _tap("Whisk")
	if not await _frame("bench_plan_" + locale):
		return false
	var whisk := _label("OrderLine")
	await _tap("Tongs")
	if not await _frame("bench_tongs_" + locale):
		return false
	var state := _game.state
	if state.hand.selected != "tongs" or _label("OrderLine") == whisk:
		return false
	await _tap("Whisk")
	return (
		state.hand.selected == "whisk"
		and _label("OrderLine") == whisk
		and state.fear == 0
		and state.hand.steps("whisk") == 0
		and state.hand.steps("tongs") == 0
	)


func _tongs(locale: String) -> bool:
	var state := _game.state
	for id in ["House", "WorkshopDoor", "Workbench", "Tongs"]:
		await _tap(id)
	for count in 12:
		await _tap("Assemble")
	if not await _frame("bench_swap_" + locale):
		return false
	await _tap("InstallTool")
	await _tap("VisitNina")
	if state.room != "kitchen" or state.hand.installed != "tongs":
		printerr("Bench route failed ", state.snapshot())
		return false
	if not await _frame("sugar_steps_" + locale):
		return false
	return true


func _frame(label: String) -> bool:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame
	if _game.size != Vector2(_viewport.size):
		printerr("Overflow ", label, " ", _game.size)
		return false
	if label.begins_with("bench_") and not label.begins_with("bench_entry_"):
		if not _bench_fits():
			printerr("Bench layout failed ", label, " at ", _viewport.size)
			return false
	return await Snapshot.check(_viewport, label, true)


func _bench_fits() -> bool:
	var hand := _game.state.hand
	var complete := hand.steps(hand.selected) == 12
	var ids := ["Whisk", "Tongs", "LeaveBench", "Journal", "Settings"]
	ids.append("InstallTool" if complete else "Assemble")
	if not hand.installed.is_empty():
		ids.append("VisitNina")
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var targets: Array[Rect2] = []
	for id: String in ids:
		var button := _button(id)
		var rect := button.get_global_rect()
		if (
			not button.is_visible_in_tree()
			or not bounds.encloses(rect)
			or rect.size.x < 48
			or rect.size.y < 48
		):
			printerr("Invalid bench target ", id, " ", rect)
			return false
		for other in targets:
			if rect.grow(8).intersects(other):
				printerr("Insufficient gap around ", id, " ", rect, " near ", other)
				return false
		targets.append(rect)
	if complete:
		return true
	for id: String in ["OrderAddress", "OrderLine"]:
		var label := _game.find_child(id, true, false) as Label
		var area := label.get_global_rect()
		if not bounds.encloses(area) or not _readable(label, 1 if id == "OrderAddress" else 2):
			printerr("Clipped order ", id, " ", area, " ", label.text)
			return false
		for other in targets:
			if area.intersects(other):
				printerr("Order overlaps ", id, " ", area, " with ", other)
				return false
		targets.append(area)
	return true


func _readable(label: Label, limit: int) -> bool:
	var lines := label.get_line_count()
	var text := label.tr(label.text)
	if (
		not label.is_visible_in_tree()
		or text.strip_edges().is_empty()
		or lines < 1
		or lines > limit
		or label.get_visible_line_count() < lines
	):
		return false
	var font := label.get_theme_font("font")
	var pt := label.get_theme_font_size("font_size")
	var width := -1.0 if label.autowrap_mode == TextServer.AUTOWRAP_OFF else label.size.x
	var extent := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, pt)
	return extent.x <= label.size.x
