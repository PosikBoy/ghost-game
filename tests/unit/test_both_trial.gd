extends RefCounted

const Model := preload("res://tests/playtests/both_model.gd")


func test_before_and_after_the_letter(_tree: SceneTree) -> bool:
	for room: String in ["kitchen", "workshop"]:
		var state := Model.initial(room, 0)
		var nina := room == "kitchen"
		if (
			state.fear != 0
			or state.kitchen_base() != 35
			or state.workshop_base() != 34
			or state.income() != (86.5 if nina else 86.0)
			or state.buy_reel("kitchen", 4)
			or state.buy_reel("workshop", 4)
		):
			return false
		state.advance(900000)
		if (
			state.fear != (77850 if nina else 77400)
			or state.letter != nina
			or state.radio_letter == nina
			or state.letter_read
			or state.radio_letter_read
			or not Model.affordable_pair(state)
		):
			return false
	return true


func test_both_purchases_instantly_and_ten_seconds_apart(_tree: SceneTree) -> bool:
	for echo: String in ["kitchen", "workshop"]:
		for first: String in ["kitchen", "workshop"]:
			for delay in [0, 10000]:
				if not _buy(echo, first, delay):
					return false
	return true


func _buy(echo: String, first: String, delay: int) -> bool:
	var state := Model.initial(echo)
	var nina := echo == "kitchen"
	var rate := (86.5 if nina else 86.0) + (48.0 if first == echo else 32.0)
	var other := "kitchen" if first == "workshop" else "workshop"
	if (
		not state.buy_reel(first, 4)
		or state.fear != (41850 if nina else 41400)
		or state.income() != rate
		or Model.affordable_pair(state)
	):
		return false
	state.advance(delay)
	return (
		state.buy_reel(other, 4)
		and not state.buy_reel(first, 4)
		and state.fear == (5850 if nina else 5400) + rate * delay / 1000.0
		and state.income() == (166.5 if nina else 166.0)
		and state.echo == echo
		and state.reels.level(first) == 5
		and state.reels.level(other) == 5
	)


func test_half_point_short(_tree: SceneTree) -> bool:
	var state := Model.initial()
	state.fear = 71999.5
	if Model.affordable_pair(state):
		return false
	state.fear = 72000
	return Model.affordable_pair(state) and state.fear == 72000
