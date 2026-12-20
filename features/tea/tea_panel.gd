class_name TeaPanel
extends VBoxContainer

signal changed
signal closed
signal visit(room: String)

const Art := preload("res://features/tea/tea_art.gd")
const SIGNS := {"light": "☀", "knock": "◎", "radio": "ϟ"}

var route: TeaRoute
var _title := Label.new()
var _free := Label.new()
var _first_call := false
var _touches: Dictionary[int, bool] = {}
var _prompt := Label.new()
var _board := CenterContainer.new()
var _signal := Label.new()
var _feedback := Label.new()
var _items: Dictionary[String, ActionButton] = {}
var _edit := HBoxContainer.new()
var _undo: ActionButton
var _clear: ActionButton
var _send: ActionButton
var _visit: ActionButton


func _ready() -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 8)
	var heading := HBoxContainer.new()
	add_child(heading)
	heading.add_child(_title)
	_title.theme_type_variation = "Title"
	_title.size_flags_horizontal = SIZE_EXPAND_FILL
	heading.add_child(_free)
	_free.name = "TeaFree"
	_free.add_theme_color_override("font_color", Palette.MINT)
	_text(_prompt, "TeaPrompt")
	add_child(_board)
	_board.custom_minimum_size.y = 74
	_board.size_flags_vertical = SIZE_EXPAND_FILL
	_board.draw.connect(_draw_board)
	_board.add_child(_signal)
	_signal.name = "TeaSignal"
	_signal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text(_feedback, "TeaFeedback")
	for id: String in ["relay", "photo", "spoon", "mic"]:
		var item := Palette.action(self, "Tea" + id.capitalize(), "", _choose.bind(id))
		item.draw.connect(Art.item.bind(item, id))
		_items[id] = item
		_item_style(item, false)
	add_child(_edit)
	_edit.add_theme_constant_override("separation", 8)
	_undo = Palette.action(_edit, "TeaUndo", "tea.undo", _change.bind("undo"))
	_clear = Palette.action(_edit, "TeaClear", "tea.clear", _change.bind("clear"))
	Palette.action(_edit, "TeaReveal", "tea.reveal", _change.bind("reveal"))
	_visit = Palette.action(self, "TeaVisit", "", _visit_room, Palette.MINT)
	var nav := HBoxContainer.new()
	add_child(nav)
	nav.add_theme_constant_override("separation", 8)
	Palette.action(nav, "TeaClose", "tea.close", closed.emit)
	_send = Palette.action(nav, "TeaSend", "", _change.bind("send"), Palette.MINT)
	_send.size_flags_stretch_ratio = 1.7
	ActionButton.limit_panel_to_one_press(self)


# A drag cancels the button before the first finger leaves the screen.
func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	if event.canceled or not event.pressed:
		_touches.erase(event.index)
		return
	_touches[event.index] = true
	if _touches.size() > 1 and is_visible_in_tree() and get_global_rect().has_point(event.position):
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_touches.clear()


func begin(call: TeaRoute) -> bool:
	route = call
	_first_call = route.begin_call()
	return _first_call


func _text(label: Label, id: String) -> void:
	add_child(label)
	label.name = id
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.custom_minimum_size.y = 50


func _draw_board() -> void:
	if route:
		Art.board(_board, route)


func _choose(id: String) -> void:
	route.choose(id)
	changed.emit()


func _change(action: String) -> void:
	_first_call = false
	match action:
		"undo":
			route.undo()
		"clear":
			route.clear()
		"reveal":
			route.reveal()
		"send":
			if not route.submit():
				return
	changed.emit()


func _visit_room() -> void:
	if not route.rehearsal and not route.destination.is_empty():
		visit.emit(route.destination)


func present() -> void:
	var done := route.stage == TeaRoute.Stage.VISIT
	_board.queue_redraw()
	_free.visible = not done
	_free.text = tr("tea.free")
	_title.text = tr(["tea.semyon", "tea.nina", "tea.where", "tea.title"][route.stage])
	_prompt.text = tr(["tea.ask", "tea.cat", "tea.door", "tea.slippers"][route.stage])
	_edit.visible = not done
	_send.visible = not done
	_visit.visible = done and not route.rehearsal
	for id in _items:
		_present_item(id)
	if done:
		_visit.text = tr(route.status_key())
		_signal.text = tr("tea.place." + route.destination)
		_feedback.text = tr(
			("tea.meeting." if route.rehearsal else "tea.trail.") + route.destination
		)
		_feedback.add_theme_color_override("font_color", Palette.GOLD)
		return
	_signal.text = (
		"%s  %s\n%s"
		% [
			SIGNS[route.signal_id()],
			tr("knock." + route.signal_id()),
			tr("tea.need." + route.target())
		]
	)
	_feedback.text = _message()
	var warning := route.noisy() or not route.rejected.is_empty()
	_feedback.add_theme_color_override("font_color", Palette.CORAL if warning else Palette.GOLD)
	_undo.disabled = route.draft.is_empty()
	_clear.disabled = _undo.disabled
	_style(_clear, route.hint() == "clear", Palette.PLUM)
	_send.add_theme_color_override("font_disabled_color", Palette.LILAC)
	_send.disabled = not route.can_submit()
	if _send.disabled:
		_send.cancel()
	_send.text = tr(["tea.send_nina", "tea.send_semyon", "tea.send"][route.stage])


func _present_item(id: String) -> void:
	var button := _items[id]
	button.visible = id in TeaRoute.ITEMS[route.stage]
	if not button.visible:
		button.cancel()
		return
	var order := route.draft.find(id)
	button.disabled = order >= 0 or route.can_submit()
	if button.disabled:
		button.cancel()
	var prefix := "%d. " % (order + 1) if order >= 0 else ""
	var highlight := route.hint() == id
	if highlight:
		prefix = "→ "
	if button.get_meta("highlight", false) != highlight:
		_item_style(button, highlight)
	var input: String = TeaRoute.INPUT[id]
	var output: String = TeaRoute.OUTPUT[id]
	var title := tr("tea." + id)
	button.text = "%s%s    %s → %s" % [prefix, title, SIGNS[input], SIGNS[output]]
	button.accessibility_name = (
		"%s%s. %s → %s" % [prefix, title, tr("knock." + input), tr("knock." + output)]
	)


func _item_style(button: ActionButton, highlighted: bool) -> void:
	_style(button, highlighted, ShopTheme.STEEL)
	for state in ["normal", "hover", "pressed", "disabled"]:
		button.get_theme_stylebox(state).content_margin_left = 40
	button.add_theme_color_override("font_disabled_color", Palette.LILAC)


func _style(button: ActionButton, highlighted: bool, fill: Color) -> void:
	if not button.has_meta("highlight") or button.get_meta("highlight") != highlighted:
		button.set_meta("highlight", highlighted)
		Palette.button(
			button,
			Palette.GOLD if highlighted else fill,
			Palette.NIGHT if highlighted else Palette.LIGHT
		)


func _message() -> String:
	if route.noisy():
		return tr("tea.loud" if route.rejected.is_empty() else "tea.loud_input")
	if not route.rejected.is_empty():
		var input: String = TeaRoute.INPUT[route.rejected]
		return tr("tea.wrong") % [tr("tea." + route.rejected), tr("knock." + input)]
	if route.can_submit():
		if route.stage == TeaRoute.Stage.INVITE:
			return tr("tea.preview." + route.preview())
		return tr("tea.ready" if route.stage == TeaRoute.Stage.CALL else "tea.sleep")
	if not route.draft.is_empty():
		return tr("tea.to_knock" if _first_call else "tea.radio")
	var call_hint := "tea.first_light" if _first_call else "tea.call_hint"
	return tr([call_hint, "tea.quiet_hint", "tea.invite_hint"][route.stage])
