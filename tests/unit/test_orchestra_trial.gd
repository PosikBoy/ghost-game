extends RefCounted

const Plan := preload("res://tests/playtests/orchestra_model.gd")


func test_all_four_paths(_tree: SceneTree) -> bool:
	for path in [
		[360, false, 631, 36011.5, 11.5],
		[360, true, 616, 36036.0, 36.0],
		[30000, false, 107, 36045.5, 45.5],
		[30000, true, 109, 36016.5, 16.5],
	]:
		if not _path(path[0], path[1], path[2], path[3], path[4]):
			return false
	return true


func _path(amount: int, dial: bool, seconds: int, wallet: float, left: float) -> bool:
	var state := Plan.initial(amount)
	var before := state.snapshot()
	var forecast := Plan.with_dial(state) if dial else Plan.remaining(state)
	if forecast != seconds or state.snapshot() != before or state.buy_reel("kitchen", 4):
		return false
	if dial and not state.buy_reel("workshop", 0):
		return false
	if state.fear != amount - (360 if dial else 0) or state.income() != (58.5 if dial else 56.5):
		return false
	return (
		Plan.skip(state)
		and state.fear == wallet
		and state.elapsed_ms == seconds * 1000
		and state.echo_ms == state.elapsed_ms
		and not state.letter
		and not state.radio_letter
		and not Plan.skip(state)
		and state.buy_reel("kitchen", 4)
		and state.fear == left
		and state.income() == (106.5 if dial else 104.5)
		and state.echo == "kitchen"
		and state.kitchen_base() * 1.5 == 100.5
	)


func test_equal_at_three_minutes(_tree: SceneTree) -> bool:
	var state := Plan.initial(25830)
	return (
		Plan.remaining(state) == 180
		and Plan.with_dial(state) == 180
		and Plan.duration(180) == "3:00"
	)


func test_exact_threshold_and_extra_purchase(_tree: SceneTree) -> bool:
	var state := Plan.initial(30000)
	if not state.buy_reel("workshop", 0) or not state.buy_reel("workshop", 1):
		return false
	if state.fear != 28200 or state.income() != 62.5 or Plan.remaining(state) != 125:
		return false
	state.fear = 35999.5
	if Plan.remaining(state) != 1 or state.buy_reel("kitchen", 4):
		return false
	state.fear = 36000
	return Plan.remaining(state) == 0 and not Plan.skip(state) and state.buy_reel("kitchen", 4)
