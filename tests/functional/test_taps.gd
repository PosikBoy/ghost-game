extends "res://tests/functional/episode_case.gd"


func test_four_fast_taps_and_a_second_finger(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _series)


func _series() -> bool:
	for language in ["Russian", "English"]:
		await _language(language)
		for pattern in ["Lamp", "Flash", "mixed"]:
			_game.advance(1000)
			_game.state.fear = 0
			for i in 4:
				var target: String = (
					pattern if pattern != "mixed" else ("Lamp" if i % 2 == 0 else "Flash")
				)
				var other := "Lamp" if target == "Flash" else "Flash"
				var point := _button(target).get_global_rect().get_center()
				_touch(point, true)
				if i == 3:
					var second := _button(other).get_global_rect().get_center()
					_touch(second, true, false, 1)
					_touch(second, false, false, 1)
				_touch(point, false)
				await _game.get_tree().process_frame
				if _game.state.fear != i + 1 or _label("Manual") != "+" + str(i + 1):
					printerr(pattern, i, _game.state.fear, _label("Manual"))
					return false
				_game.advance(150)
	return true


func test_fractional_feedback_and_five_idle_seconds(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _fractional)


func _fractional() -> bool:
	await _language("Russian")
	var state := _game.state
	state.stage = 3
	state.solved = true
	state.spoon = true
	state.assign_echo("kitchen")
	_game.refresh()
	await _game.get_tree().process_frame
	await _tap("Flash")
	if state.fear != 1.125 or _label("Manual") != "+1,125":
		return false
	_game.advance(5000)
	return (
		state.fear == 23.625
		and not (_game.find_child("Manual", true, false) as Label).visible
		and _label("Passive") == "+1,5/с"
	)


func test_second_contact_on_radiator_and_shift_feedback(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _radiator)


func _radiator() -> bool:
	_game.state.stage = 3
	_game.state.solved = true
	_game.refresh()
	await _game.get_tree().process_frame
	var first := _lamp()
	var second := _game.kitchen.global_position + _game.kitchen.radiator_center()
	_touch(first, true)
	_touch(second, true, false, 1)
	_touch(first, false)
	_touch(second, false, false, 1)
	if _game.state.fear != 1:
		return false
	await _tap("Shift")
	first = _lamp()
	_touch(first, true)
	_touch(first, false)
	await _game.get_tree().process_frame
	var label := _game.find_child("Manual", true, false) as Label
	return _game.state.fear == 2 and label.is_visible_in_tree() and label.text == "+1"


func test_tab_cancels_keyboard_hold(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _keyboard_hold)


func _keyboard_hold() -> bool:
	var flash := _button("Flash") as ActionButton
	flash.grab_focus()
	_key(KEY_SPACE, true)
	if not flash.is_held() or _game.state.fear != 1:
		return false
	_key(KEY_TAB, true)
	_key(KEY_TAB, false)
	var next := _viewport.gui_get_focus_owner()
	_key(KEY_SPACE, false)
	_game.advance(1500)
	if not next is Button or next == flash or flash.is_held() or _game.state.fear != 1:
		return false
	flash.grab_focus()
	_key(KEY_SPACE, true)
	_key(KEY_SPACE, false)
	_game.advance(1000)
	return _game.state.fear == 2 and not flash.is_held()


func _key(code: Key, down: bool) -> void:
	var event := InputEventKey.new()
	event.keycode = code
	event.pressed = down
	_viewport.push_input(event, true)
