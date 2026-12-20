extends RefCounted

const MAIN := preload("res://main/main.tscn")


func test_resume_and_buy_in_other_language(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var path := "user://relaunch_%d" % Time.get_ticks_usec()
	var viewport := SubViewport.new()
	viewport.size = Vector2i(320, 640)
	tree.root.add_child(viewport)
	var game := _create(viewport, path)
	game.set_language("ru")
	game.state.press()
	game.advance(5500)
	game.state.release()
	game.set_language("en")
	game.free()
	game = _create(viewport, path)
	await tree.process_frame
	var ok := game.state.fear == 11 and game.options.language == "en"
	var buy := game.find_child("BuyLamp", true, false) as Button
	ok = ok and buy.disabled and buy.text.contains("11/12")
	game.state.press()
	game.state.release()
	game.refresh()
	buy.emit_signal("confirmed")
	game.free()
	game = _create(viewport, path)
	ok = (
		ok
		and game.state.income() == 1
		and not game.state.buy_lamp()
		and game.options.language == "en"
	)
	game.state.add_fear(98)
	game.refresh()
	for product in ["QuickBulb", "QuickSpoon"]:
		(game.find_child(product, true, false) as ActionButton).confirmed.emit()
	game.set_language("ru")
	game.free()
	game = _create(viewport, path)
	ok = (
		ok
		and game.state.fear == 2
		and game.state.income() == 5
		and not game.state.solved
		and game.options.language == "ru"
	)
	viewport.free()
	for suffix in [".json", ".json.bak", ".cfg"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	TranslationServer.set_locale(original)
	return ok


func _create(viewport: SubViewport, path: String) -> Main:
	var game := MAIN.instantiate() as Main
	game.profile = path
	game.time_source = func() -> int: return 100000
	viewport.add_child(game)
	game.set_process(false)
	return game
