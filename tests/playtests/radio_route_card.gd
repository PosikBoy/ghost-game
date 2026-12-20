extends PanelContainer

const Forecast := preload("res://tests/playtests/radio_forecast.gd")

var compare_radio := false
var _panel: ShiftPanel
var _price: Label
var _door: Label
var _radio: Label
var _help: Label
var _place: Label
var _touches: Dictionary[int, bool] = {}


func setup(panel: ShiftPanel) -> void:
	name = "RadioRouteCard"
	custom_minimum_size.x = 264
	_panel = panel
	panel._goods.add_child(self)
	panel._goods.move_child(self, 0)
	panel.presented.connect(_present)
	var box := Palette.box(ShopTheme.INK, 10, 4)
	box.set_border_width_all(2)
	box.border_color = Color("#84baff")
	add_theme_stylebox_override("panel", box)
	var stack := VBoxContainer.new()
	add_child(stack)
	stack.add_theme_constant_override("separation", 3)
	var top := HBoxContainer.new()
	stack.add_child(top)
	top.alignment = BoxContainer.ALIGNMENT_CENTER
	var icon := Control.new()
	icon.custom_minimum_size = Vector2(48, 48)
	top.add_child(icon)
	icon.draw.connect(func(): ShopIcons.draw(icon, "radio", icon.size / 2, 3))
	var title := VBoxContainer.new()
	title.add_theme_constant_override("separation", 0)
	top.add_child(title)
	_place = _label(title, "RadioRoom", 17, Palette.PAPER)
	_price = _label(title, "RadioPrice", 19, Color("#ffda64"))
	var center := VBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.size_flags_vertical = SIZE_EXPAND_FILL
	center.add_theme_constant_override("separation", 4)
	stack.add_child(center)
	_help = _label(center, "RadioHelp", 17, Palette.LIGHT)
	_door = _label(center, "DoorETA", 20, Palette.LIGHT)
	_radio = _label(center, "RadioETA", 20, Palette.MINT)
	_door.add_theme_stylebox_override("normal", Palette.box(Color("#294777"), 6, 4))
	_radio.add_theme_stylebox_override("normal", Palette.box(Color("#174959"), 6, 4))


# Dragging off an offer cancels its preview before the finger leaves the screen.
func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	if event.canceled or not event.pressed:
		_touches.erase(event.index)
		return
	_touches[event.index] = true
	if _touches.size() > 1 and is_visible_in_tree():
		var light := _panel._rows["bulb"]
		if light.get_global_rect().has_point(event.position):
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_touches.clear()


func _label(parent: Control, id: String, pt: int, color: Color) -> Label:
	var label := Label.new()
	label.name = id
	label.theme_type_variation = "Title"
	label.add_theme_font_size_override("font_size", pt)
	label.add_theme_color_override("font_color", color)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	parent.add_child(label)
	return label


func _present(state: GameState, page: ShiftPanel.Page) -> void:
	visible = (
		page == ShiftPanel.Page.GOODS
		and state.room == "kitchen"
		and state.solved
		and not state.workshop_unlocked
		and state.spoon
	)
	if not visible:
		return
	# Replace the two owned offers without moving the price under the player's finger.
	var lamp := _panel._rows["lamp"]
	var spoon := _panel._rows["spoon"]
	custom_minimum_size.y = (
		lamp.custom_minimum_size.y
		+ spoon.custom_minimum_size.y
		+ _panel._goods.get_theme_constant("separation")
	)
	lamp.hide()
	spoon.hide()
	var money := state.balance
	_place.text = tr("radio_trial.room")
	_price.text = (
		tr("radio_trial.price") % [money.radio_cost, GameText.rate(money.radio_per_second)]
	)
	var holding := _panel.preview == "bulb"
	_help.visible = not holding
	_door.visible = holding
	_radio.visible = holding and compare_radio
	if not holding:
		_help.text = tr("radio_trial.bought" if state.bulb else "radio_trial.hold")
		return
	_panel._goal.text = tr("radio_trial.caption")
	_panel._goal.add_theme_font_size_override("font_size", 16)
	var door := Forecast.times(state, false)
	_door.text = tr("radio_trial.door") % [door.x, door.y]
	if compare_radio:
		var radio := Forecast.times(state, true)
		_radio.text = tr("radio_trial.radio") % [radio.x, radio.y]
