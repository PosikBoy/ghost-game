extends "res://ui/price_button.gd"


func _init() -> void:
	super("BuyRadio", "AutoRepeat")
	custom_minimum_size.y = 56
	add_child(PanelTouchGuard.new())


func guard_contacts(sections: Array[Node]) -> void:
	for section in sections:
		for button: ActionButton in section.find_children("*", "ActionButton", true, false):
			if button != self:
				exclude_simultaneous_presses_with(button)


func present(state: GameState) -> void:
	visible = state.room == "workshop" and not state.radio
	if not visible:
		cancel()
		return
	var gain := state.balance.radio_per_second * (1.5 if state.echo == "workshop" else 1.0)
	_show_offer(state, state.balance.radio_cost, tr("radio.buy") + "  " + GameText.rate(gain))
