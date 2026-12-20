extends Node

var _touches: Dictionary[int, bool] = {}


func _input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	if event.canceled or not event.pressed:
		_touches.erase(event.index)
	else:
		_touches[event.index] = true
		if _touches.size() > 1:
			cancel_buttons()
			get_viewport().set_input_as_handled()


func cancel_buttons() -> void:
	for item: ActionButton in get_parent().find_children("*", "ActionButton", true, false):
		item.cancel()


func reset() -> void:
	_touches.clear()
	cancel_buttons()
