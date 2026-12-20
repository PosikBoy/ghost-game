extends RefCounted


static func initial(echo := "kitchen", pause_ms := 900000) -> GameState:
	var state := GameState.new()
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.spoon = true
	state.bulb = true
	state.workshop_unlocked = true
	state.radio_solved = true
	state.radio = true
	state.assign_echo(echo)
	for room in ReelDeck.ROOMS:
		for i in 4:
			state.reels.install(room)
	state.advance(pause_ms)
	return state


static func affordable_pair(state: GameState) -> bool:
	return (
		state.reels.level("kitchen") == 4
		and state.reels.level("workshop") == 4
		and state.fear >= state.reels.price("kitchen") + state.reels.price("workshop")
	)
