extends "res://ui/price_button.gd"


func _init() -> void:
	super("Unlock", "Door")


func present(state: GameState) -> void:
	visible = not state.workshop_unlocked
	if not visible:
		cancel()
		return
	_show_offer(state, state.balance.workshop_cost, tr("house.open_workshop"))
