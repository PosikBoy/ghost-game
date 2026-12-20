extends RefCounted

const Snapshot := preload("res://tests/screenshots/snapshot.gd")
const MAIN := preload("res://main/main.tscn")


func test_bilingual_kitchen(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var passed := true
	for size in Snapshot.SIZES:
		for locale in ["ru", "en"]:
			if not await _frames(tree, size, locale):
				passed = false
	TranslationServer.set_locale(original)
	return passed


func _frames(tree: SceneTree, size: Vector2i, locale: String) -> bool:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(viewport)
	var game := MAIN.instantiate() as Main
	game.profile = ""
	game.replay_input = true
	viewport.add_child(game)
	game.set_process(false)
	game.options.reduced = true
	game.set_language(locale)
	var passed := await _frame(game, viewport, "kitchen_" + locale)
	var center := _lamp(game)
	game.options.large = true
	game.refresh()
	await tree.process_frame
	await tree.process_frame
	var large_center := _lamp(game)
	_touch(viewport, large_center, true)
	passed = await _frame(game, viewport, "nina_large_" + locale, large_center) and passed

	game.options.large = false
	game.refresh()
	for points in [7, 11, 12]:
		game.advance(points * 500 - game.state.elapsed_ms)
		if game.state.fear != points:
			printerr("Incorrect balance for snapshot: ", game.state.fear, " expected ", points)
			passed = false
		var label := "kitchen_%d_%s" % [points, locale]
		passed = await _frame(game, viewport, label, center) and passed
	_touch(viewport, large_center, false)
	var buy := (game.find_child("BuyLamp", true, false) as Button).get_global_rect().get_center()
	_touch(viewport, buy, true)
	passed = await _frame(game, viewport, "lamp_preview_" + locale, center) and passed
	_touch(viewport, buy, false)
	passed = await _frame(game, viewport, "automated_" + locale) and passed
	if not await _auto_blink(game, viewport):
		printerr("No automatic lamp pulse on ", size, " / ", locale)
		passed = false
	game.options.reduced = true
	game.options.large = true
	game.advance(32000)
	var target := game.find_child("QuickBulb", true, false) as Button
	var target_point := target.get_global_rect().get_center()
	_touch(viewport, target_point, true)
	_touch(viewport, target_point, false)
	passed = await _frame(game, viewport, "shelf_goal_" + locale) and passed
	game.advance(2000)
	for item in ["QuickSpoon", "QuickBulb"]:
		var control := game.find_child(item, true, false) as Button
		var point := control.get_global_rect().get_center()
		_touch(viewport, point, true)
		if item == "QuickSpoon":
			passed = await _frame(game, viewport, "shelf_buy_" + locale) and passed
		_touch(viewport, point, false)
		passed = await _frame(game, viewport, item.to_lower() + "_" + locale) and passed
		game.advance(20000)
	if game.state.income() != 5:
		passed = false
	viewport.free()
	return passed


func _touch(viewport: SubViewport, point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.pressed = down
	viewport.push_input(event, true)


func _lamp(game: Main) -> Vector2:
	return game.kitchen.get_global_transform_with_canvas() * game.kitchen.lamp_center()


func _auto_blink(game: Main, viewport: SubViewport) -> bool:
	# Freeze ambient animation and wait past the manual pulse before sampling.
	game.kitchen.set_process(false)
	game.options.reduced = false
	game.advance(1000)
	var area := Rect2i((game.find_child("Lamp", true, false) as Control).get_global_rect())
	await RenderingServer.frame_post_draw
	var lit := viewport.get_texture().get_image().get_region(area)
	game.advance(500)
	await RenderingServer.frame_post_draw
	var dim := viewport.get_texture().get_image().get_region(area)
	game.advance(500)
	await RenderingServer.frame_post_draw
	var next := viewport.get_texture().get_image().get_region(area)
	return not Snapshot.matches(lit, dim) and Snapshot.matches(lit, next)


func _frame(game: Main, viewport: SubViewport, label: String, center := Vector2.ZERO) -> bool:
	for i in range(3):
		await viewport.get_tree().process_frame
	var lamp := game.find_child("Lamp", true, false) as Control
	var aligned := lamp.get_global_rect().get_center().is_equal_approx(_lamp(game))
	if not aligned or (center != Vector2.ZERO and not center.is_equal_approx(_lamp(game))):
		printerr(
			"Lamp moved or missed its target: ", label, " / ", viewport.size, " / ", _lamp(game)
		)
		aligned = false
	var controls_fit := _check_controls(game, viewport.size)
	return await Snapshot.check(viewport, label, true) and aligned and controls_fit


func _check_controls(game: Main, size: Vector2i) -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(size))
	var previous: Array[Rect2] = []
	var action := "Reply" if game.state.stage == GameState.AUTOMATED else "BuyLamp"
	var ids := ["Lamp", "Flash", action, "Settings"]
	if action == "Reply":
		ids.append_array(["QuickSpoon", "QuickBulb"])
	for id in ids:
		var button := game.find_child(id, true, false) as Control
		var rect := button.get_global_rect()
		if (
			not button.is_visible_in_tree()
			or not bounds.encloses(rect)
			or rect.size.x < 48
			or rect.size.y < 48
		):
			printerr("Incorrect button bounds ", id, rect, " on ", size)
			return false
		for other in previous:
			if rect.grow(8).intersects(other):
				printerr("Insufficient space around ", id, rect, " near ", other, " on ", size)
				return false
		previous.append(rect)
	return true
