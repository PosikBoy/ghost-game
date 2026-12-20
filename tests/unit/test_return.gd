extends RefCounted


func _connected() -> GameState:
	var state := GameState.new()
	state.add_fear(132)
	state.buy_lamp()
	state.nina.reveal()
	state.submit()
	state.buy("workshop")
	state.open_room("workshop")
	state.semyon.reveal()
	state.submit()
	return state


func _saved(state: GameState) -> Dictionary:
	return JSON.parse_string(JSON.stringify(state.snapshot()))


func test_both_drafts_and_feedback_resume_independently(_tree: SceneTree) -> bool:
	var state := _connected()
	state.nina.choose("light")
	state.nina.choose("light")
	state.nina.submit()
	state.semyon.choose("radio")
	state.semyon.choose("knock")
	state.semyon.submit()
	state.answering = true
	var copy := GameState.new()
	if not copy.restore(_saved(state)) or copy.snapshot() != state.snapshot():
		return false
	if copy.nina.feedback != "knock.double" or copy.semyon.feedback != "radio.reverse":
		return false
	copy.nina.choose("light")
	copy.semyon.choose("knock")
	var saved := _saved(copy)
	if not state.restore(saved) or not state.answering or state.room != "workshop":
		return false
	saved["semyon_reply"]["draft"].clear()
	if state.press() or not state.semyon.choose("radio") or not state.submit():
		return false
	return (
		state.nina.draft == PackedStringArray(["light"])
		and state.nina.mistakes == 1
		and state.nina.feedback.is_empty()
		and state.semyon.draft.is_empty()
		and state.semyon.mistakes == 0
	)


func test_delivery_during_reply_and_echo_transfer(_tree: SceneTree) -> bool:
	var state := _connected()
	state.assign_echo("kitchen")
	state.advance(899000)
	state.semyon.choose("knock")
	state.answering = true
	state.advance(999)
	if state.letter or state.letter_at_ms != 0:
		return false
	state.advance(1)
	if (
		not state.letter
		or state.letter_read
		or state.letter_at_ms != 900000
		or state.semyon.draft != PackedStringArray(["knock"])
	):
		return false
	state.answering = false
	state.assign_echo("workshop")
	state.advance(899999)
	state.assign_echo("kitchen")
	state.advance(5000)
	state.assign_echo("workshop")
	state.open_room("kitchen")
	state.answering = true
	state.nina.choose("light")
	state.advance(28800000)
	if not state.radio_letter or state.radio_letter_read or state.radio_letter_at_ms != 1805000:
		return false
	state.letter_read = true
	var copy := GameState.new()
	if not copy.restore(_saved(state)) or copy.snapshot() != state.snapshot():
		return false
	copy.advance(30000)
	return (
		copy.letter_read
		and copy.letter_at_ms == 900000
		and not copy.radio_letter_read
		and copy.radio_letter_at_ms == 1805000
		and copy.nina.draft == PackedStringArray(["light"])
		and copy.semyon.draft == PackedStringArray(["knock"])
	)


func test_sugar_only_after_a_kitchen_impulse_after_delivery(_tree: SceneTree) -> bool:
	var state := _connected()
	state.assign_echo("kitchen")
	state.open_room("kitchen")
	state.press()
	state.advance(900000)
	state.release()
	if state.sugar_used or not state.letter:
		return false
	state.open_room("workshop")
	state.press()
	state.release()
	if state.sugar_used:
		return false
	state.open_room("kitchen")
	state.press()
	state.release()
	var copy := GameState.new()
	return (
		copy.restore(_saved(state))
		and copy.sugar_used
		and copy.letter
		and not copy.letter_read
		and copy.letter_at_ms == 900000
	)


func test_older_saves_keep_unknown_fields_and_default_to_unread(_tree: SceneTree) -> bool:
	var state := _connected()
	state.assign_echo("kitchen")
	state.advance(912345)
	var legacy := _saved(state)
	for field in [
		"answering",
		"nina_reply",
		"semyon_reply",
		"letter_read",
		"radio_letter_read",
		"letter_at_ms",
		"radio_letter_at_ms",
		"sugar_used"
	]:
		legacy.erase(field)
	legacy["draft"] = ["lamp"]
	for version in [1, 2, 3]:
		legacy["version"] = version
		state.nina.choose("knock")
		state.answering = true
		state.letter_read = true
		if (
			not state.restore(legacy)
			or state.answering
			or state.letter_read
			or not state.nina.draft.is_empty()
			or state.letter_at_ms != 912345
			or state.snapshot()["draft"] != ["lamp"]
		):
			return false
	return true


func test_bad_progress_cannot_partially_replace_state(_tree: SceneTree) -> bool:
	var state := _connected()
	state.nina.choose("light")
	state.semyon.choose("knock")
	state.answering = true
	var original := state.snapshot()
	var candidate := _connected().snapshot()
	for invalid in [
		{"answering": 1},
		{"nina_reply": "light"},
		{"nina_reply": {"draft": ["radio"]}},
		{"nina_reply": {"draft": [42]}},
		{"nina_reply": {"draft": ["light", "knock", "knock"]}},
		{"nina_reply": {"feedback": "knock.reverse"}},
		{"semyon_reply": {"feedback": "knock.double", "mistakes": 1}},
		{"semyon_reply": {"feedback": "bad text", "mistakes": 2}},
		{"semyon_reply": {"feedback": "knock.wrong", "mistakes": 1, "draft": ["light"]}},
		{"semyon_reply": {"mistakes": -1}},
		{"semyon_reply": {"mistakes": 1.5}},
		{"letter_read": true},
		{"radio_letter_read": 1},
		{"sugar_used": true},
		{"letter_at_ms": 1},
		{"radio_letter_at_ms": -1},
		{"letter": true},
		{"echo_ms": 900000, "elapsed_ms": 900000},
		{"echo_ms": 500000, "radio_ms": 500000, "elapsed_ms": 999999},
		{"echo_ms": 900000, "elapsed_ms": 900000, "letter": true, "letter_at_ms": 900001},
		{"echo_ms": 900000, "elapsed_ms": 900000, "letter": true, "letter_at_ms": 899999},
	]:
		if state.restore(candidate.merged(invalid, true)) or state.snapshot() != original:
			printerr("Incorrect handling of invalid progress: ", invalid)
			return false
	return true
