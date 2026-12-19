extends RefCounted

const Snapshot := preload("res://tests/screenshots/snapshot.gd")
const LAMP := preload("res://tests/fixtures/lamp.tscn")
const Lamp := preload("res://tests/fixtures/lamp.gd")


func test_lamp_frames(tree: SceneTree) -> bool:
	var passed := true
	for size in Snapshot.SIZES:
		var viewport := SubViewport.new()
		viewport.size = size
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		tree.root.add_child(viewport)
		var lamp := LAMP.instantiate() as Lamp
		viewport.add_child(lamp)
		for lit in [false, true]:
			lamp.lit = lit
			await tree.process_frame
			if not await Snapshot.check(viewport, "lamp_on" if lit else "lamp_off"):
				passed = false
		viewport.free()
	return passed
