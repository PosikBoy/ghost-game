extends RefCounted

const Trial := preload("res://tests/playtests/beat_trial.gd")
const A := preload("res://tests/playtests/beat_a.tscn")
const B := preload("res://tests/playtests/beat_b.tscn")
const Snapshot := preload("res://tests/screenshots/snapshot.gd")

var trial: Trial
var viewport: SubViewport
var language := ""


func test_conduct_and_tap(tree: SceneTree) -> bool:
	for lang: String in ["ru", "en"]:
		language = lang
		for size in Snapshot.SIZES:
			viewport = SubViewport.new()
			viewport.size = size
			viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			tree.root.add_child(viewport)
			var ok := await _normal() and await _still()
			viewport.free()
			if not ok:
				printerr("Beat comparison failed ", language, " ", size)
				return false
	return true


func _launch(scene: PackedScene, reduced: bool) -> void:
	if is_instance_valid(trial):
		trial.free()
	trial = scene.instantiate()
	trial.language = language
	trial.reduced = reduced
	viewport.add_child(trial)
	trial.set_process(false)
	trial._kitchen.set_process(false)
	trial._workshop.set_process(false)
	for i in 3:
		await viewport.get_tree().process_frame


func _tap(id := "ReelWorkshop") -> void:
	var item := trial.find_child(id, true, false) as ActionButton
	for down in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.pressed = down
		touch.position = item.get_global_rect().get_center()
		viewport.push_input(touch, true)
	await viewport.get_tree().process_frame


func _normal() -> bool:
	await _launch(A, false)
	await _tap()
	if not await _frame("a"):
		return false
	await _launch(B, false)
	await _tap()
	if not await _frame("left"):
		return false
	trial.advance(600)
	await _tap()
	if not await _frame("right"):
		return false
	trial.advance(600)
	await _tap()
	if not await _frame("third"):
		return false
	trial.advance(1800)
	return await _frame("swing")


func _still() -> bool:
	await _launch(B, true)
	await _tap()
	await RenderingServer.frame_post_draw
	var left := viewport.get_texture().get_image()
	trial.advance(600)
	await _tap()
	await RenderingServer.frame_post_draw
	var right := viewport.get_texture().get_image()
	if not _distinct(left, right):
		return false
	trial.advance(600)
	await _tap()
	await RenderingServer.frame_post_draw
	if not Snapshot.matches(left, viewport.get_texture().get_image()):
		return false
	await _tap("ReelKitchen")
	if not await _frame("kitchen"):
		return false
	var kitchen := viewport.get_texture().get_image()
	await _tap()
	trial.advance(900)
	await RenderingServer.frame_post_draw
	if not Snapshot.matches(right, viewport.get_texture().get_image()):
		return false
	await _launch(A, true)
	await _tap("ReelKitchen")
	await RenderingServer.frame_post_draw
	return Snapshot.matches(kitchen, viewport.get_texture().get_image())


func _distinct(left: Image, right: Image) -> bool:
	var room := trial._workshop
	var zoom := room._zoom()
	var origin := room.global_position + room._origin()
	var changed := 0
	for y in range(43, 66):
		for x in range(60, 90):
			var p := Vector2i(origin + Vector2(x, y) * zoom)
			var delta := left.get_pixelv(p).get_luminance() - right.get_pixelv(p).get_luminance()
			if absf(delta) > 0.18:
				changed += 1
	return changed > 50


func _frame(key: String) -> bool:
	var areas: Array[Rect2] = []
	var bounds := Rect2(Vector2.ZERO, Vector2(viewport.size))
	for item: ActionButton in trial.find_children("*", "ActionButton", true, false):
		if not item.is_visible_in_tree():
			continue
		var area := item.get_global_rect()
		if area.size.x < 48 or area.size.y < 48 or not bounds.encloses(area):
			return false
		for other in areas:
			if area.grow(8).intersects(other):
				return false
		if area.intersects(trial.art.get_global_rect()):
			return false
		areas.append(area)
	if areas.size() != 4 or trial.size != bounds.size:
		return false
	return await Snapshot.check(viewport, "r68_%s_%s" % [key, language], true)
