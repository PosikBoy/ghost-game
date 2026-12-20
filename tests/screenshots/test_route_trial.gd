extends "res://tests/playtests/route_case.gd"


func test_shelf_handoff_and_replies(tree: SceneTree) -> bool:
	return await each_size(tree, _compare)


func _compare() -> bool:
	await launch(false)
	if not await _frame("a"):
		return false
	await launch(true)
	if not await _frame("b"):
		return false
	await tap("AfterDelivery")
	if not await _frame("queued"):
		return false
	for step in [
		[19000, "before"], [1000, "first"], [29000, "second"], [1000, "delivered"], [10000, "both"]
	]:
		await tap("Done")
		now += step[0]
		await tap("Resume")
		if not await _frame(step[1]):
			return false
	await tap("NinaLetter")
	if not await _frame("nina"):
		return false
	await tap("JournalBack")
	await tap("SemyonLetter")
	return await _frame("semyon")


func _frame(key: String) -> bool:
	await settle()
	return await Snapshot.check(viewport, "r62_%s_%s" % [key, language], true) and fits()
