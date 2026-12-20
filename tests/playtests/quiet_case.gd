extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/quiet_trial.gd")
const A := preload("res://tests/playtests/quiet_a.tscn")
const B := preload("res://tests/playtests/quiet_b.tscn")

var trial: Trial
var editor: AlbumPanel
var size: Vector2i
var language := ""
var _prefix := "user://test_r67_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]


func each_size(tree: SceneTree, run: Callable) -> bool:
	for lang: String in ["ru", "en"]:
		language = lang
		for screen in Snapshot.SIZES:
			size = screen
			_viewport = SubViewport.new()
			_viewport.size = size
			_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			tree.root.add_child(_viewport)
			var ok: bool = await run.call()
			_viewport.free()
			_clean_profiles()
			if not ok:
				printerr("Quiet trial failed in ", language, " ", size)
				return false
	return true


func _clean_profiles() -> void:
	for variant: String in ["_a", "_b"]:
		for suffix: String in [".json", ".json.bak", ".json.tmp", ".cfg"]:
			var path := _prefix + variant + suffix
			if FileAccess.file_exists(path):
				DirAccess.remove_absolute(path)


func launch(variant_b: bool, resume := false) -> void:
	if is_instance_valid(trial):
		trial.free()
	trial = (B if variant_b else A).instantiate()
	trial.prefix = _prefix
	trial.fresh = not resume
	_viewport.add_child(trial)
	_game = trial.game
	_game.kitchen.set_process(false)
	_game.workshop.set_process(false)
	_game.set_language(language)
	editor = _game._journal._activity as AlbumPanel
	await settle()


func settle() -> void:
	for i in 3:
		await _viewport.get_tree().process_frame


func tap(id: String) -> void:
	await _tap(id)
	await settle()
