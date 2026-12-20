extends "res://tests/playtests/circuit/circuit_case.gd"


func test_three_circuit_states_and_cost_preview(tree: SceneTree) -> bool:
	return await at_all_sizes(tree, _views)


func _views() -> bool:
	await tap("Compare")
	if not await _frame("table"):
		return false
	await tap("Single")
	if not await _frame("open"):
		return false
	await tap("Compare")
	await tap("Pair")
	trial.advance(2900)
	await tap("Auto")
	await tap("Confirm")
	if not await _frame("wait"):
		return false
	trial.advance(1000)
	if not await _frame("auto"):
		return false
	await tap("Hand")
	await tap("Confirm")
	trial.advance(2700)
	await tap("Lamp")
	if not await _frame("hand"):
		return false
	return viewport.size.x != 320 or await _absence()


func _absence() -> bool:
	for id in ["Compare", "Maximum", "Compare", "Leave"]:
		await tap(id)
	return await _frame("absence")


func _frame(key: String) -> bool:
	await settle()
	return await Snapshot.check(viewport, "circuit_" + key + "_" + locale, true)
