class_name ActionButton
extends Button

signal started
signal ended
signal confirmed

const KEYBOARD := -3
const NONE := -2
const MOUSE := -1
var _pointer := NONE
var _start := Vector2.ZERO


static func limit_panel_to_one_press(panel: Control) -> void:
	var buttons := panel.find_children("*", "ActionButton", true, false)
	for button: ActionButton in buttons:
		button.started.connect(button._check_other_buttons.bind(buttons))


func _check_other_buttons(buttons: Array[Node]) -> void:
	for other: ActionButton in buttons:
		if other != self and other.is_held():
			cancel()
			return


func is_held() -> bool:
	return _pointer != NONE


func exclude_simultaneous_presses_with(other: ActionButton) -> void:
	started.connect(other._cancel_competing_press.bind(self))
	other.started.connect(_cancel_competing_press.bind(other))


func _cancel_competing_press(other: ActionButton) -> void:
	if is_held():
		other.cancel()


func cancel() -> void:
	if _pointer != NONE:
		_pointer = NONE
		ended.emit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_FOCUS_EXIT and _pointer == KEYBOARD:
		cancel()


func _gui_input(event: InputEvent) -> void:
	if disabled or event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventKey and event.is_action("ui_accept") and not event.echo:
		_handle(KEYBOARD, size / 2, event.pressed, false)
	elif event is InputEventScreenTouch:
		_handle(event.index, event.position, event.pressed, event.canceled)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_handle(MOUSE, event.position, event.pressed, event.canceled)
	elif event is InputEventScreenDrag and event.index == _pointer:
		_move(event.position)
	elif event is InputEventMouseMotion and _pointer == MOUSE:
		_move(event.position)


func _move(point: Vector2) -> void:
	if point.distance_to(_start) > 12 or not Rect2(Vector2.ZERO, size).has_point(point):
		cancel()


func _handle(pointer: int, point: Vector2, down: bool, canceled: bool) -> void:
	accept_event()
	if canceled:
		if _pointer == pointer:
			cancel()
	elif down and _pointer == NONE:
		_pointer = pointer
		_start = point
		started.emit()
	elif not down and _pointer == pointer:
		_move(point)
		if _pointer != NONE:
			cancel()
			confirmed.emit()
