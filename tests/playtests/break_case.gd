extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/break_trial.gd")
const A := preload("res://tests/playtests/break_a.tscn")
const B := preload("res://tests/playtests/break_b.tscn")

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
				printerr("Break trial failed in ", language, " ", size)
				return false
	return true


func launch(variant_b: bool, long_pause: bool) -> void:
	if is_instance_valid(trial):
		trial.free()
	trial = (B if variant_b else A).instantiate()
	trial.long_break = long_pause
	_viewport.add_child(trial)
	trial.set_process(false)
	_game = trial.game
	_game.set_language(language)
	trial._present()
	await settle()


func settle() -> void:
	for i in 3:
		await _viewport.get_tree().process_frame


func tap(id: String) -> void:
	await _tap(id)
	await settle()


func cup_title() -> String:
	return (_button("ReelKitchen").get_node("Item") as Label).text


func fits() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(size))
	var areas: Array[Rect2] = []
	var keys := ["Settings"]
	if _game._night.active():
		keys.append_array(["ReelKitchen", "ReelWorkshop", "CloseReels"])
		for id in ["HearKitchen", "HearWorkshop", "Break"]:
			if _button(id).is_visible_in_tree():
				keys.append(id)
		for offer in ["ReelKitchen", "ReelWorkshop"]:
			if not _readable(_button(offer)):
				return false
		var line := trial._payback
		if (
			line.visible
			and (not bounds.encloses(line.get_global_rect()) or line.get_line_count() > 1)
		):
			printerr("Break payback overflows ", line.text, " ", line.size)
			return false
	else:
		keys.append_array(["BreakShelf", "BreakVisit"])
		if _button("RoomBreak").is_visible_in_tree():
			keys.append("RoomBreak")
	for id in keys:
		var button := _button(id)
		var area := button.get_global_rect()
		if (
			not button.is_visible_in_tree()
			or not bounds.encloses(area)
			or area.size.x < 48
			or area.size.y < 48
		):
			printerr("Break target ", id, " ", area)
			return false
		for other in areas:
			if area.grow(8).intersects(other):
				printerr("Break gap ", id, " ", area, " ", other)
				return false
		areas.append(area)
	return _game.size == bounds.size


func _readable(item: ActionButton) -> bool:
	for id in ["Room", "Item", "Price", "Forecast"]:
		var label := item.get_node(id) as Label
		var pt := label.get_theme_font_size("font_size")
		var font := label.get_theme_font("font")
		var text_size := font.get_multiline_string_size(
			label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt
		)
		if (
			not label.is_visible_in_tree()
			or text_size.x > label.size.x
			or not item.get_global_rect().encloses(label.get_global_rect())
		):
			printerr("Break label ", label.text, " ", text_size, " ", label.size)
			return false
	return true
