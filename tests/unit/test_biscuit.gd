extends RefCounted

var _path := "user://biscuit_%s_%s.json" % [OS.get_process_id(), Time.get_ticks_usec()]


func test_leave_once_and_take_back_before_moving(_tree: SceneTree) -> bool:
	var trail := FlourTrail.new()
	trail.choose("bowl")
	trail.blink(2)
	if trail.leave_biscuit() or not trail.blink(1) or not trail.leave_biscuit():
		return false
	if trail.leave_biscuit() or trail.choose("wall") or trail.again() or trail.biscuit != "waiting":
		return false
	if not trail.take_biscuit() or trail.take_biscuit() or trail.answer_biscuit():
		return false
	return (
		trail.place == "bowl"
		and trail.prints == 3
		and trail.biscuit.is_empty()
		and trail.choose("wall")
		and trail.prints == 0
	)


func test_only_again_clears_the_answer(_tree: SceneTree) -> bool:
	var trail := _waiting("wall").flour
	if not trail.answer_biscuit() or trail.answer_biscuit() or trail.take_biscuit():
		return false
	if trail.leave_biscuit() or trail.choose("bowl") or trail.blink(1):
		return false
	if trail.biscuit != "answered" or trail.place != "wall" or trail.prints != 3:
		return false
	return (
		trail.again()
		and not trail.again()
		and trail.biscuit.is_empty()
		and trail.place.is_empty()
		and trail.prints == 0
		and trail.choose("bowl")
	)


func test_invalid_biscuit_does_not_replace_progress(_tree: SceneTree) -> bool:
	var state := _waiting("wall")
	var before := state.snapshot()
	var bad := state.snapshot()
	for invalid: Variant in [null, 1, true, "unknown", {}]:
		bad.flour.biscuit = invalid
		if state.restore(bad) or state.snapshot() != before:
			return false
	for status: String in ["waiting", "answered"]:
		bad.flour = {"place": "bowl", "prints": 2, "biscuit": status}
		if state.restore(bad) or state.snapshot() != before:
			return false
		bad.flour = {"place": "", "prints": 0, "biscuit": status}
		if state.restore(bad) or state.snapshot() != before:
			return false
	return true


func test_plain_restore_and_r15_load_do_not_answer(_tree: SceneTree) -> bool:
	var state := _waiting("bowl")
	var data := state.snapshot()
	if not state.restore(data) or state.flour.biscuit != "waiting":
		return false
	data.flour.erase("biscuit")
	data["saved_at_ms"] = 1000
	var file := FileAccess.open(_path, FileAccess.WRITE)
	if not file:
		return false
	var written := file.store_string(JSON.stringify(data))
	file.close()
	var ok := (
		written
		and SaveGame.new(_path).load_into(state, 2000)
		and state.flour.biscuit.is_empty()
		and state.flour.place == "bowl"
		and state.flour.prints == 3
		and state.flour.leave_biscuit()
	)
	_cleanup()
	return ok


func test_restart_commits_answer_once_even_without_elapsed_time(_tree: SceneTree) -> bool:
	for place: String in ["bowl", "wall"]:
		var save := SaveGame.new(_path)
		var state := _waiting(place)
		var ok := (
			save.save(state, 1000)
			and save.load_into(state, 1000)
			and state.flour.biscuit == "answered"
			and state.flour.place == place
			and state.fear == 0
			and _stored_biscuit(_path) == "answered"
			and _stored_biscuit(_path + ".bak") == "waiting"
			and SaveGame.new(_path).load_into(state, 1000)
			and state.flour.biscuit == "answered"
			and _stored_biscuit(_path + ".bak") == "waiting"
		)
		_cleanup()
		if not ok:
			return false
	return true


func test_failed_commit_keeps_the_pending_biscuit_on_disk(_tree: SceneTree) -> bool:
	var save := SaveGame.new(_path)
	var target := GameState.new()
	var blocked := _path + ".tmp"
	if not save.save(_waiting("bowl"), 1000) or DirAccess.make_dir_absolute(blocked) != OK:
		_cleanup()
		return false
	var ok := (
		not save.load_into(target, 1000)
		and target.stage == 0
		and target.flour.biscuit.is_empty()
		and _stored_biscuit(_path) == "waiting"
	)
	DirAccess.remove_absolute(blocked)
	ok = ok and save.load_into(target, 1000) and target.flour.biscuit == "answered"
	_cleanup()
	return ok


func test_letter_and_biscuit_arrive_together(_tree: SceneTree) -> bool:
	var state := _waiting("wall")
	state.solved = true
	state.assign_echo("kitchen")
	var save := SaveGame.new(_path)
	var ok := (
		save.save(state, 1000)
		and save.load_into(state, 901000)
		and state.letter
		and not state.letter_read
		and state.flour.biscuit == "answered"
		and state.fear == 1350
		and state.flour.again()
		and save.save(state, 901000)
		and save.load_into(state, 901000)
		and state.flour.biscuit.is_empty()
		and state.letter
		and not state.letter_read
		and state.fear == 1350
	)
	_cleanup()
	return ok


func _waiting(place: String) -> GameState:
	var state := GameState.new()
	state.stage = GameState.AUTOMATED
	state.flour.choose(place)
	state.flour.blink(3)
	state.flour.leave_biscuit()
	return state


func _stored_biscuit(path: String) -> String:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	return data.flour.get("biscuit", "")


func _cleanup() -> void:
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(_path + suffix):
			DirAccess.remove_absolute(_path + suffix)
