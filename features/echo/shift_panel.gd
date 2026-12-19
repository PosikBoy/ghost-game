class_name ShiftPanel
extends VBoxContainer

signal changed
signal closed

var _echo: ActionButton
var _spoon: ActionButton
var _bulb: ActionButton
var _state: GameState


func _ready() -> void:
	_echo = Palette.action(self, "Assign", "", _assign, Palette.MINT)
	_spoon = Palette.action(self, "Spoon", "", _buy.bind("spoon"), Palette.GOLD)
	_bulb = Palette.action(self, "Bulb", "", _buy.bind("bulb"), Palette.GOLD)
	Palette.action(self, "Done", "knock.leave", closed.emit)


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
		"shift.bulb",
		state.bulb,
		state.balance.bulb_cost,
		state.balance.bulb_per_second * factor
	)


func _offer(item: ActionButton, key: String, bought: bool, price: int, gain: float) -> void:
	item.disabled = bought or _state.fear < price
	item.text = GameText.offer(_state, key, bought, price, gain)


func _assign() -> void:
	_state.assign_echo("" if _state.echo == _state.room else _state.room)
	changed.emit()


func _buy(id: String) -> void:
	_state.buy(id)
	changed.emit()
