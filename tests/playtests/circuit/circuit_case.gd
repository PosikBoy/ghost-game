extends RefCounted

const TRIAL := preload("res://tests/playtests/circuit/circuit.tscn")
const Snapshot := preload("res://tests/screenshots/snapshot.gd")

var trial: CircuitTrial
var viewport: SubViewport
var locale := ""
var passed := true


func at_all_sizes(tree: SceneTree, scenario: Callable) -> bool:
	var original := TranslationServer.get_locale()
	for language: String in ["ru", "en"]:
		for size in Snapshot.SIZES:
			locale = language
			TranslationServer.set_locale(language)
			viewport = SubViewport.new()
			viewport.size = size
			viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			tree.root.add_child(viewport)
			trial = TRIAL.instantiate()
			trial.manual = true
			trial.profile = ""
			trial.reduced = true
			viewport.add_child(trial)
			await settle()
			var ok: bool = await scenario.call()
			viewport.free()
			TranslationServer.set_locale(original)
			if not ok or not passed:
				printerr("Circuit failed ", language, " ", size)
				return false
	return true


func settle() -> void:
	for i in 3:
		await trial.get_tree().process_frame
	var bounds := Rect2(Vector2.ZERO, Vector2(viewport.size))
	if trial.size != Vector2(viewport.size):
		passed = false
		printerr("Circuit overflow ", trial.size, " ", viewport.size)
		for label in trial.find_children("*", "Label", true, false):
			if label.is_visible_in_tree() and label.get_combined_minimum_size().x > 280:
				printerr(
					"Overflow: ",
					label.name,
					" ",
					label.text,
					" ",
					label.get_combined_minimum_size()
				)
	var targets: Array[Rect2] = []
	for item: Button in trial.find_children("*", "Button", true, false):
		if not item.is_visible_in_tree():
			continue
		var area := item.get_global_rect()
		if area.size.x < 48 or area.size.y < 48 or not bounds.encloses(area):
			printerr("Invalid target ", item.name, " ", area)
			passed = false
		for other in targets:
			if area.grow(8).intersects(other):
				printerr("Target gap ", item.name, " ", area)
				passed = false
		targets.append(area)


func button(id: String) -> ActionButton:
	return trial.find_child(id, true, false) as ActionButton


func text(id: String) -> String:
	return (trial.find_child(id, true, false) as Label).text


func touch(id: String, down: bool, index := 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = button(id).get_global_rect().get_center()
	event.index = index
	event.pressed = down
	viewport.push_input(event, true)


func tap(id: String) -> void:
	if not button(id).is_visible_in_tree() or button(id).disabled:
		printerr("Unavailable ", id)
		passed = false
	touch(id, true)
	touch(id, false)
	await settle()
