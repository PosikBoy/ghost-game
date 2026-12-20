extends RefCounted

const STARTS := [360, 25830, 30000]


static func initial(amount: int) -> GameState:
	var state := GameState.new()
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.spoon = true
	state.bulb = true
	state.workshop_unlocked = true
	state.radio_solved = true
	state.radio = true
	state.assign_echo("kitchen")
	for i in 4:
		state.reels.install("kitchen")
	state.add_fear(amount)
	return state


static func remaining(state: GameState) -> int:
	return state.wait_seconds(state.reels.price("kitchen"))


static func with_dial(state: GameState) -> int:
	if state.reels.level("workshop") > 0 or state.reels.level("kitchen") == 5:
		return -1
	var price := state.reels.price("workshop")
	if price > state.fear:
		return -1
	var needed := state.reels.price("kitchen") - (state.fear - price)
	return ceili(maxf(0, needed) / state.reel_forecast("workshop"))


static func duration(seconds: int) -> String:
	return "%d:%02d" % [floori(seconds / 60.0), seconds % 60]


static func skip(state: GameState) -> bool:
	var seconds := remaining(state)
	if seconds <= 0:
		return false
	state.advance(seconds * 1000)
	return true
