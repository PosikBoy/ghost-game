extends RefCounted

const Forecast := preload("res://tests/playtests/radio_forecast.gd")


func _kitchen(fear: float) -> GameState:
	var state := GameState.new()
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.spoon = true
	state.fear = fear
	return state


func _expect(state: GameState, door: Vector2i, radio: Vector2i) -> bool:
	var before := state.snapshot()
	var to_door := Forecast.times(state, false)
	var to_radio := Forecast.times(state, true)
	if to_door != door or to_radio != radio or state.snapshot() != before:
		printerr(
			"Forecast at ", state.fear, " and ", state.income(), "/s: ", to_door, " / ", to_radio
		)
		return false
	return true


func test_forecast_during_preview_and_after_purchasing_light(_tree: SceneTree) -> bool:
	var state := _kitchen(90)
	if not _expect(state, Vector2i(10, 18), Vector2i(64, 50)):
		return false
	state.advance(2000)
	if state.fear != 96 or not _expect(state, Vector2i(8, 17), Vector2i(62, 49)):
		return false
	return (
		state.buy("bulb")
		and state.fear == 36
		and state.income() == 5
		and _expect(state, Vector2i(17, -1), Vector2i(49, -1))
	)


func test_radio_rounds_once_with_fractional_balance_and_echo(_tree: SceneTree) -> bool:
	# Rounding the door and the radio separately would give 10 + 54 instead of 63.
	var state := _kitchen(91.25)
	if not _expect(state, Vector2i(10, 18), Vector2i(63, 50)):
		return false
	state.assign_echo("kitchen")
	state.fear = 92.5
	if not _expect(state, Vector2i(7, 12), Vector2i(42, 33)):
		return false
	state.fear -= 1.0 / Economy.UNITS_PER_POINT
	return _expect(state, Vector2i(7, 12), Vector2i(42, 34))


func test_forecast_requires_ninas_reply_and_a_locked_door(_tree: SceneTree) -> bool:
	var state := _kitchen(120)
	var hidden := Vector2i(-1, -1)
	state.solved = false
	if not _expect(state, hidden, hidden):
		return false
	state.solved = true
	return state.buy("workshop") and _expect(state, hidden, hidden)


func test_fully_funded_and_unavailable_routes(_tree: SceneTree) -> bool:
	return (
		_expect(_kitchen(0), Vector2i(40, -1), Vector2i(94, -1))
		and _expect(_kitchen(60), Vector2i(20, 24), Vector2i(74, 56))
		and _expect(_kitchen(120), Vector2i(0, 12), Vector2i(54, 44))
		and _expect(_kitchen(280), Vector2i.ZERO, Vector2i(0, 12))
		and _expect(_kitchen(340), Vector2i.ZERO, Vector2i.ZERO)
	)


func test_zero_income_cannot_reach_an_unfunded_goal(_tree: SceneTree) -> bool:
	var state := _kitchen(120)
	state.balance = state.balance.duplicate() as EconomyBalance
	state.balance.lamp_per_second = 0
	state.balance.spoon_per_second = 0
	return _expect(state, Vector2i(0, 30), Vector2i(-1, 110))
