extends RefCounted

const Trial := preload("res://tests/playtests/both_trial.gd")
const A := preload("res://tests/playtests/both_a.tscn")
const B := preload("res://tests/playtests/both_b.tscn")
const Snapshot := preload("res://tests/screenshots/snapshot.gd")

var trial: Trial
var viewport: SubViewport
var language := ""
var now := 0
var folder := ""


func each_size(tree: SceneTree, method: Callable) -> bool:
	var original := TranslationServer.get_locale()
	var muted := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	for lang: String in ["ru", "en"]:
		language = lang
		for size in Snapshot.SIZES:
			viewport = SubViewport.new()
			viewport.size = size
			viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			tree.root.add_child(viewport)
			now = 100000
			var ok: bool = await method.call()
			viewport.free()
			if not folder.is_empty():
				for file in DirAccess.get_files_at(folder):
					DirAccess.remove_absolute(folder.path_join(file))
				DirAccess.remove_absolute(folder)
				folder = ""
			if (
				not ok
				or TranslationServer.get_locale() != original
				or not AudioServer.is_bus_mute(0)
			):
				printerr("Both failed ", language, " ", size, " ", method.get_method())
				AudioServer.set_bus_mute(0, muted)
				return false
	AudioServer.set_bus_mute(0, muted)
	return true


func launch(variant: bool, persisted := false) -> void:
	if is_instance_valid(trial):
		trial.free()
	trial = (B if variant else A).instantiate()
	if persisted and folder.is_empty():
		folder = "user://r65-test-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
		var result := DirAccess.make_dir_absolute(folder)
		assert(result == OK)
	trial.prefix = folder.path_join("trial") if persisted else ""
	trial.time_source = func() -> int: return now
	viewport.add_child(trial)
	trial.set_process(false)
	trial._kitchen.set_process(false)
	trial._workshop.set_process(false)
	await settle()
	if not persisted:
		trial.options.large = true
		trial.options.language = language
		trial.options.reduced = true
		trial._options_changed()
		await settle()


func advance(ms: int) -> void:
	now += ms
	trial.advance(ms)


func switch_locale(locale: String) -> void:
	await tap("Settings")
	await tap("English" if locale == "en" else "Russian")
	await tap("Back")


func settle() -> void:
	for i in 3:
		await viewport.get_tree().process_frame


func button(id: String) -> ActionButton:
	return trial.find_child(id, true, false) as ActionButton


func touch(id: String, pressed: bool, index := 0, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = button(id).get_global_rect().get_center()
	event.pressed = pressed
	event.index = index
	event.canceled = canceled
	viewport.push_input(event, true)


func tap(id: String) -> void:
	touch(id, true)
	touch(id, false)
	await settle()


func fits() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(viewport.size))
	var areas: Array[Rect2] = []
	for item: ActionButton in trial.find_children("*", "ActionButton", true, false):
		if not item.is_visible_in_tree():
			continue
		var rect := item.get_global_rect()
		if not bounds.encloses(rect) or rect.size.x < 48 or rect.size.y < 48:
			printerr(item.name, " ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr("Touch gap ", item.name, " ", rect, " ", other)
				return false
		areas.append(rect)
		var font := item.get_theme_font("font")
		var pt := item.get_theme_font_size("font_size")
		var min_text := font.get_multiline_string_size(item.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt)
		if min_text.x > rect.size.x or min_text.y > rect.size.y:
			printerr("Button text ", item.name, " ", item.text, " ", min_text, " ", rect)
			return false
	for label: Label in trial.find_children("*", "Label", true, false):
		if label.is_visible_in_tree() and not bounds.encloses(label.get_global_rect()):
			printerr("Label ", label.text, " ", label.get_global_rect())
			return false
	return (
		trial.size == bounds.size
		and trial.theme.default_font_size == 19
		and AudioServer.is_bus_mute(0)
	)
