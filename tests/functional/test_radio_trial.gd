extends "res://tests/functional/episode_case.gd"

const Trial := preload("res://tests/playtests/radio_trial.gd")


func test_radio_forecast_interruption_and_purchase(tree: SceneTree) -> bool:
	return await _both_variants(tree, _buy_light)


func test_radio_direct_route_and_free_reply(tree: SceneTree) -> bool:
	return await _both_variants(tree, _go_directly)


func _both_variants(tree: SceneTree, scenario: Callable) -> bool:
	for variant_b in [false, true]:
		for language in ["ru", "en"]:
			if not await _at_all_sizes(tree, scenario.bind(variant_b, language)):
				printerr("Radio trial failed in ", language, ", variant B = ", variant_b)
				return false
	return true


func _start(variant_b: bool, language: String) -> bool:
	Trial.start(_game, variant_b, language)
	await _game.get_tree().process_frame
	var state := _game.state
	return (
		_game.options.large
		and _game.options.reduced
		and state.solved
		and state.spoon
		and not state.bulb
		and state.echo.is_empty()
		and state.fear == 90
		and state.income() == 3
		and _text("RadioPrice").contains("160")
		and _targets_fit()
	)


func _text(id: String) -> String:
	var label := _game.find_child(id, true, false) as Label
	if not label or not label.is_visible_in_tree():
		return ""
	return label.text.replace("\n", " ").replace("\u00a0", " ")


func _targets_fit() -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	for id in ["Done", "GoodsTab", "EchoTab", "IncomeTab", "Bulb"]:
		var button := _button(id)
		var rect := button.get_global_rect()
		if (
			not button.is_visible_in_tree()
			or not bounds.encloses(rect)
			or rect.size.x < 48
			or rect.size.y < 48
		):
			printerr("Unreachable shop target ", id, " at ", rect)
			return false
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr("Insufficient gap around ", id, " at ", rect, " near ", other)
				return false
		areas.append(rect)
	return true


func _forecast(variant_b: bool, language: String, elapsed: bool) -> bool:
	var door := "До двери %s с" if language == "ru" else "Door in %s s"
	var radio := "До радио %s с" if language == "ru" else "Radio in %s s"
	var caption := (
		"Сейчас → со светом, без тапов" if language == "ru" else "Now → with light, no taps"
	)
	var expected := [
		door % ("8 → 17" if elapsed else "10 → 18"),
		radio % ("62 → 49" if elapsed else "64 → 50") if variant_b else "",
		caption
	]
	var actual := [_text("DoorETA"), _text("RadioETA"), _text("ShopGoal")]
	if actual != expected:
		printerr("Forecast mismatch: ", actual, " expected ", expected)
		return false
	return _targets_fit()


func _price_point() -> Vector2:
	var rect := _button("Bulb").get_global_rect()
	return Vector2(rect.end.x - 42, rect.get_center().y)


func _hold(variant_b: bool, language: String, point: Vector2) -> bool:
	_touch(point, true)
	await _game.get_tree().process_frame
	if not _forecast(variant_b, language, false):
		return false
	_touch(point, true, false, 1)
	_touch(point, false, false, 1)
	if _game.state.fear != 90 or _game.state.bulb:
		return false
	_game.advance(2000)
	await _game.get_tree().process_frame
	return _game.state.fear == 96 and not _game.state.bulb and _forecast(variant_b, language, true)


func _buy_light(variant_b: bool, language: String) -> bool:
	if not await _start(variant_b, language):
		return false
	var state := _game.state
	state.solved = false
	_game.refresh()
	await _game.get_tree().process_frame
	if not _comparison_hidden():
		return false
	state.solved = true
	_game.refresh()
	await _game.get_tree().process_frame
	if not await _language_cancel(variant_b, language):
		return false
	var point := _price_point()
	if not await _hold(variant_b, language, point):
		return false
	_touch(point, false)
	if not state.bulb or state.fear != 36 or state.income() != 5:
		return false
	await _tap("Done")
	_game.advance(1000)
	await _tap("Shop")
	return state.fear == 41 and state.bulb and _button("Bulb").disabled


func _language_cancel(variant_b: bool, language: String) -> bool:
	var point := _price_point()
	_touch(point, true)
	await _game.get_tree().process_frame
	if not _forecast(variant_b, language, false):
		return false
	_game.set_language("en" if language == "ru" else "ru")
	_touch(point, false)
	if TranslationServer.get_locale() == language or not _preview_closed(90):
		return false
	_game.set_language(language)
	await _game.get_tree().process_frame
	return true


func _preview_closed(balance: int) -> bool:
	return (
		not _game.state.bulb
		and _game.state.fear == balance
		and _text("DoorETA").is_empty()
		and _text("RadioETA").is_empty()
		and _text("RadioPrice").contains("160")
	)


func _comparison_hidden() -> bool:
	var bulb := _button("Bulb") as ActionButton
	if not bulb.is_visible_in_tree() or not _text("RadioPrice").is_empty():
		return false
	var point := _price_point()
	_touch(point, true)
	var hidden := bulb.is_held()
	for id in ["DoorETA", "RadioETA", "RadioPrice"]:
		hidden = hidden and _text(id).is_empty()
	_touch(point, false, true)
	return hidden and not _game.state.bulb


func _go_directly(variant_b: bool, language: String) -> bool:
	if not await _start(variant_b, language):
		return false
	var state := _game.state
	var point := _price_point()
	if not await _hold(variant_b, language, point):
		return false
	_drag(point + Vector2.UP * 60, Vector2.UP * 60)
	_touch(point, false)
	if not _preview_closed(96):
		return false
	await _tap("Done")
	await _tap("House")
	_game.advance(8000)
	await _tap("Unlock")
	if state.room != "workshop" or state.fear != 0 or state.radio:
		return false
	for id in ["Reply", "Knock", "Radio", "Send"]:
		await _tap(id)
	if not state.radio_solved or state.radio or state.fear != 0 or state.income() != 3:
		return false
	return await _buy_radio()


func _buy_radio() -> bool:
	var state := _game.state
	_game.advance(20000)
	for id in ["House", "KitchenDoor", "Shop"]:
		await _tap(id)
	if state.fear != 60 or not _comparison_hidden():
		return false
	for id in ["Done", "House", "WorkshopDoor"]:
		await _tap(id)
	_game.advance(33000)
	if state.fear != 159 or not _button("BuyRadio").disabled:
		return false
	_game.advance(1000)
	await _game.get_tree().process_frame
	await _tap("BuyRadio")
	if not state.radio or state.fear != 2 or state.workshop_base() != 4 or state.income() != 7:
		return false
	_game.advance(1000)
	return state.fear == 9 and state.echo.is_empty() and not state.bulb


func test_cancelled_drag_blocks_second_purchase_until_lift(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _drag_and_hold)


func _drag_and_hold() -> bool:
	if not await _start(true, "ru"):
		return false
	var point := _price_point()
	_touch(point, true)
	var delta := Vector2.UP * 65
	_drag(point + delta, delta)
	_touch(point, true, false, 1)
	_touch(point, false, false, 1)
	_touch(point + delta, false)
	if not _preview_closed(90):
		printerr("Second finger bought the light during a drag: ", _game.state.fear)
		return false
	_touch(point, true)
	_touch(point, false)
	var state := _game.state
	if state.fear != 30 or not state.bulb:
		return false
	await _tap("Done")
	await _tap("House")
	_game.advance(18000)
	await _tap("Unlock")
	if state.fear != 0 or state.room != "workshop":
		return false
	_game.advance(32000)
	await _game.get_tree().process_frame
	await _tap("BuyRadio")
	return state.radio and state.income() == 9 and state.fear == 0 and not state.radio_solved


func test_trial_scenes_leave_demo_profile_untouched(tree: SceneTree) -> bool:
	var mute := AudioServer.is_bus_mute(0)
	var original := TranslationServer.get_locale()
	for variant in ["a", "b"]:
		var scene := load("res://tests/playtests/radio_%s.tscn" % variant) as PackedScene
		var trial := scene.instantiate()
		tree.root.add_child(trial)
		var game := trial.get_node("Main") as Main
		game.set_process(false)
		var light := game.find_child("Bulb", true, false) as ActionButton
		var radio := game.find_child("RadioETA", true, false) as Label
		light.started.emit()
		var valid: bool = (
			game.profile.is_empty()
			and game.session.saves == null
			and game.state.fear == 90
			and game.state.income() == 3
			and game.options.reduced
			and game.options.large
			and AudioServer.is_bus_mute(0)
			and radio.is_visible_in_tree() == (variant == "b")
		)
		light.ended.emit()
		trial.free()
		TranslationServer.set_locale(original)
		if not valid or AudioServer.is_bus_mute(0) != mute:
			return false
	return true
