extends RefCounted

const KITCHEN: KnockRequest = preload("res://rooms/kitchen/connection_check.tres")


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
