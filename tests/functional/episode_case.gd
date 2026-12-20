extends RefCounted

const MAIN := preload("res://main/main.tscn")
const Snapshot := preload("res://tests/screenshots/snapshot.gd")

var _game: Main
var _viewport: SubViewport


func _at_all_sizes(tree: SceneTree, scenario: Callable, replay_input := false) -> bool:
	var original := TranslationServer.get_locale()
	for size in Snapshot.SIZES:
		_viewport = SubViewport.new()
		_viewport.size = size
		tree.root.add_child(_viewport)
		_game = MAIN.instantiate() as Main
		_game.profile = ""
		_game.replay_input = replay_input
		_viewport.add_child(_game)
		_game.set_process(false)
		await tree.process_frame
		var ok: bool = await scenario.call()
		_viewport.free()
		TranslationServer.set_locale(original)
		if not ok:
			printerr("Episode input failed at ", size, " in ", scenario.get_method())
			return false
	return true


func _language(language: String) -> void:
	await _tap("Settings")
	await _tap(language)
	await _tap("Back")


func _lamp() -> Vector2:
	var kitchen := _game.find_child("Kitchen", true, false) as Kitchen
	return kitchen.get_global_transform_with_canvas() * kitchen.lamp_center()


func _button(id: String) -> Button:
	return _game.find_child(id, true, false) as Button


func _label(id: String) -> String:
	return (_game.find_child(id, true, false) as Label).text


func _tap(id: String) -> void:
	var point := _button(id).get_global_rect().get_center()
	_touch(point, true)
	_touch(point, false)
	await _game.get_tree().process_frame


func _touch(point: Vector2, pressed: bool, canceled: bool = false, index: int = 0) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.pressed = pressed
	event.canceled = canceled
	event.index = index
	_viewport.push_input(event, true)


func _drag(point: Vector2, delta: Vector2) -> void:
	var event := InputEventScreenDrag.new()
	event.position = point
	event.relative = delta
	_viewport.push_input(event, true)


func _empty_slots() -> bool:
	for id in ["Slot1", "Slot2"]:
		var slot := _button(id)
		if not slot.is_visible_in_tree() or not slot.disabled or not slot.text.contains("—"):
			return false
	return true
