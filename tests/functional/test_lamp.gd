extends RefCounted

const LAMP := preload("res://tests/fixtures/lamp.tscn")
const Lamp := preload("res://tests/fixtures/lamp.gd")
const Snapshot := preload("res://tests/screenshots/snapshot.gd")


func test_lamp(tree: SceneTree) -> bool:
	for size in Snapshot.SIZES:
		var viewport := SubViewport.new()
		viewport.size = size
		tree.root.add_child(viewport)
		var lamp := LAMP.instantiate() as Lamp
		viewport.add_child(lamp)
		await tree.process_frame
		var ok := _check_input(viewport, lamp)
		viewport.free()
		if not ok:
			printerr("Lamp input failed at ", size)
			return false
	return true


func _check_input(viewport: SubViewport, lamp: Lamp) -> bool:
	if lamp.size != Vector2(viewport.size) or lamp.lit:
		return false
	var center := Vector2(viewport.size) * 0.5
	_tap(viewport, center)
	if not lamp.lit:
		return false
	_tap(viewport, center + Vector2(48, 0))
	if not lamp.lit:
		return false
	_tap(viewport, center + Vector2(47, 0))
	return not lamp.lit


func _tap(viewport: SubViewport, point: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventScreenTouch.new()
		event.pressed = pressed
		event.position = point
		viewport.push_input(event, true)
