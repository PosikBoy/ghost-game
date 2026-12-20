class_name HandBench
extends VBoxContainer

signal changed(save: bool)
signal visiting

const People := preload("res://features/tea/tea_art.gd")

var reaction_icon := HandReaction.new()
var entry: ActionButton
var hammer := ActionButton.new()
var tool: String:
	get:
		return _state.hand.selected
var active := false
var use_word := false
var _title: Label
var _drawing := HandArt.new()
var _kitchen := KitchenHand.new()
var _selector := HBoxContainer.new()
var _order := PanelContainer.new()
var _line := Label.new()
var _caption := Label.new()
var _visit: ActionButton
var _tools: Dictionary[String, ActionButton] = {}
var _state: GameState
var _fit: ActionButton


func setup(game: VBoxContainer, kitchen: Kitchen, location: HBoxContainer, line: Label) -> void:
	reaction_icon.setup(line)
	hide()
	name = "HandBench"
	size_flags_vertical = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 10)
	game.add_child(self)
	add_child(PanelTouchGuard.new())
	_title = location.get_node("Title")
	entry = Palette.action(location, "Workbench", "hand.bench", _open)
	location.move_child(entry, 0)
	ShopTheme.button(entry, ShopTheme.SEA)
	kitchen.add_child(_kitchen)
	_kitchen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	var heading := Label.new()
	heading.text = "hand.title"
	heading.theme_type_variation = "Title"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(heading)
	_drawing.size_flags_vertical = SIZE_EXPAND_FILL
	_drawing.custom_minimum_size.y = 112
	add_child(_drawing)
	_setup_order()
	add_child(_selector)
	for id: String in ["whisk", "tongs"]:
		var item := Palette.action(_selector, id.capitalize(), "", _select.bind(id))
		item.custom_minimum_size.y = 60
		_tools[id] = item
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.custom_minimum_size.y = 54
	# Keep installation away from the last tap on the assembly button.
	_fit = Palette.action(self, "InstallTool", "hand.install", _install)
	_fit.custom_minimum_size.y = 64
	add_child(_caption)
	hammer.name = "Assemble"
	hammer.custom_minimum_size.y = 64
	hammer.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	add_child(hammer)
	var row := HBoxContainer.new()
	add_child(row)
	var back := Palette.action(row, "LeaveBench", "hand.back", close)
	_visit = Palette.action(row, "VisitNina", "hand.visit", _visit_nina)
	ShopTheme.button(back)
	ShopTheme.button(_visit, ShopTheme.SEA)
	ShopTheme.button(_fit, ShopTheme.SUN)
	ShopTheme.button(hammer, ShopTheme.SUN)
	var actions: Array[ActionButton] = [
		hammer, _fit, back, _visit, _tools["whisk"], _tools["tongs"]
	]
	for i in actions.size():
		for j in i:
			actions[i].exclude_simultaneous_presses_with(actions[j])


func _setup_order() -> void:
	_order.add_theme_stylebox_override("panel", Palette.box(Palette.PAPER, 12, 8))
	add_child(_order)
	var content := HBoxContainer.new()
	_order.add_child(content)
	var nina := Control.new()
	nina.custom_minimum_size = Vector2(45, 45)
	nina.size_flags_vertical = SIZE_SHRINK_CENTER
	nina.draw.connect(People.sprite.bind(nina, People.NINA, 0, 0, 3))
	content.add_child(nina)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = SIZE_EXPAND_FILL
	text.add_theme_constant_override("separation", 1)
	content.add_child(text)
	var address := Label.new()
	address.name = "OrderAddress"
	address.text = "hand.order.address"
	address.theme_type_variation = "Title"
	address.add_theme_font_size_override("font_size", 16)
	address.add_theme_color_override("font_color", Color("#aa2440"))
	text.add_child(address)
	_line.name = "OrderLine"
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.add_theme_color_override("font_color", Palette.NIGHT)
	text.add_child(_line)


func _open() -> void:
	active = true
	changed.emit(false)


func close() -> void:
	active = false
	changed.emit(false)


func _select(id: String) -> void:
	if hammer.is_held():
		return
	_state.hand.selected = id
	changed.emit(false)


func _install() -> void:
	if _state.install_hand(tool):
		changed.emit(true)


func _visit_nina() -> void:
	active = false
	visiting.emit()


func show_reaction() -> bool:
	return _kitchen.visible


func present(state: GameState, options: Preferences, overview: bool) -> void:
	_state = state
	var enabled := options.hand and state.radio_solved
	var available := enabled and state.room == "workshop" and not state.answering and not overview
	active = active and available
	visible = active
	entry.visible = available and not active
	_title.visible = not entry.visible
	var fitted := state.hand.installed
	_kitchen.visible = enabled and not fitted.is_empty()
	if _kitchen.visible:
		_kitchen.present(fitted, options.reduced)
	if not active:
		return
	var steps := state.hand.steps(tool)
	var complete := steps == SpareHand.LIMIT
	if complete:
		hammer.cancel()
	_drawing.present(tool, steps, options.reduced)
	_order.visible = not complete
	_line.text = "hand.order." + tool
	for id in _tools:
		var button := _tools[id]
		var count := state.hand.steps(id)
		var label := tr("hand." + id)
		var marker := ""
		if id == fitted:
			marker = tr("hand.in_use") + " " if use_word else "✓ "
		button.text = "%s\n%s%d / %d" % [label, marker, count, SpareHand.LIMIT]
		ShopTheme.button(
			button, ShopTheme.SEA if id == tool else ShopTheme.STEEL, 18 if options.large else 16
		)
		if id == tool:
			var face := button.get_theme_stylebox("normal") as StyleBoxFlat
			face.border_color = Palette.MINT
	_visit.visible = not fitted.is_empty()
	hammer.visible = not complete
	hammer.text = tr("hand.build") % tr("hand." + tool)
	_fit.visible = complete
	_fit.disabled = fitted == tool
	_fit.text = tr("hand.fitted" if _fit.disabled else "hand.install")
	if complete:
		_caption.text = tr("hand.delivered" if fitted == tool else "hand.ready")
	else:
		_caption.text = tr("hand.hold") % (SpareHand.LIMIT - steps)
