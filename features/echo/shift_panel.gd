class_name ShiftPanel
extends VBoxContainer

signal selected(id: String)
signal changed
signal closed

var _echo: ActionButton
var _spoon: ActionButton
var _bulb: ActionButton
var _state: GameState


func _ready() -> void:
	_echo = Palette.action(self, "Assign", "", _assign, Palette.MINT)
	_spoon = Palette.action(self, "Spoon", "", selected.emit.bind("spoon"), Palette.GOLD)
	_bulb = Palette.action(self, "Bulb", "", selected.emit.bind("bulb"), Palette.GOLD)
	_spoon.started.connect(_begin_purchase.bind(_spoon, _bulb))
	_bulb.started.connect(_begin_purchase.bind(_bulb, _spoon))
	Palette.action(self, "Done", "knock.leave", closed.emit)


func _begin_purchase(item: ActionButton, other: ActionButton) -> void:
	if other.is_held():
		item.cancel()


func present(state: GameState) -> void:
	_state = state
	var workshop := state.room == "workshop"
	_spoon.visible = not workshop
	_bulb.visible = not workshop
	var bonus := state.kitchen_base() * 0.5
	if workshop:
		bonus = state.balance.radio_per_second * 0.5 if state.radio else 0.0
	var active := state.echo == state.room
	_echo.text = (
		tr("shift.free")
		if active
		else tr("shift.assign" if state.echo == "" else "shift.move") % GameText.rate(bonus)
	)
	var factor := 1.5 if active else 1.0
	_offer(
		_spoon,
		"shift.spoon",
		state.spoon,
		state.balance.spoon_cost,
		state.balance.spoon_per_second * factor
	)
	_offer(
		_bulb,
		"upgrade.bulb",
		state.bulb,
		state.balance.bulb_cost,
		state.balance.bulb_per_second * factor
	)


func _offer(item: ActionButton, key: String, bought: bool, price: int, gain: float) -> void:
	item.disabled = bought or _state.fear < price
	item.text = GameText.offer(_state, key, bought, price, gain)
	item.add_theme_font_size_override(
		"font_size", 16 if get_viewport_rect().size.x <= 320 else get_theme_default_font_size()
	)


func _assign() -> void:
	_state.assign_echo("" if _state.echo == _state.room else _state.room)
	changed.emit()
