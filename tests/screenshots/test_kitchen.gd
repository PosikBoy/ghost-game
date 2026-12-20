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
	var game := MAIN.instantiate() as GameMain
	game.manual = true
	viewport.add_child(game)
	game.prefs.reduced = true
	game.set_language(locale)
	var passed := await _frame(game, viewport, "kitchen_" + locale)
	game.prefs.large = true
	game.advance(5000)
	if not await _frame(game, viewport, "lamp_nudge_" + locale):
		passed = false
	_tap_lamp(viewport, game)
	if not await _frame(game, viewport, "nina_large_" + locale):
		passed = false
	for i in range(3):
		game.advance(150)
		_tap_lamp(viewport, game)
	if not await _frame(game, viewport, "burst_" + locale):
		passed = false
	game.advance(5000)
	if not await _frame(game, viewport, "hold_hint_" + locale):
		passed = false
	game.state.fear = 11
	_tap_lamp(viewport, game, "%Controls/Flash")
	if not await _frame(game, viewport, "switch_" + locale):
		passed = false
	game.advance(500)
	for points in [7, 11, 12]:
		game.state.stage = 2
		game.state.fear = points
		game.render_state()
		var buy := game.get_node("%Controls/Buy") as ActionButton
		if buy.disabled != (points < 12):
			passed = false
		if not await _frame(game, viewport, "offer%d_%s" % [points, locale]):
			passed = false
	game.prefs.large = false
	game.cancel_input()
	game.state = load("res://tests/fixtures/states/lamp_automated.tres").duplicate(true)
	game.render_state()
	if not await _frame(game, viewport, "automated_" + locale):
		passed = false
	if not await _auto_blink(game, viewport):
		printerr("No automatic lamp pulse on ", size, " / ", locale)
		passed = false
	game.prefs.reduced = true
	game.prefs.large = true
	_tap_lamp(viewport, game)
	if not await _frame(game, viewport, "extra_" + locale):
		passed = false
	viewport.free()
	return passed


func _tap_lamp(viewport: SubViewport, game: GameMain, path := "%Lamp") -> void:
	var point := (game.get_node(path) as Control).get_global_rect().get_center()
	for down in [true, false]:
		var event := InputEventScreenTouch.new()
		event.position = point
		event.pressed = down
		viewport.push_input(event, true)


func _auto_blink(game: GameMain, viewport: SubViewport) -> bool:
	# Freeze ambient animation and measure only the lamp, outside the counter.
	game.get_node("%Kitchen").set_process(false)
	game.prefs.reduced = false
	game.render_state()
	var area := Rect2i((game.get_node("%Lamp") as Control).get_global_rect())
	await RenderingServer.frame_post_draw
	var lit := viewport.get_texture().get_image().get_region(area)
	game.advance(500)
	await RenderingServer.frame_post_draw
	var dim := viewport.get_texture().get_image().get_region(area)
	game.advance(500)
	await RenderingServer.frame_post_draw
	var next := viewport.get_texture().get_image().get_region(area)
	return not Snapshot.matches(lit, dim) and Snapshot.matches(lit, next)


func _frame(game: GameMain, viewport: SubViewport, label: String) -> bool:
	for i in range(3):
		await viewport.get_tree().process_frame
	var kitchen: Control = game.get_node("%Kitchen")
	var center: Vector2 = kitchen.global_position + kitchen.call("lamp_center")
	var target: Control = game.get_node("%Lamp")
	if not target.get_global_rect().get_center().is_equal_approx(center):
		printerr("Lamp hit area is misaligned: ", label)
		return false
	var bounds := Rect2(Vector2.ZERO, Vector2(viewport.size))
	var areas: Array[Rect2] = []
	for path in ["%Lamp", "%Controls/Flash", "%Controls/Buy", "%Settings", "%Dialogue/Text/Toggle"]:
		var button := game.get_node(path) as Control
		if not button.is_visible_in_tree():
			continue
		var rect := button.get_global_rect()
		for other in areas:
			if other.grow(8).intersects(rect):
				printerr("Controls too close: ", path, rect, other)
				return false
		areas.append(rect)
		if not bounds.encloses(rect) or rect.size.x < 48 or rect.size.y < 48:
			printerr("Incorrect button bounds ", path, rect, " on ", viewport.size)
			return false
	return await Snapshot.check(viewport, label, true)
