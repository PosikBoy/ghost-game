extends RefCounted

const Snapshot := preload("res://tests/screenshots/snapshot.gd")
const MAIN := preload("res://main/main.tscn")


func test_episode(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var ok := true
	for size in Snapshot.SIZES:
		for language: String in ["ru", "en"]:
			var view := SubViewport.new()
			view.size = size
			view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			tree.root.add_child(view)
			var game := MAIN.instantiate() as Main
			game.profile = ""
			game.replay_input = true
			view.add_child(game)
			game.set_process(false)
			game.options.language = language
			game.options.apply()
			game.options.large = size.x == 320
			game.options.reduced = true
			game.refresh()
			ok = await _frame(view, game, "arrival") and ok
			game.state.press()
			game.advance(6000)
			game.state.release()
			ok = await _frame(view, game, "vera") and ok
			(game.find_child("BuyLamp", true, false) as ActionButton).confirmed.emit()
			ok = await _frame(view, game, "auto") and ok
			game.answer(true)
			game.state.nina.choose("light")
			game.refresh()
			ok = await _frame(view, game, "pair") and ok
			game.state.nina.choose("knock")
			game.send_answer()
			game.advance(1200)
			ok = await _frame(view, game, "sixth") and ok
			var inspect := game.find_child("Inspect", true, false) as ActionButton
			inspect.confirmed.emit()
			ok = await _frame(view, game, "clue") and ok
			inspect.confirmed.emit()
			game.shift(true)
			ok = await _frame(view, game, "offer") and ok
			game.state.assign_echo("kitchen")
			game.advance(24000)
			game.state.buy("spoon")
			game.refresh()
			ok = await _frame(view, game, "shift") and ok
			game.shift(false)
			game.options.large = true
			game.overview()
			ok = await _frame(view, game, "house") and ok
			var door := game.find_child("WorkshopDoor", true, false) as ActionButton
			var unlock := game.find_child("Unlock", true, false) as ActionButton
			var area := unlock.get_global_rect()
			door.confirmed.emit()
			ok = await _frame(view, game, "door_reply") and ok
			if unlock.get_global_rect() != area:
				printerr("Purchase moved during the reply: ", size, language)
				ok = false
			game.options.large = size.x == 320
			game.advance(27000)
			game.state.buy("workshop")
			game.enter("workshop")
			ok = await _frame(view, game, "diagram") and ok
			game.answer(true)
			game.state.semyon.choose("knock")
			game.refresh()
			ok = await _frame(view, game, "radio") and ok
			game.state.semyon.choose("radio")
			game.send_answer()
			game.advance(1000)
			ok = await _frame(view, game, "semyon") and ok
			view.free()
	TranslationServer.set_locale(original)
	return ok


func _frame(view: SubViewport, game: Main, id: String) -> bool:
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	var fits := game.size == Vector2(view.size)
	if not fits:
		printerr("Overflow: ", id, game.size, view.size)
	return await Snapshot.check(view, id + "_" + game.options.language, true) and fits
