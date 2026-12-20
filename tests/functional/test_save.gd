extends RefCounted

const MAIN := preload("res://main/main.tscn")

var _path := "user://test_progress_%s_%s.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func test_offline_credit_survives_relaunch_once(_tree: SceneTree) -> bool:
	var state := GameState.new()
	state.add_fear(12)
	state.buy_lamp()
	var ok := (
		SaveGame.new(_path).load_into(state, 1000)
		and SaveGame.new(_path).save(state, 1000)
		and SaveGame.new(_path).load_into(state, 36001000)
		and state.fear == 28800.0
		and SaveGame.new(_path).load_into(state, 36001000)
		and state.fear == 28800.0
		and SaveGame.new(_path).save(state, 1000)
		and SaveGame.new(_path).load_into(state, 36002000)
		and state.fear == 28801.0
	)
	_cleanup()
	return ok


func test_corrupt_primary_recovers_last_good_backup(_tree: SceneTree) -> bool:
	var state := GameState.new()
	var save := SaveGame.new(_path)
	state.add_fear(15)
	state.buy_lamp()
	var ok := save.save(state, 1000)
	state.add_fear(100)
	ok = ok and save.save(state, 2000) and _replace_primary("{")
	ok = (
		ok
		and save.load_into(state, 3000)
		and save.recovered
		and state.fear == 5.0
		and save.load_into(state, 3000)
		and not save.recovered
		and state.fear == 5.0
	)
	_cleanup()
	return ok


func test_newer_save_remains_untouched_even_with_valid_backup(_tree: SceneTree) -> bool:
	var state := GameState.new()
	var save := SaveGame.new(_path)
	var future := JSON.stringify({"version": GameState.SAVE_VERSION + 1})
	var ok := save.save(state, 1000) and save.save(state, 2000) and _replace_primary(future)
	state.add_fear(25)
	ok = (
		ok
		and not save.load_into(state, 3000)
		and state.fear == 25.0
		and not save.save(state, 4000)
		and FileAccess.get_file_as_string(_path) == future
	)
	_cleanup()
	return ok


func _replace_primary(text: String) -> bool:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if file == null:
		return false
	var ok := file.store_string(text)
	file.close()
	return ok


func _cleanup() -> void:
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(_path + suffix):
			DirAccess.remove_absolute(_path + suffix)


func test_main_reopens_offer_after_language_change(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var game := MAIN.instantiate() as GameMain
	game.manual = true
	tree.root.add_child(game)
	game.set_language("ru")
	game.state.press()
	game.state.advance(5500)
	game.state.release()
	game.set_language("en")
	var ok := SaveGame.new(_path).save(game.state, 500)
	game.free()
	game = MAIN.instantiate() as GameMain
	game.manual = true
	ok = ok and SaveGame.new(_path).load_into(game.state, 500)
	tree.root.add_child(game)
	game.set_language("en")
	var button := game.get_node("%Controls/Buy") as ActionButton
	ok = (
		ok
		and game.state.fear == 11
		and button.disabled
		and button.accessibility_name.contains("11/12")
	)
	game.free()
	_cleanup()
	TranslationServer.set_locale(original)
	return ok
