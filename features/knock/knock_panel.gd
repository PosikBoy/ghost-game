class_name KnockPanel
extends VBoxContainer

signal selected(id: String)
signal changed
signal submitted
signal closed

const ICONS := {"light": "☀ ", "knock": "◎ ", "radio": "ϟ "}

var rules: KnockRules
var show_pair_count := false
var _keys: Dictionary[String, ActionButton] = {}
var _slots: Array[ActionButton] = []
var _signs := HBoxContainer.new()
var _send: ActionButton
var _help: ActionButton
var _reveal: ActionButton
var _show_help := false
var _revealed := false


func _ready() -> void:
	_reveal = Palette.action(self, "Reveal", "knock.reveal", _show_answer)
	_reveal.hide()
	add_child(_signs)
	for id: String in ICONS:
		_keys[id] = Palette.action(_signs, id.capitalize(), "", selected.emit.bind(id))
	var pair := HBoxContainer.new()
	add_child(pair)
	_slots.append(Palette.action(pair, "Slot1", "", _edit.bind(0)))
	var wire := Control.new()
	wire.custom_minimum_size.x = 24
	wire.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pair.add_child(wire)
	wire.draw.connect(_draw_wire.bind(wire))
	_slots.append(Palette.action(pair, "Slot2", "", _edit.bind(1)))
	var nav := HBoxContainer.new()
	add_child(nav)
	Palette.action(nav, "Leave", "knock.leave", closed.emit)
	_help = Palette.action(nav, "Help", "?", _toggle_help)
	_help.size_flags_horizontal = SIZE_SHRINK_CENTER
	_send = Palette.action(nav, "Send", "knock.send", submitted.emit)
	_send.size_flags_stretch_ratio = 1.6
	# Selecting a slot takes priority over an unconfirmed sign.
	for slot in _slots:
		slot.started.connect(_cancel_held_signs)
	ActionButton.limit_panel_to_one_press(self)


func _cancel_held_signs() -> void:
	for key: ActionButton in _keys.values():
		key.cancel()


func _draw_wire(wire: Control) -> void:
	var y := floorf(wire.size.y / 2)
	wire.draw_rect(Rect2(-10, y - 2, 44, 4), Palette.LILAC)
	for i in 4:
		wire.draw_rect(Rect2(10 + 2 * i, y - 8 + 2 * i, 3, 16 - 4 * i), Palette.GOLD)


func set_open(open: bool) -> void:
	reset_help()
	if rules:
		rules.editing = -1
	visible = open


func describe() -> String:
	var complete := rules.can_submit()
	_style(_send, not complete, Palette.MINT if complete else Palette.PLUM)
	_help.accessibility_name = tr("knock.close_help" if _show_help else "knock.help")
	_help.text = "×" if _show_help else "?"
	_reveal.visible = _show_help
	_signs.visible = not _show_help
	var suggested := rules.hint()
	for id in _keys:
		var key := _keys[id]
		key.visible = id != "radio" or id in rules.request.answer
		key.text = ("→ " if suggested == id else ICONS[id]) + tr("knock." + id)
		if complete or _show_help:
			key.cancel()
		key.disabled = complete
	for i in _slots.size():
		_present_slot(i)
	if _show_help:
		return tr("knock.start_with") % tr("knock." + rules.request.answer[0])
	if _revealed:
		return tr("knock.example")
	if rules.editing >= 0:
		return tr("knock.replace") % (rules.editing + 1)
	if show_pair_count and rules.draft.size() == 1 and rules.request.answer.size() == 2:
		return tr("knock.one_of_two")
	return tr("knock.compose" if rules.draft.is_empty() else "knock.edit")


func _present_slot(index: int) -> void:
	var slot := _slots[index]
	var filled := index < rules.draft.size()
	var active := rules.editing == index
	var title := str(index + 1) + "   —"
	if filled:
		var id := rules.draft[index]
		title = ICONS[id] + tr("knock." + id)
	slot.text = ("→ " if active else "") + title
	slot.accessibility_name = tr("knock.slot") % [index + 1, title]
	_style(
		slot, not filled, Palette.GOLD if active else (Palette.LILAC if filled else Palette.SURFACE)
	)


func _style(button: ActionButton, inactive: bool, color: Color) -> void:
	if inactive:
		button.cancel()
	button.disabled = inactive
	if button.get_meta("tone", Color.TRANSPARENT) != color:
		button.set_meta("tone", color)
		Palette.button(button, color, Palette.LIGHT if inactive else Palette.NIGHT)


func _edit(index: int) -> void:
	reset_help()
	rules.edit(index)
	changed.emit()


func reset_help() -> void:
	_show_help = false
	_revealed = false
	_reveal.cancel()


func _toggle_help() -> void:
	_show_help = not _show_help
	_reveal.cancel()
	changed.emit()


func _show_answer() -> void:
	if not _show_help:
		return
	_send.cancel()
	rules.reveal()
	_show_help = false
	_revealed = true
	changed.emit()
