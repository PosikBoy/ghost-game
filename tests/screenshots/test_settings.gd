extends RefCounted

const Snapshot := preload("res://tests/screenshots/snapshot.gd")
const MAIN := preload("res://main/main.tscn")


func test_settings_states(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var passed := true
	for size in Snapshot.SIZES:
		for language in ["ru", "en"]:
			if not await _frame(tree, size, language, false):
				passed = false
			if size.x == 320 and not await _frame(tree, size, language, true):
				passed = false
	TranslationServer.set_locale(original)
	return passed


func _frame(tree: SceneTree, size: Vector2i, language: String, system: bool) -> bool:
	var viewport := SubViewport.new()
	viewport.size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	tree.root.add_child(viewport)
	var game := MAIN.instantiate() as GameMain
	game.manual = true
	viewport.add_child(game)
	game.get_node("%Kitchen").set_process(false)
	game.prefs.large = size.x != 360
	game.prefs.reduced = language == "en"
	game.prefs.language = "system" if system else language
	game.prefs.device_language = "ru_RU" if language == "ru" else "fr_FR"
	game.prefs.apply()
	game.render_state()
	(game.get_node("%Settings") as Button).pressed.emit()
	for i in range(3):
		await tree.process_frame
	var label := "settings_system_" if system else "settings_switches_"
	var matched := await Snapshot.check(viewport, label + language, true)
	var grayscale := _check_contrast(game, viewport.get_texture().get_image())
	viewport.free()
	return matched and grayscale


# Sample the checkmark and both ends of each switch without using hue.
func _check_contrast(game: GameMain, image: Image) -> bool:
	var menu := game.get_node("%Modal").get_child(0)
	var marked := false
	for button: Button in menu.find_children("*", "Button", true, false):
		var rect := button.get_global_rect()
		var x := int(rect.end.x)
		var y := int(rect.get_center().y)
		if button.text in ["game.large_text", "game.reduced"]:
			var on := game.prefs.large if button.text == "game.large_text" else game.prefs.reduced
			var left := image.get_pixel(x - 40, y - 6).get_luminance()
			var right := image.get_pixel(x - 16, y - 6).get_luminance()
			if absf(left - right) < 0.3 or (left > right) != on:
				printerr("Switch contrast ", button.name, " ", left, " ", right)
				return false
		elif (
			button.name
			== {"ru": "Russian", "en": "English", "system": "System"}[game.prefs.language]
		):
			var mark := image.get_pixel(int(rect.position.x) + 19, y + 2).get_luminance()
			var background := image.get_pixel(int(rect.position.x) + 19, y - 5).get_luminance()
			marked = mark - background > 0.5
	if not marked:
		printerr("Language mark missing ", game.prefs.language)
	return marked
