extends RefCounted


func test_broken_relay_and_silent_indicator_keep_the_case_open(_tree: SceneTree) -> bool:
	var puzzle := AlarmCase.new()
	for id in ["relay", "indicator", "relay"]:
		if not puzzle.try_version(id) or puzzle.version != id:
			return false
		if puzzle.solved or puzzle.scene_id() != "" or not _round_trip(puzzle):
			return false
	return puzzle.mistakes == 2


func test_hint_and_replays_keep_the_engraving(_tree: SceneTree) -> bool:
	var puzzle := AlarmCase.new()
	puzzle.hint()
	if not puzzle.hinted or puzzle.solved or not _round_trip(puzzle):
		return false
	for id in ["spoon", "indicator", "relay", "spoon"]:
		if not puzzle.try_version(id) or puzzle.version != id or puzzle.hinted:
			return false
		if not puzzle.solved or puzzle.scene_id() != "weekend" or not _round_trip(puzzle):
			return false
		puzzle.hint()
		if not _round_trip(puzzle) or puzzle.scene_id() != "weekend":
			return false
	return puzzle.mistakes == 0


func _round_trip(puzzle: AlarmCase) -> bool:
	var data: Variant = JSON.parse_string(JSON.stringify(puzzle.snapshot()))
	var copy := AlarmCase.new()
	if not copy.valid_snapshot(data, true) or copy.valid_snapshot(data, false):
		return false
	copy.apply_snapshot(data)
	return copy.scene_id() == puzzle.scene_id() and copy.snapshot() == puzzle.snapshot()


func test_direct_solution_old_save_and_unknown_version(_tree: SceneTree) -> bool:
	var puzzle := AlarmCase.new()
	puzzle.try_version("spoon")
	var before := puzzle.snapshot()
	if (
		puzzle.scene_id() != "weekend"
		or puzzle.try_version("weekend")
		or puzzle.snapshot() != before
	):
		return false
	if (
		not puzzle.valid_snapshot({}, false)
		or not puzzle.valid_snapshot(AlarmCase.new().snapshot(), false)
	):
		return false
	puzzle.apply_snapshot({})
	return puzzle.scene_id() == "" and puzzle.snapshot() == AlarmCase.new().snapshot()


func test_impossible_progress_cannot_replace_the_alarm(_tree: SceneTree) -> bool:
	var puzzle := AlarmCase.new()
	puzzle.try_version("indicator")
	var before := puzzle.snapshot()
	for invalid: Variant in [
		null,
		[],
		{"solved": true},
		{"version": "alarm.spoon"},
		{"version": 1},
		{"version": "spoon", "solved": false, "mistakes": 2},
		{"version": "relay", "solved": true, "mistakes": 1},
		{"version": "indicator", "mistakes": 1.5},
		{"version": "relay", "mistakes": 3},
		{"mistakes": 1},
		{"hinted": "yes"},
		{"solved": 1}
	]:
		if puzzle.valid_snapshot(invalid, true) or puzzle.snapshot() != before:
			return false
	return true
