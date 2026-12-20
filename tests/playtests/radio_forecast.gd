extends RefCounted


static func times(state: GameState, include_radio: bool) -> Vector2i:
	if (
		state.stage != GameState.AUTOMATED
		or not state.solved
		or state.room != "kitchen"
		or state.workshop_unlocked
	):
		return Vector2i(-1, -1)

	# Opening the door does not change income. Round only after combining both costs.
	var balance := state.balance
	var cost := balance.workshop_cost + (balance.radio_cost if include_radio else 0)
	var result := Vector2i(state.wait_seconds(cost), -1)
	if state.bulb or state.fear < balance.bulb_cost:
		return result

	var gain := Economy.income_units_per_ms(balance.bulb_per_second, state.echo == "kitchen")
	var rate := state.income() + gain * 1000.0 / Economy.UNITS_PER_POINT
	var missing := cost + balance.bulb_cost - state.fear
	if missing <= 0:
		result.y = 0
	elif rate > 0:
		result.y = ceili(missing / rate)
	return result
