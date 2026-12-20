extends "res://tests/functional/episode_case.gd"


func test_spoon_and_bilingual_shift_timer(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _spoon_and_timer)


func test_optional_bulb_at_sixty(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _optional_bulb)


func _start_shift(language: String) -> void:
	await _language(language)
	_game.state.stage = GameState.AUTOMATED
	_game.state.solved = true
	_game.refresh()
	await _game.get_tree().process_frame
	await _tap("Shift")
	await _tap("Assign")


func _spoon_and_timer() -> bool:
	await _start_shift("Russian")
	var state := _game.state
	if (
		state.echo != "kitchen"
		or state.fear != 0
		or not _label("Rate").contains("+1,5/с")
		or _button("AssignOther").is_visible_in_tree()
	):
		printerr("Assigning a shift at zero should boost the lamp: ", _label("Rate"))
		return false
	await _tap("GoodsTab")
	_game.advance(23999)
	await _tap("Spoon")
	if state.spoon or state.fear >= 36:
		return false
	_game.advance(1)
	if state.fear != 36:
		return false
	await _tap("Spoon")
	if not state.spoon or state.fear != 0 or not _label("Rate").contains("+4,5/с"):
		printerr("Expected the spoon for 36 and a boosted rate: ", _label("Rate"))
		return false
	_game.advance(36000)
	await _tap("EchoTab")
	if (
		not _label("EchoProgress").contains("Нин")
		or not _label("EchoProgress").contains("14 минут")
	):
		printerr("Expected Nina with 14 minutes left: ", _label("EchoProgress"))
		return false
	return await _switch_and_resume()


func _switch_and_resume() -> bool:
	await _language("English")
	var state := _game.state
	if (
		state.echo != "kitchen"
		or state.echo_ms != 60000
		or state.fear != 162
		or not _label("Rate").contains("+4.5/s")
		or not _label("EchoProgress").contains("Nina")
		or not _label("EchoProgress").contains("14 minutes")
	):
		printerr("Expected an uninterrupted shift in English: ", _label("EchoProgress"))
		return false
	await _tap("Assign")
	_game.advance(10000)
	if state.echo != "" or state.echo_ms != 60000 or state.fear != 192:
		printerr("Unassigned kitchen should earn base income without advancing Nina's letter")
		return false
	await _tap("Assign")
	await _tap("Done")
	_game.advance(1000)
	return (
		_button("Shift").is_visible_in_tree()
		and state.echo == "kitchen"
		and state.echo_ms == 61000
		and state.fear == 196.5
		and not state.bulb
	)


func _optional_bulb() -> bool:
	await _start_shift("English")
	await _tap("GoodsTab")
	_game.advance(40000)
	if _game.state.fear != 60:
		return false
	await _tap("Bulb")
	return (
		_game.state.bulb
		and not _game.state.spoon
		and _game.state.fear == 0
		and _label("Rate").contains("+4.5/s")
	)


func test_shift_accepts_only_first_simultaneous_purchase(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _two_fingers)


func _two_fingers() -> bool:
	await _start_shift("English")
	await _tap("GoodsTab")
	_game.advance(64000)
	var spoon := _button("Spoon").get_global_rect().get_center()
	var bulb := _button("Bulb").get_global_rect().get_center()
	_touch(spoon, true)
	_touch(bulb, true, false, 1)
	_touch(spoon, false)
	_touch(bulb, false, false, 1)
	var state := _game.state
	if not state.spoon or state.bulb or state.fear != 60:
		printerr("Simultaneous shift purchases: ", state.snapshot())
		return false
	await _tap("Bulb")
	return state.bulb and state.fear == 0


func test_echo_destinations_and_second_light(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _compare_shifts)


func test_shift_letters_resume_and_arrive_once(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _both_letters)


func _two_rooms(room: String) -> void:
	var state := _game.state
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language("ru")
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.spoon = true
	state.workshop_unlocked = true
	state.radio = true
	state.radio_solved = true
	state.assign_echo("kitchen")
	_game.enter(room)
	_game.advance(61000)
	await _game.get_tree().process_frame
	await _tap("Shift")


func _rates(kitchen: float, workshop: float) -> bool:
	var state := _game.state
	var upstairs := state.room == "workshop"
	var first := _button("AssignOther" if upstairs else "Assign")
	var second := _button("Assign" if upstairs else "AssignOther")
	var current := kitchen if state.echo == "kitchen" else workshop
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	if (
		state.income() != current
		or _label("Rate") != GameText.rate(current)
		or _label("EchoComparison") != _game.tr("shift.compare")
		or _label("ShopGoal") != _game.tr("shop.production") % GameText.rate(current)
		or _game.size != Vector2(_viewport.size)
		or not first.text.contains(_game.tr("game.kitchen"))
		or not first.text.contains(GameText.rate(kitchen))
		or not second.text.contains(_game.tr("game.workshop"))
		or not second.text.contains(GameText.rate(workshop))
		or first.get_global_rect().end.x + 8 > second.get_global_rect().position.x
	):
		printerr(
			"Unexpected shift comparison: ", first.text, " / ", second.text, " / ", _label("Rate")
		)
		return false
	for button: Button in [first, second, _button("Done")]:
		if (
			not button.is_visible_in_tree()
			or not bounds.encloses(button.get_global_rect())
			or button.size.x < 48
			or button.size.y < 48
		):
			printerr("Shift button out of reach: ", button.name, " ", button.get_global_rect())
			return false
	var active := first if state.echo == "kitchen" else second
	var other := second if active == first else first
	return (
		active.text.contains(_game.tr("shift.free"))
		and other.text.contains(_game.tr("shift.transfer"))
	)


func _cancel_transfer() -> bool:
	var point := _button("AssignOther").get_global_rect().get_center()
	var before := _game.state.snapshot()
	_touch(point, true)
	var unchanged := _game.state.snapshot() == before
	_drag(point + Vector2(18, 0), Vector2(18, 0))
	_touch(point, false)
	return unchanged and _game.state.snapshot() == before


func _compare_shifts() -> bool:
	await _two_rooms("kitchen")
	var state := _game.state
	if not _rates(8.5, 9) or not _progress("1:01/15:00", "0:00/15:00"):
		return false
	if not _cancel_transfer():
		return false
	await _tap("AssignOther")
	_game.advance(125000)
	if state.echo != "workshop" or not _rates(8.5, 9) or not _progress("1:01/15:00", "2:05/15:00"):
		return false
	await _tap("GoodsTab")
	await _tap("Bulb")
	await _tap("EchoTab")
	if not state.bulb or not _rates(11.5, 11):
		return false
	await _language("English")
	if not _rates(11.5, 11) or not _progress("1:01/15:00", "2:05/15:00"):
		return false
	await _tap("Assign")
	_game.advance(1000)
	return (
		state.echo == "kitchen"
		and _rates(11.5, 11)
		and _progress("1:02/15:00", "2:05/15:00")
		and await _recall_and_post()
	)


func _recall_and_post() -> bool:
	await _tap("Assign")
	_game.advance(30000)
	if (
		_game.state.echo != ""
		or _game.state.income() != 9
		or not _progress("1:02/15:00", "2:05/15:00")
		or not _button("AssignOther").text.contains(_game.tr("shift.place"))
	):
		return false
	var other := _button("AssignOther").get_global_rect().get_center()
	var here := _button("Assign").get_global_rect().get_center()
	_touch(other, true)
	_touch(here, true, false, 1)
	_touch(other, false)
	_touch(here, false, false, 1)
	return _game.state.echo == "workshop" and _rates(11.5, 11)


func _progress(nina: String, semyon: String) -> bool:
	var detail := _game.find_child("EchoProgress", true, false) as Label
	var lines := detail.text.split("\n")
	if (
		not detail.is_visible_in_tree()
		or lines.size() != 3
		or detail.get_line_count() > 3
		or not lines[1].contains(_game.tr("shift.nina"))
		or not lines[2].contains(_game.tr("shift.semyon"))
		or not lines[1].contains(nina)
		or not lines[2].contains(semyon)
	):
		printerr("Unexpected letter progress: ", lines)
		return false
	return true


func _both_letters() -> bool:
	await _two_rooms("workshop")
	var state := _game.state
	await _language("English")
	if not _rates(8.5, 9):
		return false
	await _tap("Assign")
	_game.advance(899000)
	await _language("Russian")
	if state.echo != "workshop" or not _progress("1:01/15:00", "14:59/15:00"):
		return false
	await _tap("AssignOther")
	_game.advance(839000)
	if not state.letter or state.radio_letter or not _progress("✓", "14:59/15:00"):
		return false
	var nina_at := state.letter_at_ms
	await _tap("Assign")
	_game.advance(1000)
	if not state.radio_letter or not _progress("✓", "✓"):
		return false
	var semyon_at := state.radio_letter_at_ms
	await _tap("AssignOther")
	_game.advance(900000)
	await _tap("Assign")
	_game.advance(900000)
	return (
		state.letter_at_ms == nina_at
		and state.radio_letter_at_ms == semyon_at
		and state.echo_ms == 900000
		and state.radio_ms == 900000
		and _progress("✓", "✓")
	)
