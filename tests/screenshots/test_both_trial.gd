extends "res://tests/playtests/both_case.gd"


func test_total_and_quiet_concerts(tree: SceneTree) -> bool:
	return await each_size(tree, _compare)


func _compare() -> bool:
	await launch(false)
	if not await _frame("a"):
		return false
	var a := viewport.get_texture().get_image()
	await launch(true)
	if not await _frame("b"):
		return false
	var b := viewport.get_texture().get_image()
	if Snapshot.matches(a, b):
		return false
	var area := Rect2i(trial._total.get_global_rect())
	b.blit_rect(a, area, area.position)
	if not Snapshot.matches(a, b):
		printerr("R65 variants differ outside the total")
		return false
	await tap("Journal")
	if not await _frame("letter"):
		return false
	await tap("JournalBack")
	return await _concert("Kitchen") and await _concert("Workshop")


func _concert(first: String) -> bool:
	await launch(true)
	await tap("Reel" + first)
	if not await _frame(first.to_lower() + "_first"):
		return false
	advance(10000)
	await tap("Reel" + ("Workshop" if first == "Kitchen" else "Kitchen"))
	advance(500)
	await tap("Reel" + first)
	if not await _frame(first.to_lower() + "_listen"):
		return false
	await tap("CloseReels")
	advance(2000)
	if not await _frame(first.to_lower() + "_room"):
		return false
	var still := viewport.get_texture().get_image()
	advance(300)
	await RenderingServer.frame_post_draw
	if not Snapshot.matches(still, viewport.get_texture().get_image()):
		return false
	return await _visible_in_gray(still)


func _visible_in_gray(finale: Image) -> bool:
	# Compare the same reduced-motion room without its last prop. Ignore hue.
	var art := trial.deck.art
	art.present(trial.state.room, 4, trial.state.elapsed_ms, true, false)
	await RenderingServer.frame_post_draw
	var previous := viewport.get_texture().get_image()
	var box := Rect2i(art.get_global_rect())
	var changed := 0
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var before := previous.get_pixel(x, y).get_luminance()
			if absf(finale.get_pixel(x, y).get_luminance() - before) > 0.18:
				changed += 1
	return changed >= 40


func _frame(key: String) -> bool:
	await settle()
	return await Snapshot.check(viewport, "r65_%s_%s" % [key, language], true) and fits()
