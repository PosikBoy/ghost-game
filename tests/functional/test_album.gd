extends "res://tests/functional/episode_case.gd"


func test_inspections_pair_and_pipe_after_restart(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _round_trip)


func test_legacy_meeting_at_both_addresses(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _legacy)


func test_cancel_keeps_ring_despite_second_finger_reset(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _both_languages.bind(_cancel_before_reset))


func test_install_keeps_order_despite_second_finger_swap(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _both_languages.bind(_install_before_swap))


func test_dragged_album_back_blocks_install_and_reset(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _both_languages.bind(_drag_before_ring_change))


func _both_languages(scenario: Callable) -> bool:
	for locale in ["ru", "en"]:
		_game.state = GameState.new()
		_after_tea(_game.state, true)
		_game.options.large = true
		_game.set_language(locale)
		await _viewport.get_tree().process_frame
		await _tap("Journal")
		await _tap("Album")
		await _inspect("Cord")
		await _inspect("Tea")
		for id in ["AlbumPair", "PickCord", "PickTea"]:
			await _tap(id)
		if not await scenario.call():
			printerr(scenario.get_method(), " ", locale, " ", _game.state.album.snapshot())
			return false
		await _tap("AlbumClose")
		await _tap("JournalBack")
	return true


func _keeps_original_order(first: String, second: String) -> bool:
	var held := _button(first).get_global_rect().get_center()
	var other := _button(second).get_global_rect().get_center()
	_touch(held, true)
	_touch(other, true, false, 1)
	_touch(other, false, false, 1)
	_touch(held, false)
	await _viewport.get_tree().process_frame
	return (
		_button("AlbumPair").is_visible_in_tree()
		and _game.state.album.installed() == PackedStringArray(["cord", "tea"])
	)


func _cancel_before_reset() -> bool:
	var album := _game.state.album
	await _tap("AlbumInstall")
	await _tap("AlbumPair")
	await _tap("AlbumSwap")
	if not await _keeps_original_order("AlbumBack", "AlbumReset"):
		return false
	await _tap("AlbumPair")
	await _tap("AlbumReset")
	return album.installed().is_empty() and _button("AlbumPair").is_visible_in_tree()


func _install_before_swap() -> bool:
	var album := _game.state.album
	if not await _keeps_original_order("AlbumInstall", "AlbumSwap"):
		return false
	await _tap("AlbumPair")
	await _tap("AlbumSwap")
	await _tap("AlbumInstall")
	return album.installed() == PackedStringArray(["tea", "cord"])


func _drag_before_ring_change() -> bool:
	var album := _game.state.album
	await _tap("AlbumInstall")
	await _tap("AlbumPair")
	await _tap("AlbumSwap")
	var draft := tr("album.short.tea") + " → " + tr("album.short.cord")
	for action in ["AlbumInstall", "AlbumReset"]:
		var back := _button("AlbumBack") as ActionButton
		var origin := back.get_global_rect().get_center()
		var delta := Vector2.UP * 24
		var other := _button(action).get_global_rect().get_center()
		_touch(origin, true)
		if not back.is_held():
			return false
		_drag(origin + delta, delta)
		_touch(other, true, false, 1)
		_touch(other, false, false, 1)
		_touch(origin + delta, false)
		await _viewport.get_tree().process_frame
		if (
			album.installed() != PackedStringArray(["cord", "tea"])
			or not back.is_visible_in_tree()
			or _label("AlbumPreview") != draft
		):
			printerr("AlbumBack + ", action)
			return false
	await _tap("AlbumInstall")
	if album.installed() != PackedStringArray(["tea", "cord"]):
		return false
	await _tap("AlbumPair")
	await _tap("AlbumReset")
	return album.installed().is_empty() and _button("AlbumPair").is_visible_in_tree()


func _after_tea(state: GameState, kitchen: bool) -> void:
	state.stage = 3
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	for i in 2:
		state.tea.reveal()
		state.tea.submit()
	if kitchen:
		state.tea.choose("photo")
		state.tea.choose("spoon")
	else:
		state.tea.choose("relay")
	state.tea.submit()


func _legacy() -> bool:
	for kitchen in [true, false]:
		var past := GameState.new()
		_after_tea(past, kitchen)
		past.alarm.try_version("spoon")
		past.doors.add(0, "relay")
		past.doors.add(1, "spoon")
		past.doors.submit()
		var saved := past.snapshot()
		saved.erase("album")
		if not _game.state.restore(saved):
			return false
		_game.refresh()
		await _viewport.get_tree().process_frame
		await _tap("Journal")
		await _tap("Album")
		if not _game.state.album.found.is_empty() or not _button("AlbumLawyer").disabled:
			return false
		await _tap("AlbumTea")
		var key := "album.find." + past.tea.destination
		if _label("AlbumNote") != tr(key):
			return false
		await _tap("AlbumScene")
		await _tap("AlbumInspect")
		if _game.state.album.found != PackedStringArray(["tea"]):
			return false
		await _tap("AlbumBack")
		await _tap("AlbumClose")
		await _tap("JournalBack")
		var bad := _game.state.snapshot()
		bad.album.found.append("lawyer")
		if _game.state.restore(bad):
			return false
	return true


func _round_trip() -> bool:
	var path := "user://sounds_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	_game.time_source = func() -> int: return 100000
	_game.session.start(path + ".json", _game.state, 100000)
	var ok := await _collect() and await _restart(path)
	_game.free()
	for suffix in [".json", ".json.bak", ".cfg"]:
		if FileAccess.file_exists(path + suffix):
			DirAccess.remove_absolute(path + suffix)
	return ok


func _inspect(id: String) -> void:
	await _tap("Album" + id)
	await _tap("AlbumInspect")
	await _tap("AlbumBack")


func _collect() -> bool:
	var state := _game.state
	state.stage = 3
	state.solved = true
	state.workshop_unlocked = true
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language("ru")
	await _viewport.get_tree().process_frame
	await _tap("Journal")
	if _button("Album").is_visible_in_tree():
		return false
	await _tap("JournalBack")
	_game.enter("workshop")
	await _viewport.get_tree().process_frame
	await _tap("Reply")
	await _tap("Knock")
	await _tap("Radio")
	await _tap("Send")
	await _tap("Journal")
	await _tap("Album")
	await _inspect("Cord")
	if not _button("AlbumPair").disabled or not _button("AlbumTea").disabled:
		return false
	await _tap("AlbumClose")
	await _tap("JournalBack")
	await _tap("Tea")
	for i in 3:
		await _tap("TeaReveal")
		await _tap("TeaSend")
	await _tap("TeaVisit")
	await _tap("Journal")
	await _tap("Bells")
	for item in ["Relay", "Spoon"]:
		await _tap("Bell" + item)
	await _tap("Ring")
	await _tap("SwitchOrder")
	for item in ["Photo", "Spoon", "Indicator", "Relay"]:
		await _tap("Bell" + item)
	await _tap("Ring")
	await _tap("CasesBack")
	await _tap("Alarm")
	await _tap("AlarmSpoon")
	await _tap("AlarmClose")
	await _tap("Album")
	if state.album.found.size() != 1:
		return false
	await _inspect("Tea")
	await _inspect("Slippers")
	await _inspect("Lawyer")
	if not _button("AlbumMontage").disabled:
		return false
	await _inspect("Weekend")
	if not state.album.complete() or not _button("AlbumPair").is_visible_in_tree():
		return false
	return await _ring()


func _ring() -> bool:
	var state := _game.state
	await _tap("AlbumPair")
	await _tap("PickCord")
	await _tap("PickTea")
	await _tap("AlbumPlay")
	var player := _game.find_child("JournalView", true, false).player as AlbumAudio
	var original := player.stream
	await _tap("AlbumSwap")
	await _tap("AlbumPlay")
	if not original or original == player.stream:
		return false
	await _tap("AlbumInstall")
	await _tap("AlbumPair")
	await _tap("AlbumSwap")
	await _tap("AlbumBack")
	await _tap("AlbumMontage")
	var voice := player.stream
	await _tap("Settings")
	await _tap("English")
	if player.playing or player.stream != voice:
		return false
	await _tap("Back")
	if _label("AlbumNote") != tr("album.voice") or voice == player.stream:
		return false
	await _tap("AlbumReplay")
	await _tap("AlbumBack")
	return (
		state.album.installed() == PackedStringArray(["tea", "cord"])
		and state.doors.first == "slippers"
		and not state.radio
		and not state.letter
		and not state.radio_letter
		and state.fear == 0
	)


func _restart(path: String) -> bool:
	var expected := _game.state.snapshot()
	_game.free()
	_game = MAIN.instantiate() as Main
	_game.profile = path
	_game.time_source = func() -> int: return 100000
	_viewport.add_child(_game)
	_game.set_process(false)
	await _viewport.get_tree().process_frame
	var state := _game.state
	if state.snapshot() != expected:
		return false
	_game.enter("kitchen")
	await _viewport.get_tree().process_frame
	await _tap("Reply")
	var badge := _game.find_child("PipeBadge", true, false) as PipeBadge
	var before_switch := state.snapshot()
	for locale in ["en", "ru"]:
		_game.set_language(locale)
		await _viewport.get_tree().process_frame
		if not badge.is_visible_in_tree() or badge.pair != PackedStringArray(["tea", "cord"]):
			return false
		if TranslationServer.get_locale() != locale or state.snapshot() != before_switch:
			return false
	await _tap("Light")
	await _tap("Knock")
	await _tap("Send")
	if state.answering or not state.solved:
		return false
	await _tap("Journal")
	await _tap("Album")
	await _tap("AlbumMontage")
	await _tap("AlbumBack")
	await _tap("AlbumPair")
	await _tap("AlbumReset")
	await _tap("AlbumClose")
	await _tap("JournalBack")
	return not badge.visible and state.album.complete() and state.album.installed().is_empty()
