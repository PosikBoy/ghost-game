extends "res://tests/playtests/quiet_case.gd"

var _image: Image


func test_quiet_call_and_installed_pipe(tree: SceneTree) -> bool:
	return await each_size(tree, _compare)


func _compare() -> bool:
	await launch(false)
	await tap("AlbumPlay")
	if trial.marks.is_visible_in_tree() or not await _frame("a"):
		return false
	var original := _image
	var state := _game.state.snapshot()
	await launch(true)
	await tap("AlbumPlay")
	if (
		not await _frame("b")
		or not _notes(false)
		or _game.state.snapshot() != state
		or Snapshot.matches(original, _image)
	):
		return false
	var area := Rect2i(trial.marks.get_global_rect())
	_image.blit_rect(original, area, area.position)
	if not Snapshot.matches(original, _image):
		printerr("R67 changed pixels outside the notes")
		return false
	await tap("AlbumSwap")
	if trial.marks.is_visible_in_tree() or not await _frame("swap"):
		return false
	await tap("AlbumPlay")
	await tap("AlbumPlay")
	if not await _frame("reverse") or not _notes(true):
		return false
	return await _remove_and_install()


func _remove_and_install() -> bool:
	await tap("PickCord")
	if (
		trial.marks.is_visible_in_tree()
		or not _button("AlbumPlay").disabled
		or not await _frame("remove")
	):
		return false
	await tap("PickCord")
	await tap("AlbumInstall")
	var ring := PackedStringArray(["tea", "cord"])
	if _game.state.album.installed() != ring:
		return false
	await launch(true, true)
	await tap("Reply")
	var badge := _game.find_child("PipeBadge", true, false) as PipeBadge
	return (
		_game.state.room == "kitchen"
		and _game.state.answering
		and _game.state.album.installed() == ring
		and badge != null
		and badge.is_visible_in_tree()
		and badge.pair == ring
		and _game.kitchen.get_global_rect().encloses(badge.get_global_rect())
		and await _frame("pipe")
	)


func _notes(reverse: bool) -> bool:
	var pair := PackedStringArray(["tea", "cord"] if reverse else ["cord", "tea"])
	var marks := trial.marks
	var area := marks.get_global_rect()
	var preview := editor._preview
	var box := preview.get_global_rect()
	var font := preview.get_theme_font("font")
	var pt := preview.get_theme_font_size("font_size")
	var names := _game.tr("album.short." + pair[0]) + " → " + _game.tr("album.short." + pair[1])
	if (
		not marks.is_visible_in_tree()
		or marks.pair != pair
		or preview.text != names
		or not box.encloses(area)
		or not Rect2(Vector2.ZERO, Vector2(size)).encloses(box)
		or area.position.y < box.get_center().y + font.get_height(pt) * 0.5
		or area.end.y > _button("PickCord").get_global_rect().position.y
		or font.get_string_size(names, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > box.size.x - 96
	):
		printerr("R67 notes or names misplaced: ", names, " ", box, " ", area)
		return false
	var strip := _image.get_region(Rect2i(area))
	var left := _tops(strip, 0, strip.get_width() >> 1)
	var right := _tops(strip, strip.get_width() >> 1, strip.get_width())
	var lamp := right if reverse else left
	var tea := left if reverse else right
	if (
		lamp.size() != 2
		or tea.size() != 3
		or lamp[0] >= lamp[1]
		or tea[0] <= tea[1]
		or tea[1] <= tea[2]
	):
		printerr("R67 unexpected notes from pixels: ", left, " / ", right)
		return false
	return true


# Each run of bright columns is a note. Smaller screen Y means higher pitch.
func _tops(strip: Image, start: int, end: int) -> Array[int]:
	var result: Array[int] = []
	var inside := false
	for x in range(start, end):
		var bright := false
		for y in strip.get_height():
			if strip.get_pixel(x, y).r8 >= 220:
				bright = true
				if not inside:
					result.append(y)
				break
		inside = bright
	return result


func _frame(key: String) -> bool:
	await settle()
	if (
		_game.size != Vector2(size)
		or not _game.options.large
		or not _game.options.reduced
		or not AudioServer.is_bus_mute(0)
	):
		return false
	if not await Snapshot.check(_viewport, "r67_%s_%s" % [key, language], true):
		return false
	_image = _viewport.get_texture().get_image()
	for y in range(3, size.y, 11):
		for x in range(3, size.x, 11):
			var c := _image.get_pixel(x, y)
			if maxi(c.r8, maxi(c.g8, c.b8)) - mini(c.r8, mini(c.g8, c.b8)) > 2:
				printerr("R67 color retained in ", key, " at ", Vector2i(x, y))
				return false
	return true
