extends "res://tests/playtests/break_case.gd"


func test_payback_and_live_first_return_frame(tree: SceneTree) -> bool:
	return await each_size(tree, _compare)


func _compare() -> bool:
	await launch(false, false)
	if not await _frame("a"):
		return false
	var original := _viewport.get_texture().get_image()
	var state := _game.state.snapshot()
	await launch(true, false)
	if not await _frame("b") or state != _game.state.snapshot():
		return false
	var variant := _viewport.get_texture().get_image()
	if Snapshot.matches(original, variant):
		printerr("No visible payback")
		return false
	var area := Rect2i(trial._payback.get_global_rect())
	variant.blit_rect(original, area, area.position)
	if not Snapshot.matches(original, variant):
		printerr("Trial differs outside the payback line")
		return false
	return await _live_short_break() and await _long_break()


func _live_short_break() -> bool:
	await tap("ReelWorkshop")
	if trial._payback.visible or _game.state.fear != 1080:
		return false
	# An independently settled reference catches stale pixels even when state has
	# already advanced and the Label text is correct in memory.
	await tap("Break")
	await RenderingServer.frame_post_draw
	var reference := _viewport.get_texture().get_image()
	await launch(true, false)
	await tap("ReelWorkshop")
	await RenderingServer.frame_post_draw
	trial.set_process(true)
	var point := _button("Break").get_global_rect().get_center()
	_touch(point, true)
	_touch(point, false)
	if not await Snapshot.check(_viewport, "r45_short_" + language, true):
		return false
	var actual := _viewport.get_texture().get_image()
	if not Snapshot.matches(reference, actual):
		printerr("R45 stale return pixels at ", size)
		return false
	var cup := _button("ReelKitchen")
	if (
		not cup.disabled
		or _game.state.fear != 4792.5
		or not cup_title().contains(GameText.number(7.5))
	):
		printerr("R45 missed first frame at ", _game.state.elapsed_ms, " ", cup_title())
		return false
	var frames := 0
	while cup.disabled and frames < 22:
		await RenderingServer.frame_post_draw
		frames += 1
	trial.set_process(false)
	print("R45 short return ", language, " ", size, " ready after ", frames, " frames")
	if (
		cup.disabled
		or frames < 19
		or frames > 21
		or _game.state.elapsed_ms != 165334
		or _game.state.reels.level("kitchen") != 2
		or not cup_title().contains(_game.tr("break.buy"))
	):
		return false
	return await _frame("ready")


func _long_break() -> bool:
	await launch(true, true)
	await tap("ReelWorkshop")
	await tap("Break")
	if _game.state.fear != 5580 or not await _frame("long"):
		return false
	await tap("ReelKitchen")
	if _game.state.fear != 780 or not await _frame("both"):
		return false
	await tap("CloseReels")
	await tap("BreakVisit")
	await tap("BreakVisit")
	return (
		_game.state.room == "kitchen"
		and _game.state.reels.level("kitchen") == 3
		and trial._deck.art.is_visible_in_tree()
		and await _frame("cup")
	)


func _frame(key: String) -> bool:
	await settle()
	return fits() and await Snapshot.check(_viewport, "r45_%s_%s" % [key, language], true)
