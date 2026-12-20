class_name DoorPanel
extends VBoxContainer

signal changed
signal closed

const ITEMS := ["relay", "photo", "spoon", "indicator"]
const SIGNS := ["☀ → ◎", "☀ → ϟ", "ϟ → ◎", "ϟ → ☀"]
const START := ["☀", "ϟ"]
const NAMES := ["tea.relay", "tea.photo", "tea.spoon", "bells.indicator"]
const ENDINGS := ["slippers", "lawyer"]

var pair: DoorPair
var active_marker_key := ""
var _active := 0
var _scene := ""
var _last_view: Array = []
var _art := DoorArt.new()
var _board := VBoxContainer.new()
var _rows: Array[ActionButton] = []
var _undo: Array[ActionButton] = []
var _tools: Array[ActionButton] = []
var _recall: Array[ActionButton] = []
var _history := HBoxContainer.new()
var _preview := Label.new()
var _send: ActionButton
var _again: ActionButton


func _ready() -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	var heading := Label.new()
	heading.text = "bells.title"
	heading.theme_type_variation = "Title"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(heading)
	add_child(_art)
	_art.size_flags_vertical = SIZE_EXPAND_FILL
	_preview.name = "DoorPreview"
	_preview.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview.add_theme_color_override("font_color", Palette.GOLD)
	add_child(_preview)
	add_child(_board)
	_board.add_theme_constant_override("separation", 8)
	for i in 2:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_board.add_child(row)
		_rows.append(Palette.action(row, "Call%d" % i, "", _select.bind(i)))
		var undo := Palette.action(row, "Undo%d" % i, "bells.undo", _undo_step.bind(i))
		undo.size_flags_horizontal = SIZE_SHRINK_END
		_undo.append(undo)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	_board.add_child(grid)
	for id: String in ITEMS:
		var tool := Palette.action(grid, "Bell" + id.capitalize(), "", _choose.bind(id))
		tool.custom_minimum_size.y = 56
		_tools.append(tool)
	add_child(_history)
	for id: String in ENDINGS:
		_recall.append(
			Palette.action(_history, "Watch" + id.capitalize(), "bells." + id, _watch.bind(id))
		)
	var nav := HBoxContainer.new()
	add_child(nav)
	Palette.action(nav, "CasesBack", "journal.title", closed.emit)
	_send = Palette.action(nav, "Ring", "bells.ring", _ring, Palette.MINT)
	_again = Palette.action(nav, "SwitchOrder", "bells.again", _watch.bind(""), Palette.MINT)
	ActionButton.limit_panel_to_one_press(self)
	_active = _next_row(0)


func _select(index: int) -> void:
	for tool in _tools:
		tool.cancel()
	_active = index
	present()


func _undo_step(index: int) -> void:
	pair.undo(index)
	_active = index
	changed.emit()


func _choose(id: String) -> void:
	if pair.add(_active, id):
		_active = _next_row(_active)
		changed.emit()


func _next_row(current: int) -> int:
	if _complete(current) and not _complete(1 - current):
		return 1 - current
	return current


func _complete(index: int) -> bool:
	var steps := pair.row(index)
	return not steps.is_empty() and steps[-1] in ["relay", "spoon"]


func _ring() -> void:
	var result := pair.submit()
	if not result.is_empty():
		_scene = result
		_active = 0
		changed.emit()


func _watch(id: String) -> void:
	if id.is_empty() or pair.seen(id):
		_scene = id
		present()


func present() -> void:
	var view := [
		TranslationServer.get_locale(),
		get_theme_default_font_size(),
		active_marker_key,
		_scene,
		_active,
		pair.snapshot()
	]
	if view == _last_view:
		return
	_last_view = view
	var building := _scene.is_empty()
	_board.visible = building
	_send.visible = building
	_again.visible = not building
	_art.present(_scene, pair.preview())
	_history.visible = false
	for i in ENDINGS.size():
		var seen: bool = pair.seen(ENDINGS[i]) and _scene != ENDINGS[i]
		_recall[i].visible = seen
		_history.visible = _history.visible or seen
	if not building:
		_preview.text = tr("bells.end." + _scene)
		return
	var order := pair.preview()
	_send.disabled = order.is_empty()
	ShopTheme.button(_send, ShopTheme.SEA)
	_preview.text = tr("bells.goal" if order.is_empty() else "bells.order." + order)
	var large := get_theme_default_font_size() >= 19
	var selected := "→" if active_marker_key.is_empty() else tr(active_marker_key)
	for i in 2:
		var names := PackedStringArray()
		for id in pair.row(i):
			names.append(tr(NAMES[ITEMS.find(id)]))
		var route := " → ".join(names) if not names.is_empty() else "—"
		var marker := selected + " " if _active == i else ""
		_rows[i].text = "%s%d  %s  %s" % [marker, i + 1, START[i], route]
		_rows[i].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ShopTheme.button(
			_rows[i], ShopTheme.SEA if _active == i else ShopTheme.STEEL, 17 if large else 16
		)
		ShopTheme.button(_undo[i], ShopTheme.STEEL, 17 if large else 16)
		_undo[i].disabled = names.is_empty()
	for i in ITEMS.size():
		var tool := _tools[i]
		tool.text = tr(NAMES[i]) + "\n" + SIGNS[i]
		tool.disabled = not pair.can_add(_active, ITEMS[i])
		ShopTheme.button(tool, ShopTheme.SEA, 18 if large else 16)
