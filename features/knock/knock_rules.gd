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
	if id not in ["light", "knock"] and not (id == "radio" and id in request.answer):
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


func _error_key() -> String:
	var reversed := request.answer.duplicate()
	reversed.reverse()
	if draft == reversed and not request.reverse_error.is_empty():
		return request.reverse_error
	if draft.count(request.answer[0]) == draft.size() and not request.double_error.is_empty():
		return request.double_error
	return "knock.wrong"
