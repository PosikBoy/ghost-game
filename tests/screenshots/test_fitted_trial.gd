extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/fitted_trial.gd")
const TARGETS := ["Whisk", "Tongs", "InstallTool", "LeaveBench", "VisitNina", "Journal", "Settings"]

var _image: Image


func test_fitted_tool_and_both_kitchen_effects(tree: SceneTree) -> bool:
	var muted := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var passed := true
	for language in ["ru", "en"]:
		passed = await _at_all_sizes(tree, _compare.bind(language), true) and passed
	AudioServer.set_bus_mute(0, muted)
	return passed


func _compare(language: String) -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	Trial.start(_game, false, language)
	if not await _frame("a", language) or not _bench(false, "whisk"):
		return false
	var original := _image
	var geometry := _geometry()
	var saved := _game.state.snapshot()
	Trial.start(_game, true, language)
	if not await _frame("b", language) or not _bench(true, "whisk"):
		return false
	if _geometry() != geometry or _game.state.snapshot() != saved:
		printerr("R59 moved the controls or changed the save")
		return false
	if not _only_whisk_changed(original):
		return false
	await _tap("InstallTool")
	if not await _frame("swap", language) or not _bench(true, "tongs"):
		return false
	return await _visit_both(language)


func _only_whisk_changed(original: Image) -> bool:
	var area := Rect2i(_button("Whisk").get_global_rect())
	if Snapshot.matches(original, _image):
		printerr("R59 missing visible change on Whisk")
		return false
	_image.blit_rect(original, area, area.position)
	if not Snapshot.matches(original, _image):
		printerr("R59 changed pixels outside Whisk at ", _viewport.size)
		return false
	return true


func _bench(variant_b: bool, installed: String) -> bool:
	var hand := _game.state.hand
	var status := _game.tr("hand.in_use")
	if (
		_game.state.room != "workshop"
		or hand.selected != "tongs"
		or hand.installed != installed
		or _button("InstallTool").disabled != (installed == "tongs")
		or status == "hand.in_use"
		or status.is_empty()
	):
		return false
	for tool: String in ["whisk", "tongs"]:
		var button := _button(tool.capitalize())
		var fitted := tool == installed
		if (
			button.disabled
			or hand.steps(tool) != 12
			or not button.text.contains(_game.tr("hand." + tool))
			or not button.text.contains("12 / 12")
			or button.text.contains("✓") != (fitted and not variant_b)
			or button.text.contains(status) != (fitted and variant_b)
		):
			printerr("R59 incorrect tool label: ", tool, " ", button.text)
			return false
	return _targets_fit()


func _geometry() -> Array[Rect2]:
	var areas: Array[Rect2] = []
	for id in TARGETS:
		areas.append(_button(id).get_global_rect())
	return areas


func _targets_fit() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas := _geometry()
	for i in TARGETS.size():
		var button := _button(TARGETS[i])
		var rect := areas[i]
		if (
			not button.is_visible_in_tree()
			or not bounds.encloses(rect)
			or rect.size.x < 48
			or rect.size.y < 48
		):
			printerr("R59 inaccessible target ", button.name, " ", rect)
			return false
		for j in i:
			if rect.grow(8).intersects(areas[j]):
				printerr("R59 insufficient gap between ", button.name, " and ", TARGETS[j])
				return false
		if TARGETS[i] not in ["Settings", "Journal"] and not _readable(button):
			return false
	return true


func _readable(button: Button) -> bool:
	var text := button.tr(button.text)
	var font := button.get_theme_font("font")
	var pt := button.get_theme_font_size("font_size")
	var extent := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt)
	var style := button.get_theme_stylebox("disabled" if button.disabled else "normal")
	var available := button.size - style.get_minimum_size()
	if text.is_empty() or extent.x > available.x or extent.y > available.y:
		printerr("R59 clipped ", button.name, ": ", text, " ", extent, " / ", available)
		return false
	return true


func _visit_both(language: String) -> bool:
	await _tap("VisitNina")
	if not await _frame("stairs", language) or not _at_nina("tongs"):
		return false
	var stairs := _image.get_region(Rect2i(_game.kitchen.get_global_rect()))
	for id in ["House", "WorkshopDoor", "Workbench", "Whisk", "InstallTool", "VisitNina"]:
		await _tap(id)
	if not await _frame("swirl", language) or not _at_nina("whisk"):
		return false
	var swirl := _image.get_region(Rect2i(_game.kitchen.get_global_rect()))
	return stairs.get_size() == swirl.get_size() and not Snapshot.matches(stairs, swirl)


func _at_nina(tool: String) -> bool:
	return (
		_game.state.room == "kitchen"
		and _game.state.hand.installed == tool
		and _game.kitchen.is_visible_in_tree()
		and _label("Line") == _game.tr("hand.nina")
	)


func _frame(key: String, language: String) -> bool:
	for i in 3:
		await _game.get_tree().process_frame
	var id := "r59_%s_%s" % [key, language]
	if (
		not _game.options.large
		or not _game.options.reduced
		or not _game.options.hand
		or _game.size != Vector2(_viewport.size)
		or _game.state.fear != 0
	):
		printerr("R59 unexpected layout, settings or balance: ", id)
		return false
	if not await Snapshot.check(_viewport, id, true):
		return false
	_image = _viewport.get_texture().get_image()
	for y in range(3, _image.get_height(), 11):
		for x in range(3, _image.get_width(), 11):
			var pixel := _image.get_pixel(x, y)
			var high := maxi(pixel.r8, maxi(pixel.g8, pixel.b8))
			var low := mini(pixel.r8, mini(pixel.g8, pixel.b8))
			if high - low > 2:
				printerr("R59 color retained in ", id, " at ", Vector2i(x, y), ": ", pixel)
				return false
	return true
