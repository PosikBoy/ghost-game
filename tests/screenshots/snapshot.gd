extends RefCounted

const BASELINES := "res://tests/screenshots/baselines"
const OUTPUT := "res://.artifacts/screenshots"
const SIZES: Array[Vector2i] = [Vector2i(320, 640), Vector2i(360, 800), Vector2i(430, 932)]


# macOS GL and Mesa can round blended channels one byte level apart.
static func matches(expected: Image, actual: Image, blended := false) -> bool:
	if expected.get_size() != actual.get_size() or expected.get_format() != actual.get_format():
		return false
	var reference := expected.get_data()
	var frame := actual.get_data()
	if reference == frame:
		return true
	if not blended or actual.get_format() != Image.FORMAT_RGBA8 or reference.size() != frame.size():
		return false
	for i in range(frame.size()):
		if frame[i] != reference[i] and (i % 4 == 3 or absi(frame[i] - reference[i]) > 1):
			return false
	return true


static func _changed(a: Color, b: Color, blended: bool) -> bool:
	if not blended:
		return a != b
	return a.a8 != b.a8 or absi(a.r8 - b.r8) > 1 or absi(a.g8 - b.g8) > 1 or absi(a.b8 - b.b8) > 1


static func difference(expected: Image, actual: Image, blended := false) -> Image:
	var mask := Image.create_empty(
		actual.get_width(), actual.get_height(), false, Image.FORMAT_RGBA8
	)
	mask.fill(Color.BLACK)
	for y in range(actual.get_height()):
		for x in range(actual.get_width()):
			if (
				x >= expected.get_width()
				or y >= expected.get_height()
				or _changed(expected.get_pixel(x, y), actual.get_pixel(x, y), blended)
			):
				mask.set_pixel(x, y, Color.MAGENTA)
	return mask


static func check(viewport: SubViewport, label: String, blended := false) -> bool:
	await RenderingServer.frame_post_draw
	var actual := viewport.get_texture().get_image()
	if actual == null or actual.is_empty() or actual.get_size() != viewport.size:
		printerr("No valid frame for ", label)
		return false
	actual.convert(Image.FORMAT_RGBA8)
	var name := "%s_%dx%d" % [label, viewport.size.x, viewport.size.y]
	var path := BASELINES.path_join(name + ".png")
	if "--preview" in OS.get_cmdline_user_args():
		DirAccess.make_dir_recursive_absolute(OUTPUT)
		return actual.save_png(OUTPUT.path_join(name + ".actual.png")) == OK
	if "--update" in OS.get_cmdline_user_args():
		print("Recording ", path)
		return actual.save_png(path) == OK

	var expected := Image.new()
	var available := FileAccess.file_exists(path) and expected.load(path) == OK
	if available:
		expected.convert(Image.FORMAT_RGBA8)
		if matches(expected, actual, blended):
			print("Matched ", name)
			return true

	var prefix := OUTPUT.path_join(name)
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	printerr("Snapshot mismatch or missing baseline: ", path, " -> ", prefix, ".actual.png")
	if actual.save_png(prefix + ".actual.png") != OK:
		printerr("Cannot save actual image")
	if available and difference(expected, actual, blended).save_png(prefix + ".diff.png") != OK:
		printerr("Cannot save difference")
	return false
