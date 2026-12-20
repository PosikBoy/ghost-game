extends RefCounted

const PRICES: Dictionary[String, int] = {"lamp": 12, "spoon": 36, "bulb": 60}


func _purchase(state: GameState, item: String) -> bool:
	return state.buy_lamp() if item == "lamp" else state.buy(item)


func test_price_boundaries_and_repeat_purchases(_tree: SceneTree) -> bool:
	for item: String in PRICES:
		var price: int = PRICES[item]
		for extra: float in [-1.0, 0.0, 0.125, float(price)]:
			var state := GameState.new()
			if item != "lamp":
				state.add_fear(12)
				state.buy_lamp()
			state.fear = price + extra
			var before := state.snapshot()
			if _purchase(state, item) != (extra >= 0):
				printerr("Incorrect availability for ", item, " with ", price + extra)
				return false
			if extra < 0:
				if state.snapshot() != before:
					return false
				continue
			var after := state.snapshot()
			if state.fear != extra or _purchase(state, item) or state.snapshot() != after:
				printerr("Incorrect debit or duplicate purchase of ", item)
				return false
	return true


func test_upgrades_require_automation_but_not_the_puzzle(_tree: SceneTree) -> bool:
	var state := GameState.new()
	state.add_fear(228)
	if state.buy("spoon") or state.buy("bulb") or not state.buy_lamp():
		return false
	if not state.buy("spoon") or not state.buy("bulb") or state.fear != 120:
		return false
	if state.solved or state.buy("workshop") or state.assign_echo("kitchen"):
		return false
	state.nina.reveal()
	return state.submit() and state.echo == "" and state.buy("workshop") and state.fear == 0


func test_five_idle_seconds_in_both_orders_with_and_without_echo(_tree: SceneTree) -> bool:
	for first: String in ["spoon", "bulb"]:
		for assigned: bool in [false, true]:
			var state := GameState.new()
			state.add_fear(108)
			state.buy_lamp()
			if assigned:
				state.nina.reveal()
				state.submit()
				state.assign_echo("kitchen")
			var rates := [1.5, 4.5, 7.5] if assigned else [1, 3, 5]
			if not _earns_for_five_seconds(state, rates[0]):
				return false
			if not state.buy(first) or not _earns_for_five_seconds(state, rates[1]):
				return false
			var second := "bulb" if first == "spoon" else "spoon"
			if not state.buy(second) or not _earns_for_five_seconds(state, rates[2]):
				return false
			if state.echo_ms != (15000 if assigned else 0):
				return false
	return true


func _earns_for_five_seconds(state: GameState, rate: float) -> bool:
	var before := state.fear
	state.advance(5000)
	return state.income() == rate and state.fear - before == rate * 5


func test_legacy_lamp_and_upgrades_round_trip_before_answer(_tree: SceneTree) -> bool:
	var legacy := {
		"version": 1,
		"fear": 96.125,
		"stage": 3,
		"room": "kitchen",
		"solved": false,
		"workshop_unlocked": false,
		"letter": false,
		"elapsed_ms": 6000,
		"echo_ms": 0,
		"cooldown_ms": 0,
	}
	var state := GameState.new()
	if not state.restore(legacy) or state.fear != 96.125 or state.buy_lamp():
		return false
	if state.echo != "" or state.income() != 1 or state.spoon or state.bulb:
		return false
	for item in ["bulb", "spoon"]:
		if not state.buy(item):
			return false
		var copy := GameState.new()
		var saved: Dictionary = JSON.parse_string(JSON.stringify(state.snapshot()))
		if not copy.restore(saved) or copy.snapshot() != state.snapshot():
			return false
		state = copy
	return state.fear == 0.125 and state.income() == 5 and not state.solved and state.echo == ""


func test_passive_and_held_routes_to_full_kitchen(_tree: SceneTree) -> bool:
	for held: bool in [false, true]:
		var state := GameState.new()
		state.press()
		state.advance(6000)
		state.release()
		if not state.buy_lamp():
			return false
		for item: String in ["spoon", "bulb"]:
			if held:
				state.press()
			var idle_ms := 36000 if item == "spoon" else 20000
			state.advance(12000 if held else idle_ms)
			state.release()
			if not state.buy(item) or state.fear != 0:
				return false
		if state.elapsed_ms != (30000 if held else 62000) or state.income() != 5:
			return false
	return true
