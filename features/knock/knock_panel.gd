class_name KnockPanel
extends VBoxContainer

signal selected(id: String)
signal changed
signal submitted
signal closed

var rules: KnockRules
var _keys: Dictionary[String, ActionButton] = {}
var _send: ActionButton
var _undo: ActionButton


func _ready() -> void:
	var signs := HBoxContainer.new()
	add_child(signs)
	for id: String in ["light", "knock", "radio"]:
		_keys[id] = Palette.action(signs, id.capitalize(), "", selected.emit.bind(id))
	var edit := HBoxContainer.new()
	add_child(edit)
	_undo = Palette.action(edit, "Undo", "knock.undo", _erase)
	_send = Palette.action(edit, "Send", "knock.send", submitted.emit, Palette.MINT)
	var nav := HBoxContainer.new()
	add_child(nav)
	Palette.action(nav, "Leave", "knock.leave", closed.emit)
	Palette.action(nav, "Reveal", "knock.reveal", _reveal).size_flags_stretch_ratio = 1.6


func describe() -> String:
	_send.disabled = rules.draft.size() < 2
	_undo.disabled = rules.draft.is_empty()
	var suggested := rules.hint()
	for id in _keys:
		_keys[id].visible = id != "radio" or id in rules.request.answer
		var icon: String = {"light": "☀ ", "knock": "◎ ", "radio": "ϟ "}[id]
		_keys[id].text = ("→ " if suggested == id else icon) + tr("knock." + id)
		_keys[id].disabled = rules.draft.size() == 2
	var slots := PackedStringArray(["—", "—"])
	for i in rules.draft.size():
		slots[i] = tr("knock." + rules.draft[i])
	return "   →   ".join(slots)


func _erase() -> void:
	rules.undo()
	changed.emit()


func _reveal() -> void:
	rules.reveal()
	changed.emit()
