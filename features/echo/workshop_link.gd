class_name WorkshopLink
extends ActionButton

var _reflection := ActionButton.new()

var _kitchen: Kitchen


func setup(panel: Control, kitchen: Kitchen, inspect: Callable, visit: Callable) -> void:
	_kitchen = kitchen
	panel.add_child(self)
	confirmed.connect(visit)
	kitchen.resized.connect(_position)
	name = "GoUp"
	custom_minimum_size.y = 56
	ShopTheme.button(self, ShopTheme.SUN, 18)
	_reflection.name = "Reflection"
	_reflection.self_modulate.a = 0
	_reflection.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	_reflection.size = Vector2(48, 48)
	_reflection.confirmed.connect(inspect)
	kitchen.add_child(_reflection)
	exclude_simultaneous_presses_with(_reflection)


func _position() -> void:
	_reflection.position = _kitchen.reflection_center() - _reflection.size / 2


func present(state: GameState, inspecting: bool, shopping: bool) -> void:
	_kitchen.inspecting = inspecting
	_reflection.visible = (
		state.solved and state.room == "kitchen" and not state.answering and not shopping
	)
	_reflection.accessibility_name = tr("bridge.window")
	visible = _reflection.visible and inspecting
	if not visible:
		cancel()
		return
	var price := state.balance.workshop_cost
	var missing := price - floori(state.fear)
	disabled = not state.workshop_unlocked and missing > 0
	text = tr("bridge.visit") if state.workshop_unlocked else tr("house.unlock") % price
	if disabled:
		text += "\n" + tr("bridge.short") % missing
