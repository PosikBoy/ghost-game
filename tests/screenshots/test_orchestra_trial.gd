extends "res://tests/playtests/orchestra_case.gd"


func test_three_pairs_and_quiet_performance(tree: SceneTree) -> bool:
	return await each_size(tree, _compare)


func _compare() -> bool:
	await launch(false)
	if not await _frame("initial"):
		return false
	var unmarked := viewport.get_texture().get_image()
	await tap("Goal")
	if not await _frame("a"):
		return false
	var a := viewport.get_texture().get_image()
	await launch(true)
	await RenderingServer.frame_post_draw
	if not Snapshot.matches(unmarked, viewport.get_texture().get_image()):
		printerr("R74 changed the trial before the goal was marked")
		return false
	await tap("Goal")
	if not await _frame("early"):
		return false
	return _outside_forecast(a, viewport.get_texture().get_image()) and await _other_starts()


func _outside_forecast(a: Image, b: Image) -> bool:
	if Snapshot.matches(a, b):
		return false
	var area := Rect2i(trial.deck._forecast.get_global_rect())
	b.blit_rect(a, area, area.position)
	if not Snapshot.matches(a, b):
		printerr("R74 unexpected difference outside forecast")
		return false
	return true


func _other_starts() -> bool:
	for amount in [25830, 30000]:
		await launch(true, amount)
		await tap("Goal")
		if not await _frame("tie" if amount == 25830 else "late"):
			return false
	return await _concert()


func _concert() -> bool:
	await tap("ReelWorkshop")
	advance(2000)
	if not await _frame("dial"):
		return false
	await tap("Skip")
	if not await _frame("house"):
		return false
	await tap("WorkshopDoor")
	if not await _quiet_room("workshop", 1):
		return false
	await tap("Shelf")
	await tap("ReelKitchen")
	advance(2000)
	if not await _frame("paid"):
		return false
	await tap("ReelKitchen")
	await tap("Home")
	await tap("KitchenDoor")
	advance(2000)
	return await _quiet_room("music", 5)


func _quiet_room(key: String, level: int) -> bool:
	if not await _frame(key) or not trial.options.reduced or trial._header.is_visible_in_tree():
		return false
	var still := viewport.get_texture().get_image()
	advance(300)
	await RenderingServer.frame_post_draw
	if not Snapshot.matches(still, viewport.get_texture().get_image()):
		return false
	var art := trial.deck.art
	art.present(trial.state.room, level - 1, 0, true, false)
	await RenderingServer.frame_post_draw
	var previous := viewport.get_texture().get_image()
	var box := Rect2i(art.get_global_rect())
	var changed := 0
	for y in range(box.position.y, box.end.y):
		for x in range(box.position.x, box.end.x):
			var old := previous.get_pixel(x, y).get_luminance()
			if absf(still.get_pixel(x, y).get_luminance() - old) > 0.18:
				changed += 1
	trial._render()
	return changed >= 40


func _frame(key: String) -> bool:
	await settle()
	return await Snapshot.check(viewport, "r74_%s_%s" % [key, language], true) and fits()
