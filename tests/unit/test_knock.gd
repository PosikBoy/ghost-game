extends RefCounted

const KITCHEN: KnockRequest = preload("res://rooms/kitchen/connection_check.tres")
const WORKSHOP: KnockRequest = preload("res://rooms/workshop/wake_radio.tres")


func test_incomplete_or_unknown_signs_do_not_consume_attempts(_tree: SceneTree) -> bool:
	var rules := KnockRules.new(KITCHEN)
	rules.undo()
	if rules.submit() or rules.choose("radio") or rules.choose("unknown"):
		return false
	if not rules.choose("light") or rules.submit():
		return false
	return rules.draft == PackedStringArray(["light"]) and rules.mistakes == 0


func test_edit_full_answer_and_replay(_tree: SceneTree) -> bool:
	var rules := KnockRules.new(KITCHEN)
	rules.choose("light")
	rules.choose("light")
	if rules.choose("knock"):
		return false
	rules.undo()
	if not rules.choose("knock") or not rules.submit() or not rules.draft.is_empty():
		return false
	if rules.submit():
		return false
	rules.choose("light")
	rules.choose("knock")
	return rules.submit() and rules.feedback.is_empty()


func test_nina_reactions_and_hint_after_two_mistakes(_tree: SceneTree) -> bool:
	var rules := KnockRules.new(KITCHEN)
	rules.choose("knock")
	rules.choose("light")
	if rules.submit() or rules.feedback != "knock.reverse" or rules.hint() != "":
		return false
	if not rules.draft.is_empty() or not rules.choose("light") or rules.feedback != "":
		return false
	rules.choose("light")
	if rules.submit() or rules.feedback != "knock.double" or rules.hint() != "light":
		return false
	rules.choose("knock")
	if rules.hint() != "":
		return false
	rules.undo()
	rules.choose("light")
	if rules.hint() != "knock":
		return false
	rules.choose("knock")
	return rules.hint() == "" and rules.submit() and rules.mistakes == 0


func test_reveal_does_not_modify_shared_answer_or_another_draft(_tree: SceneTree) -> bool:
	var first := KnockRules.new(KITCHEN)
	var second := KnockRules.new(KITCHEN)
	first.choose("knock")
	second.reveal()
	second.undo()
	if first.draft != PackedStringArray(["knock"]) or KITCHEN.answer.size() != 2:
		return false
	first.choose("knock")
	if first.submit() or first.feedback != "knock.wrong":
		return false
	first.reveal()
	return first.feedback == "" and first.submit() and second.draft == PackedStringArray(["light"])


func test_radio_request_allows_all_three_signs(_tree: SceneTree) -> bool:
	var request := KnockRequest.new()
	request.answer = PackedStringArray(["knock", "radio"])
	var rules := KnockRules.new(request)
	if not rules.choose("light") or not rules.choose("radio") or rules.submit():
		return false
	if rules.feedback != "knock.wrong":
		return false
	return rules.choose("knock") and rules.choose("radio") and rules.submit()


func test_edit_only_filled_slots_and_keep_partial_reply(_tree: SceneTree) -> bool:
	var rules := KnockRules.new(KITCHEN)
	rules.edit(0)
	if rules.editing != -1 or not rules.choose("knock"):
		return false
	rules.edit(1)
	if rules.editing != -1:
		return false
	rules.edit(0)
	rules.edit(-1)
	rules.edit(2)
	if rules.choose("radio") or rules.editing != 0:
		return false
	if not rules.choose("light") or rules.editing != -1 or rules.submit():
		return false
	return rules.draft == PackedStringArray(["light"]) and rules.mistakes == 0


func test_edit_both_positions_without_submitting_mid_change(_tree: SceneTree) -> bool:
	var rules := KnockRules.new(KITCHEN)
	rules.choose("knock")
	rules.choose("light")
	rules.edit(1)
	rules.edit(0)
	if rules.editing != 0 or rules.submit() or rules.mistakes != 0:
		return false
	if not rules.choose("light") or rules.draft != PackedStringArray(["light", "light"]):
		return false
	rules.edit(1)
	if not rules.choose("knock") or rules.draft != PackedStringArray(["light", "knock"]):
		return false
	rules.edit(0)
	if rules.submit() or rules.editing != 0:
		return false
	rules.edit(0)
	return rules.editing == -1 and rules.submit() and not rules.submit()


func test_workshop_edit_after_mistakes_keeps_order_and_hint(_tree: SceneTree) -> bool:
	var rules := KnockRules.new(WORKSHOP)
	for attempt in 2:
		rules.choose("radio")
		rules.choose("knock")
		var expected := "" if attempt == 0 else "knock"
		if rules.submit() or rules.feedback != "radio.reverse" or rules.hint() != expected:
			return false
	rules.choose("light")
	rules.choose("knock")
	rules.edit(1)
	if rules.hint() != "" or not rules.choose("radio"):
		return false
	if rules.draft != PackedStringArray(["light", "radio"]):
		return false
	rules.edit(0)
	if rules.hint() != "knock" or not rules.choose("knock"):
		return false
	rules.edit(1)
	if rules.hint() != "radio" or not rules.choose("radio"):
		return false
	return rules.mistakes == 2 and rules.submit() and rules.mistakes == 0


func test_edit_selection_is_transient_across_undo_reveal_and_restore(_tree: SceneTree) -> bool:
	var rules := KnockRules.new(KITCHEN)
	var legacy := {"draft": ["knock", "light"], "mistakes": 1, "feedback": ""}
	if not rules.valid_snapshot(legacy, true):
		return false
	rules.apply_snapshot(legacy)
	rules.edit(0)
	if rules.snapshot() != legacy:
		return false
	rules.undo()
	if rules.editing != -1 or rules.draft != PackedStringArray(["knock"]):
		return false
	rules.edit(0)
	rules.reveal()
	if rules.editing != -1 or rules.draft != PackedStringArray(["light", "knock"]):
		return false
	rules.edit(1)
	rules.apply_snapshot(legacy)
	if rules.editing != -1 or rules.snapshot() != legacy:
		return false
	rules.edit(1)
	rules.apply_snapshot({})
	return rules.editing == -1 and rules.draft.is_empty() and rules.mistakes == 0
