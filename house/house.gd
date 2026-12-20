class_name House
extends VBoxContainer

signal entered(room: String)
signal unlocked

const REPLY_MS := 3000
const DOOR_MARGINS := 120

var keep_reply_on_door := false
var _retained := false
var _reply_ms := 0
var _echo := ""
var _buy: ActionButton
var _rooms: Dictionary[String, ActionButton] = {}
var _end := Label.new()
var _notice := Label.new()
var _strip := preload("res://house/facade.gd").new()


func _ready() -> void:
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	_strip.size_flags_horizontal = SIZE_EXPAND_FILL
	_strip.size_flags_vertical = SIZE_EXPAND_FILL
	_strip.custom_minimum_size.y = 390
	_strip.mouse_filter = MOUSE_FILTER_PASS
	scroll.add_child(_strip)
	_end.name = "End"
	_end.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_end.add_theme_color_override("font_color", Palette.PAPER)
	_strip.add_child(_end)
	for room: String in ["workshop", "kitchen"]:
		var item := ActionButton.new()
		item.name = room.capitalize() + "Door"
		item.confirmed.connect(_visit.bind(room))
		item.mouse_filter = MOUSE_FILTER_PASS
		_strip.add_child(item)
		_rooms[room] = item
	_strip.resized.connect(_layout)
	_notice.name = "DoorNotice"
	_notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_notice)
	_buy = Palette.action(self, "Unlock", "", unlocked.emit, Palette.GOLD)
	for door: ActionButton in _rooms.values():
		_buy.exclude_simultaneous_presses_with(door)


func _layout() -> void:
	if _retained:
		_set_door_text()
	var stride := _strip.size.y / 6
	_end.position = Vector2(40, 3.5 * stride - 14)
	_end.size = Vector2(_strip.size.x - 64, 28)
	for room in _rooms:
		var y := 4.5 if room == "workshop" else 5.5
		_rooms[room].position = Vector2(92, roundf(y * stride) - 24)
		_rooms[room].size = Vector2(_strip.size.x - DOOR_MARGINS, 48)


func _visit(room: String) -> void:
	if room == "workshop" and not _strip.open:
		_retained = false
		_reply_ms = REPLY_MS
		_show_reply()
	else:
		entered.emit(room)


func advance(ms: int) -> void:
	if _reply_ms <= 0 or ms <= 0:
		return
	if ms >= _reply_ms:
		_reply_ms = 0
		_retained = keep_reply_on_door
		_show_reply()
	else:
		_reply_ms -= ms


func clear_reply() -> void:
	if _reply_ms > 0 or _retained:
		_retained = false
		_reply_ms = 0
		_show_reply()


func _show_reply() -> void:
	_strip.replying = _reply_ms > 0
	_strip.queue_redraw()
	if not _strip.open:
		_set_door_text()
	if _strip.replying:
		_notice.text = tr("house.reply")
	else:
		_notice.text = (
			tr("shift.none") if _echo.is_empty() else tr("house.on") % tr("game." + _echo)
		)


func _set_door_text() -> void:
	var door := _rooms["workshop"]
	var action := tr("game.semyon") if _strip.replying else tr("house.knock")
	var pt := mini(18, get_theme_default_font_size())
	door.remove_theme_constant_override("line_spacing")
	if _retained:
		action = tr("house.reply")
		var font := door.get_theme_font("font")
		var width := (
			_strip.size.x - DOOR_MARGINS - door.get_theme_stylebox("normal").get_minimum_size().x
		)
		if font.get_string_size(action, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > width:
			action = action.replace(". ", ".\n")
			pt = 16
			door.add_theme_constant_override("line_spacing", -6)
	door.add_theme_font_size_override("font_size", pt)
	door.text = tr("game.workshop") + "\n" + action


func present(state: GameState) -> void:
	_echo = state.echo
	_strip.open = state.workshop_unlocked
	if _strip.open:
		_retained = false
		_reply_ms = 0
	_end.text = tr("house.end")
	for room in _rooms:
		var item := _rooms[room]
		if room == "workshop" and not _strip.open:
			Palette.button(item, Palette.LILAC, Palette.NIGHT)
			for key in ["normal", "hover", "pressed"]:
				var style := item.get_theme_stylebox(key) as StyleBoxFlat
				style.content_margin_top = 0
				style.content_margin_bottom = 0
			continue
		item.remove_theme_font_size_override("font_size")
		var active := state.echo == room
		item.text = tr("game." + room)
		if active:
			item.text = "◆ " + item.text
		var unread := (
			(state.letter and not state.letter_read)
			if room == "kitchen"
			else (state.radio_letter and not state.radio_letter_read)
		)
		if unread:
			item.text += "  •"
		item.add_theme_font_size_override(
			"font_size", 16 if size.x <= 300 else get_theme_default_font_size()
		)
		Palette.button(item, Palette.MINT if active else Palette.PAPER, Palette.PLUM)
	_buy.visible = not state.workshop_unlocked
	var price := state.balance.workshop_cost
	_buy.disabled = state.fear < price
	_buy.text = tr("house.unlock") % price
	if _buy.disabled:
		_buy.text += "  ·  " + GameText.eta(state, price)
	_show_reply()
	_layout()
