class_name DebugPanel
extends PanelContainer

signal command(action: String, value: String)

var _profile := Label.new()
var _snapshot := Label.new()
var _translations: Dictionary[String, Control] = {}
var _amounts: Dictionary[String, Button] = {}
var _close: Button
var _exit: Button
var _testing := false


func _init() -> void:
	var padding := MarginContainer.new()
	for side in ["top", "bottom", "left", "right"]:
		padding.add_theme_constant_override("margin_" + side, 12)
	add_child(padding)
	var layout := VBoxContainer.new()
	padding.add_child(layout)
	var header := _row(layout)
	_heading(header, "debug.title").theme_type_variation = &"Title"
	_close = _button(header, "debug.close", "close")
	_profile.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(_profile)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	layout.add_child(scroll)
	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body)

	_heading(body, "debug.fear")
	var amounts := _row(body)
	for amount in ["100", "1000", "10000"]:
		_amounts[amount] = _button(amounts, "", "fear", amount)
	_heading(body, "debug.time")
	var times := _row(body)
	_button(times, "debug.minute", "time", "60000")
	_button(times, "debug.quarter", "time", "900000")
	_button(times, "debug.night", "time", "28800000")
	_heading(body, "debug.room")
	var rooms := _row(body)
	_button(rooms, "debug.kitchen", "room", "kitchen")
	_button(rooms, "debug.workshop", "room", "workshop")
	_heading(body, "debug.state")
	_button(body, "debug.new_game", "state", "new_game")
	_button(body, "debug.lamp_automated", "state", "lamp_automated")
	_button(body, "debug.first_request_solved", "state", "first_request_solved")
	_button(body, "debug.workshop_unlocked", "state", "workshop_unlocked")
	_button(body, "debug.letter_delivered", "state", "letter_delivered")

	_heading(body, "debug.snapshot")
	_snapshot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_snapshot.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_snapshot.add_theme_font_size_override("font_size", 14)
	body.add_child(_snapshot)
	_button(body, "debug.reset", "reset")
	_exit = _button(layout, "debug.exit", "exit")
	_exit.visible = false
	visibility_changed.connect(_focus_when_open)


func _ready() -> void:
	_translate_panel()
	_focus_when_open()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_translate_panel()


func refresh(state: GameState, testing: bool) -> void:
	_testing = testing
	_exit.visible = testing
	_show_profile()
	_snapshot.text = JSON.stringify(state.snapshot(), "  ")


func _focus_when_open() -> void:
	if is_visible_in_tree() and _close.is_inside_tree():
		_close.grab_focus()


func _translate_panel() -> void:
	for key in _translations:
		var control := _translations[key]
		if control is Label:
			control.text = tr(key)
		elif control is Button:
			control.text = tr(key)
	for amount in _amounts:
		_amounts[amount].text = tr("debug.amount").format({"amount": amount})
	_show_profile()


func _show_profile() -> void:
	_profile.text = tr("debug.test") if _testing else tr("debug.normal")
	_profile.add_theme_color_override(
		"font_color", Color("99e5d2") if _testing else Color("ffc574")
	)


func _heading(parent: Container, key: String) -> Label:
	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(label)
	_translations[key] = label
	return label


func _row(parent: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	return row


func _button(parent: Container, key: String, action: String, value: String = "") -> Button:
	var button := ActionButton.new()
	button.name = (action + "_" + value).to_pascal_case()
	button.custom_minimum_size = Vector2(48, 48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.confirmed.connect(command.emit.bind(action, value))
	parent.add_child(button)
	if not key.is_empty():
		_translations[key] = button
	return button


static func apply_command(state: GameState, action: String, value: String) -> GameState:
	match action:
		"state", "reset":
			var key := "new_game" if action == "reset" else value
			if (
				key
				in [
					"new_game",
					"lamp_automated",
					"first_request_solved",
					"workshop_unlocked",
					"letter_delivered"
				]
			):
				var fixture := load("res://tests/fixtures/states/%s.tres" % key) as GameState
				state = fixture.duplicate(true) as GameState
		"room":
			if not state.open_room(value) and value == "workshop":
				state.stage = GameState.AUTOMATED
				state.solved = true
				state.workshop_unlocked = true
				state.open_room(value)
		"fear":
			state.add_fear(value.to_int())
		"time":
			state.advance(value.to_int())
	return state
