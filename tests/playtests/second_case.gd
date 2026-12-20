extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/second_trial.gd")
const A := preload("res://tests/playtests/second_a.tscn")
const B := preload("res://tests/playtests/second_b.tscn")

var trial: Trial
var size: Vector2i
var language := ""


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
			if not ok:
				printerr("Second trial failed in ", language, " ", size)
				return false
	return true


func launch(variant_b: bool) -> void:
	if is_instance_valid(trial):
		trial.free()
	trial = (B if variant_b else A).instantiate()
	_viewport.add_child(trial)
	trial.set_process(false)
	_game = trial.game
	_game.kitchen.set_process(false)
	_game.workshop.set_process(false)
	_game.set_language(language)
	trial._present()
	await settle()


func settle() -> void:
	for i in 3:
		await _viewport.get_tree().process_frame


func tap(id: String) -> void:
	await _tap(id)
	await settle()
