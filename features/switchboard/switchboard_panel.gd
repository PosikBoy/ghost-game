class_name SwitchboardPanel
extends VBoxContainer

signal changed
signal closed
signal home

const SIGNS := {"light": "☀", "knock": "◎", "radio": "ϟ", "": "?"}
const NAMES := {
	"relay": "tea.relay",
	"photo": "tea.photo",
	"mic": "tea.mic",
	"night": "switch.night",
	"indicator": "bells.indicator",
	"spoon": "tea.spoon",
}

var board: Switchboard
var allow_rewire := false
var _accept: ActionButton
var _original: ActionButton
var _home: ActionButton
var _title := Label.new()
var _art := SwitchArt.new()
var _feedback := Label.new()
var _layout := VBoxContainer.new()
var _tools: Dictionary[String, ActionButton] = {}
var _calls: Array[ActionButton] = []
var _starts: Array[ActionButton] = []
var _next: ActionButton
var _create: ActionButton
var _cancel: ActionButton
var _hint: ActionButton
var _send: ActionButton
var _replace: ActionButton
var _retry: ActionButton
var _confirm := false
var _error := ""
var _view := []


func _ready() -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	add_child(_title)
	_title.name = "SwitchTitle"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.theme_type_variation = "Title"
	var menu := HBoxContainer.new()
	add_child(menu)
	_next = _button(menu, "Next", "next", _move.bind("next"))
	_original = _button(menu, "Original", "original", _move.bind("original"))
	_create = _button(menu, "Create", "create", _move.bind("create"))
	_cancel = _button(menu, "Cancel", "cancel", _move.bind("cancel"))
	add_child(_art)
	add_child(_layout)
	_layout.add_theme_constant_override("separation", 8)
	_build_calls()
	_feedback.name = "SwitchFeedback"
	_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_feedback.size_flags_vertical = SIZE_EXPAND_FILL
	_feedback.custom_minimum_size.y = 52
	_layout.add_child(_feedback)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_layout.add_child(grid)
	for id: String in NAMES:
		var button := _button(grid, id.capitalize(), "", _choose.bind(id))
		_tools[id] = button
		button.draw.connect(SwitchArt.item.bind(button, id))
	_accept = _button(self, "Accept", "accept", _move.bind("accept"))
	ShopTheme.button(_accept, ShopTheme.SEA, 17)
	var nav := HBoxContainer.new()
	nav.add_theme_constant_override("separation", 8)
	add_child(nav)
	_button(nav, "Close", "close", closed.emit)
	_hint = _button(nav, "Hint", "hint", _move.bind("hint"))
	_send = _button(nav, "Send", "send", _move.bind("send"))
	_home = _button(nav, "Home", "home", home.emit)
	_retry = _button(nav, "Retry", "retry", _move.bind("retry"))
	_replace = _button(nav, "Replace", "replace", _move.bind("replace"))
	ActionButton.limit_panel_to_one_press(self)


func _build_calls() -> void:
	for i in 3:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 8)
		_layout.add_child(line)
		var start := _button(line, "Start%d" % i, "", _select.bind(i, true))
		start.size_flags_horizontal = SIZE_SHRINK_BEGIN
		_starts.append(start)
		_calls.append(_button(line, "Call%d" % i, "", _select.bind(i, false)))


func _button(parent: Container, id: String, key: String, action: Callable) -> ActionButton:
	var label := "" if key.is_empty() else "switch." + key
	var btn := Palette.action(parent, "Switch" + id, label, action)
	ShopTheme.button(btn, ShopTheme.STEEL, 17)
	return btn


func _select(index: int, cycle: bool) -> void:
	_error = ""
	if cycle:
		board.cycle(index)
	else:
		board.active = index
	changed.emit()


func _choose(id: String) -> void:
	_error = ""
	if board.owner(id) >= 0:
		board.remove(id)
	elif not board.add(id):
		_error = "switch.full" if board.row(board.active).size() == 2 else "switch.input"
		present()
		return
	changed.emit()


func _move(action: String) -> void:
	_error = ""
	match action:
		"accept":
			if allow_rewire and board.current == 0 and board.won:
				board.rewire()
		"original":
			board.original()
		"next":
			board.change()
		"create":
			board.create()
		"cancel":
			if not _confirm:
				board.change()
		"hint":
			board.hint()
		"retry":
			board.retry()
		"send":
			if board.current == Switchboard.EDIT and board.has_custom and board.ready():
				_confirm = true
				present()
				return
			board.submit()
		"replace":
			if _confirm:
				board.submit(true)
	_confirm = false
	changed.emit()


func present() -> void:
	var view := [
		TranslationServer.get_locale(),
		get_theme_default_font_size(),
		board.snapshot(),
		allow_rewire,
		_error,
		_confirm
	]
	if view == _view:
		return
	_view = view
	var editor := board.current == Switchboard.EDIT
	var playing := not board.won and not _confirm
	for btn: ActionButton in _tools.values():
		btn.cancel()
	_send.cancel()
	_replace.cancel()
	var variant := board.current == Switchboard.REWIRE
	_next.visible = not editor and not (variant and board.returns_to_editor)
	_original.visible = variant
	_original.text = tr("switch.original" if board.returns_to_win else "switch.resume")
	_create.visible = not editor and not variant and board.unlocked()
	_accept.visible = allow_rewire and board.current == 0 and board.won
	_home.visible = _accept.visible or (variant and board.won)
	_cancel.visible = editor
	_layout.size_flags_vertical = SIZE_EXPAND_FILL if playing else SIZE_FILL
	_art.visible = not playing
	_retry.visible = board.won
	_hint.visible = playing and not editor
	_send.visible = playing
	_replace.visible = _confirm
	_title.text = tr("switch.title.%d" % board.current)
	if board.record() > 0 and not variant:
		_title.text += "  ·  " + tr("switch.record") % board.record()
	for item: Control in _layout.get_children():
		item.visible = playing or item == _feedback
	_feedback.add_theme_color_override("font_color", Palette.GOLD)
	if not playing:
		_art.present(board.current)
		_feedback.text = tr("switch.confirm" if _confirm else "switch.end.%d" % board.current)
		if _accept.visible:
			_feedback.text += "\n" + tr("rewire.ask")
		elif not variant and board.won and board.record() == board.minimum():
			_feedback.text += "\n" + tr("switch.minimum")
		return
	_send.disabled = not board.ready()
	_send.text = tr("switch.save" if editor else "switch.send")
	ShopTheme.button(_send, ShopTheme.SEA, 17)
	_present_rows(editor)
	_present_tools()
	_message(editor)


func _present_rows(editor: bool) -> void:
	var starts := board.starts()
	var goals := board.goals()
	for i in 3:
		var selected := board.active == i
		var route := PackedStringArray()
		for id in board.row(i):
			route.append(tr(NAMES[id]))
		var title := tr("switch.call.%d" % i)
		if i == 2 and board.current in [0, Switchboard.REWIRE]:
			title = tr("switch.quiet")
		var suffix := "→ ".join(route) if not route.is_empty() else "—"
		var signals := "%s → %s" % [SIGNS[starts[i]], SIGNS[goals[i]]]
		_starts[i].visible = editor
		_starts[i].text = SIGNS[starts[i]]
		_starts[i].accessibility_name = tr("switch.cycle") % tr("knock." + starts[i])
		var call := _calls[i]
		call.text = (
			"%s%d · %s    %s\n%s" % ["→ " if selected else "", i + 1, title, signals, suffix]
		)
		var output := "?" if goals[i] == "" else tr("knock." + goals[i])
		call.accessibility_name = call.text.replace(
			signals, tr("knock." + starts[i]) + " → " + output
		)
		ShopTheme.button(call, ShopTheme.SEA if selected else ShopTheme.STEEL, _font_size())


func _font_size() -> int:
	return 17 if get_theme_default_font_size() >= 19 else 16


func _present_tools() -> void:
	for id in _tools:
		var item := _tools[id]
		var index := board.owner(id)
		var start: String = SwitchRoutes.INPUT[id]
		var end: String = SwitchRoutes.OUTPUT[id]
		var signals := "%s → %s" % [SIGNS[start], SIGNS[end]]
		var tag := "%d · " % (index + 1) if index >= 0 else ""
		item.text = tr(NAMES[id]) + "\n" + tag + signals
		item.accessibility_name = item.text.replace(
			signals, tr("knock." + start) + " → " + tr("knock." + end)
		)
		if index >= 0:
			item.accessibility_name += ". " + tr("switch.remove") % (index + 1)
		ShopTheme.button(item, Color("#94503d") if index >= 0 else Palette.PLUM, _font_size())


func _message(editor: bool) -> void:
	var error := _error if not _error.is_empty() else board.conflict()
	if error == "switch.conflict" and board.current == Switchboard.REWIRE:
		error = "rewire.need"
	if not error.is_empty():
		_feedback.text = tr(error)
		_feedback.add_theme_color_override("font_color", Palette.CORAL)
	elif editor:
		_feedback.text = tr("switch.edit")
	elif board.ready():
		_feedback.text = tr("switch.ready")
	elif board.current == Switchboard.CUSTOM:
		_feedback.text = tr(
			"switch.minimum" if board.record() == board.minimum() else "switch.custom"
		)
	else:
		_feedback.text = tr("switch.move")
