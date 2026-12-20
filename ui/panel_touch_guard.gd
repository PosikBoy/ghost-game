class_name PanelTouchGuard
extends Node

var _touches: Dictionary[int, bool] = {}
@onready var _panel := get_parent() as Control


# A drag cancels the button before the first finger leaves the screen.
func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	if event.canceled or not event.pressed:
		_touches.erase(event.index)
		return
	_touches[event.index] = true
	if (
		_touches.size() > 1
		and _panel.is_visible_in_tree()
		and _panel.get_global_rect().has_point(event.position)
	):
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT]:
		_touches.clear()
