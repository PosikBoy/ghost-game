extends RefCounted

const NAMES := ["cord", "tea", "slippers", "lawyer", "weekend"]


func test_available_scene_requires_one_inspection_even_on_a_completed_profile(
	_tree: SceneTree
) -> bool:
	var album := SoundAlbum.new()
	var available := PackedStringArray(NAMES)
	if not album.valid_snapshot({}, available):
		return false
	album.apply_snapshot({})
	if not album.found.is_empty() or album.inspect("montage", available):
		return false
	for id: String in ["weekend", "slippers", "tea", "lawyer", "cord"]:
		if album.complete() or not album.inspect(id, available) or album.inspect(id, available):
			return false
		if not _restores(album, available):
			return false
	return album.found.size() == 5 and album.complete() and album.installed().is_empty()


func test_later_scene_and_other_door_are_not_recorded_until_seen(_tree: SceneTree) -> bool:
	for door: String in ["slippers", "lawyer"]:
		var other := "lawyer" if door == "slippers" else "slippers"
		var album := SoundAlbum.new()
		var available := PackedStringArray(["cord", "tea", door])
		if album.inspect(other, available) or album.inspect("weekend", available):
			return false
		if not album.inspect(door, available) or not _restores(album, available):
			return false
		if album.valid_snapshot(album.snapshot(), PackedStringArray(["cord", "tea", other])):
			return false
		available.append(other)
		if not album.inspect(other, available) or not _restores(album, available):
			return false
	return true


func test_two_distinct_sounds_cancel_swap_restart_and_reset(_tree: SceneTree) -> bool:
	var album := SoundAlbum.new()
	var available := PackedStringArray(NAMES)
	var draft := PackedStringArray(["tea", "cord"])
	album.inspect("tea", available)
	if album.install(draft) or album.install(PackedStringArray(["tea", "tea"])):
		return false
	album.inspect("cord", available)
	if not album.install(draft):
		return false
	draft.reverse()
	var edit := album.installed()
	edit.reverse()
	if album.installed() != PackedStringArray(["tea", "cord"]) or not _restores(album, available):
		return false
	if not album.install(draft) or album.install(PackedStringArray(["weekend", "tea"])):
		return false
	if album.installed() != PackedStringArray(["cord", "tea"]) or not _restores(album, available):
		return false
	album.reset()
	return album.installed().is_empty() and album.found == PackedStringArray(["tea", "cord"])


func test_bad_recordings_or_pair_cannot_replace_an_installed_signal(_tree: SceneTree) -> bool:
	var album := SoundAlbum.new()
	var available := PackedStringArray(NAMES)
	album.inspect("tea", available)
	album.inspect("cord", available)
	album.install(PackedStringArray(["cord", "tea"]))
	var original := album.snapshot()
	for bad: Variant in [
		[],
		false,
		{"found": "tea"},
		{"found": ["ghost"]},
		{"found": [1]},
		{"found": ["cord", "cord"]},
		{"found": ["cord"], "ring": ["cord", "tea"]},
		{"found": NAMES, "ring": ["tea", "tea"]},
		{"found": NAMES, "ring": ["tea"]},
		{"found": NAMES, "ring": ["tea", null]},
		{"ring": {}},
		{"found": NAMES, "ring": ["tea", "cord", "weekend"]}
	]:
		if album.valid_snapshot(bad, available) or album.snapshot() != original:
			return false
	album.apply_snapshot({})
	return album.found.is_empty() and album.installed().is_empty()


func _restores(album: SoundAlbum, available: PackedStringArray) -> bool:
	var data: Variant = JSON.parse_string(JSON.stringify(album.snapshot()))
	var copy := SoundAlbum.new()
	if not copy.valid_snapshot(data, available) or copy.valid_snapshot(data, PackedStringArray()):
		return false
	copy.apply_snapshot(data)
	return copy.snapshot() == album.snapshot() and copy.complete() == album.complete()
