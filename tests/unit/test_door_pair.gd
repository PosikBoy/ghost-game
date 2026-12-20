extends RefCounted


func test_wrong_input_reuse_and_dead_ends_leave_the_draft_unchanged(_tree: SceneTree) -> bool:
	var bells := DoorPair.new()
	for invalid in [-1, 2]:
		bells.undo(invalid)
		if bells.add(invalid, "relay") or not bells.row(invalid).is_empty():
			return false
	if bells.add(0, "indicator") or bells.add(1, "relay") or bells.add(1, "unknown"):
		return false
	if not bells.add(1, "indicator") or bells.add(1, "photo") or not bells.add(0, "photo"):
		return false
	var draft := bells.snapshot()
	if bells.add(1, "photo") or bells.add(0, "indicator") or bells.submit() != "":
		return false
	if draft != bells.snapshot() or not bells.add(1, "relay") or bells.add(1, "relay"):
		return false
	return bells.add(0, "spoon") and bells.preview() == "lawyer" and bells.first.is_empty()


func test_undo_releases_items_and_changes_both_orders(_tree: SceneTree) -> bool:
	var bells := DoorPair.new()
	bells.undo(0)
	if not bells.add(0, "relay") or bells.can_add(1, "indicator") or not bells.add(1, "spoon"):
		return false
	if bells.preview() != "slippers" or bells.add(0, "photo"):
		return false
	bells.undo(0)
	if bells.can_add(0, "photo") or bells.add(0, "spoon") or bells.submit() != "":
		return false
	bells.undo(1)
	if not bells.add(0, "photo") or not bells.add(0, "spoon") or bells.add(1, "spoon"):
		return false
	if not bells.add(1, "indicator") or not bells.add(1, "relay") or bells.preview() != "lawyer":
		return false
	bells.undo(1)
	var undone := bells.preview() == "" and bells.row(1) == PackedStringArray(["indicator"])
	bells.clear()
	return undone and bells.row(0).is_empty() and bells.row(1).is_empty() and bells.first.is_empty()


func test_replay_each_order_preserves_first_scene_and_unique_history(_tree: SceneTree) -> bool:
	for first: String in ["slippers", "lawyer"]:
		var bells := DoorPair.new()
		var second := "lawyer" if first == "slippers" else "slippers"
		for id: String in [first, second, first, second]:
			if id == "slippers":
				bells.add(1, "spoon")
				bells.add(0, "relay")
			else:
				bells.add(0, "photo")
				bells.add(1, "indicator")
				bells.add(0, "spoon")
				bells.add(1, "relay")
			if bells.preview() != id or bells.submit() != id or bells.submit() != "":
				return false
			if bells.first != first or not bells.seen(id) or not bells.seen(first):
				return false
			if not bells.row(0).is_empty() or not bells.row(1).is_empty():
				return false
			if not bells.valid_snapshot(bells.snapshot(), true):
				return false
		if bells.snapshot()["seen"] != [first, second] or bells.seen("unknown"):
			return false
	return true


func test_json_restores_partial_replay_and_detaches_arrays(_tree: SceneTree) -> bool:
	var bells := DoorPair.new()
	bells.add(0, "relay")
	bells.add(1, "spoon")
	bells.submit()
	bells.add(1, "indicator")
	bells.add(0, "photo")
	bells.add(0, "spoon")
	var save: Dictionary = JSON.parse_string(JSON.stringify(bells.snapshot()))
	var restored := DoorPair.new()
	if not restored.valid_snapshot(save, true) or restored.valid_snapshot(save, false):
		return false
	restored.apply_snapshot(save)
	save["rows"][0].clear()
	save["seen"].clear()
	restored.row(1).clear()
	restored.snapshot()["rows"][0].clear()
	if restored.snapshot() != bells.snapshot() or restored.seen("lawyer"):
		return false
	return (
		restored.add(1, "relay")
		and restored.submit() == "lawyer"
		and restored.first == "slippers"
		and restored.seen("lawyer")
	)


func test_legacy_defaults_and_locked_progress(_tree: SceneTree) -> bool:
	var bells := DoorPair.new()
	var empty := bells.snapshot()
	if not bells.valid_snapshot({}, false) or not bells.valid_snapshot(empty, false):
		return false
	bells.add(0, "photo")
	if bells.valid_snapshot(bells.snapshot(), false):
		return false
	bells.apply_snapshot({})
	return (
		bells.snapshot() == empty
		and not bells.valid_snapshot({"rows": [[], []], "seen": ["lawyer"]}, false)
	)


func test_corrupt_rows_and_history(_tree: SceneTree) -> bool:
	var bells := DoorPair.new()
	for rows: Variant in [
		null,
		[],
		[[], [], []],
		["relay", []],
		[[], [null]],
		[["spoon"], []],
		[["relay"], ["indicator"]],
		[["photo"], ["spoon"]],
		[["photo", "indicator"], []],
		[["photo", "spoon", "relay"], []],
		[["relay"], ["indicator", "relay"]],
	]:
		if bells.valid_snapshot({"rows": rows, "seen": []}, true):
			return false
	for history: Variant in [false, "lawyer", [null], ["alarm"], ["lawyer", "lawyer"]]:
		if bells.valid_snapshot({"rows": [[], []], "seen": history}, true):
			return false
	for bad: Variant in [null, [], {"seen": []}, {"rows": [[], []]}]:
		if bells.valid_snapshot(bad, true):
			return false
	return true
