class_name KnockRules
extends RefCounted

var request: KnockRequest
var draft: PackedStringArray
var mistakes: int = 0
var feedback: String = ""


func _init(definition: KnockRequest) -> void:
	request = definition


func choose(id: String) -> bool:
	if draft.size() >= request.answer.size():
		return false
	if not _allows(id):
		return false
	draft.append(id)
	feedback = ""
	return true


func undo() -> void:
	if not draft.is_empty():
		draft.remove_at(draft.size() - 1)


func reveal() -> void:
	draft = request.answer.duplicate()
	feedback = ""


func hint() -> String:
	if mistakes < 2 or draft.size() >= request.answer.size():
		return ""
	if draft != request.answer.slice(0, draft.size()):
		return ""
	return request.answer[draft.size()]


func submit() -> bool:
	if draft.is_empty() or draft.size() != request.answer.size():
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
