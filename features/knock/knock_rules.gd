class_name KnockRules
extends RefCounted

var request: KnockRequest
var draft: PackedStringArray
var editing: int = -1
var mistakes: int = 0
var feedback: String = ""


func _init(definition: KnockRequest) -> void:
	request = definition


func edit(index: int) -> void:
	if index >= 0 and index < draft.size():
		editing = -1 if editing == index else index


func choose(id: String) -> bool:
	if not _allows(id):
		return false
	if editing >= 0:
		draft[editing] = id
		editing = -1
	elif draft.size() < request.answer.size():
		draft.append(id)
	else:
		return false
	feedback = ""
	return true


func undo() -> void:
	editing = -1
	if not draft.is_empty():
		draft.remove_at(draft.size() - 1)


func reveal() -> void:
	editing = -1
	draft = request.answer.duplicate()
	feedback = ""


func hint() -> String:
	var index := editing if editing >= 0 else draft.size()
	if mistakes < 2 or index >= request.answer.size():
		return ""
	if draft.slice(0, index) != request.answer.slice(0, index):
		return ""
	return request.answer[index]


func can_submit() -> bool:
	return editing < 0 and not draft.is_empty() and draft.size() == request.answer.size()


func submit() -> bool:
	if not can_submit():
		return false
	var correct := draft == request.answer
	feedback = "" if correct else _error_key()
	mistakes = 0 if correct else mistakes + 1
	draft.clear()
	return correct


func snapshot() -> Dictionary:
	return {"draft": Array(draft), "mistakes": mistakes, "feedback": feedback}


func valid_snapshot(data: Variant, available: bool) -> bool:
	if not data is Dictionary:
		return false
	var signs: Variant = data.get("draft", [])
	var errors: Variant = data.get("mistakes", 0)
	var reaction: Variant = data.get("feedback", "")
	if not signs is Array or signs.size() > request.answer.size():
		return false
	for sign_id: Variant in signs:
		if typeof(sign_id) != TYPE_STRING or not _allows(sign_id):
			return false
	if (
		typeof(errors) not in [TYPE_INT, TYPE_FLOAT]
		or not is_finite(errors)
		or errors < 0
		or errors > 1e14
		or int(errors) != errors
	):
		return false
	if (
		typeof(reaction) != TYPE_STRING
		or reaction not in ["", request.reverse_error, request.double_error, "knock.wrong"]
	):
		return false
	return (
		(reaction.is_empty() or (errors > 0 and signs.is_empty()))
		and (available or (signs.is_empty() and errors == 0))
	)


# GameState validates both requests before applying either one.
func apply_snapshot(data: Dictionary) -> void:
	editing = -1
	draft = PackedStringArray(data.get("draft", []))
	mistakes = int(data.get("mistakes", 0))
	feedback = data.get("feedback", "")


func _allows(id: String) -> bool:
	return id in ["light", "knock"] or (id == "radio" and id in request.answer)


func _error_key() -> String:
	var reversed := request.answer.duplicate()
	reversed.reverse()
	if draft == reversed and not request.reverse_error.is_empty():
		return request.reverse_error
	if draft.count(request.answer[0]) == draft.size() and not request.double_error.is_empty():
		return request.double_error
	return "knock.wrong"
