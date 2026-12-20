extends RefCounted

const MAIN := preload("res://main/main.tscn")
const LEGACY := {
	"version": 1,
	"stage": 3,
	"fear": 96.125,
	"room": "kitchen",
	"solved": false,
	"letter": false,
	"workshop_unlocked": false,
	"elapsed_ms": 6000,
	"echo_ms": 0,
	"cooldown_ms": 0,
	"saved_at_ms": 1000
}

var _path := "user://test_upgrades_%s_%s.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func test_previous_lamp_save_and_relaunch_in_both_languages(tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var ok := _write_legacy() and _upgrade(tree)
	TranslationServer.set_locale(original)
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
		if (
			FileAccess.file_exists(_path + suffix)
			and DirAccess.remove_absolute(_path + suffix) != OK
		):
			ok = false
	return ok


func _write_legacy() -> bool:
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if not file:
		return false
	var result := file.store_string(JSON.stringify(LEGACY))
	file.close()
	return result


func _upgrade(tree: SceneTree) -> bool:
	var state := GameState.new()
	if not SaveGame.new(_path).load_into(state, 1000) or state.buy_lamp():
		return false
	if state.fear != 96.125 or state.income() != 1.0 or state.spoon or state.bulb:
		return false
	for id in ["bulb", "spoon"]:
		if not state.buy(id) or not SaveGame.new(_path).save(state, 1000):
			return false
		var game := MAIN.instantiate() as Main
		game.profile = ""
		var restored := SaveGame.new(_path).load_into(game.state, 1000)
		tree.root.add_child(game)
		game.set_process(false)
		game.set_language("ru")
		game.set_language("en")
		var same := game.state.snapshot() == state.snapshot()
		state = game.state
		game.free()
		if not restored or not same or state.buy(id):
			return false
	var reloaded := GameState.new()
	return (
		state.spoon
		and state.bulb
		and state.fear == 0.125
		and SaveGame.new(_path).load_into(reloaded, 6000)
		and reloaded.fear == 25.125
		and SaveGame.new(_path).load_into(reloaded, 6000)
		and reloaded.fear == 25.125
	)
