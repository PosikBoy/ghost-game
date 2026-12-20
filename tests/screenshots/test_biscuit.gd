extends "res://tests/functional/episode_case.gd"


func test_biscuit_and_guest_answers(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _frames, true)


func _frames() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.flour = true
	_game.options.reduced = true
	_game.options.large = true
	var notice := _game.find_child("ReturnNotice", true, false) as ReturnNotice
	var ok := true
	for locale in ["ru", "en"]:
		for place in ["bowl", "wall"]:
			_game.state = GameState.new()
			_game.state.stage = GameState.AUTOMATED
			_game.state.solved = true
			_game.state.assign_echo("kitchen")
			_game.set_language(locale)
			await _game.get_tree().process_frame
			await _tap("Sieve")
			await _tap("FlourBowl" if place == "bowl" else "FlourWall")
			_game.advance(3000)
			await _game.get_tree().process_frame
			await _tap("LeaveBiscuit")
			if _game.state.flour.biscuit != "waiting":
				return false
			var label := "biscuit_%s_%s" % [place, locale]
			ok = await Snapshot.check(_viewport, label, true) and ok
			var before := _game.state.fear
			_game.state.flour.answer_biscuit()
			_game.advance(_game.state.balance.letter_delay_ms)
			await _game.get_tree().process_frame
			ok = await Snapshot.check(_viewport, "answer_" + label, true) and ok
			notice.announce(_game.state.fear - before)
			_game.advance(850)
			await _game.get_tree().process_frame
			var banner := notice.get_global_rect()
			if (
				not notice.is_visible_in_tree()
				or notice.mouse_filter != Control.MOUSE_FILTER_IGNORE
				or banner.has_point(_lamp())
				or banner.intersects(_button("Sieve").get_global_rect())
			):
				return false
			ok = await Snapshot.check(_viewport, "return_" + label, true) and ok
			_game.advance(5950)
	return ok
