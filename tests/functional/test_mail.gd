extends "res://tests/functional/episode_case.gd"


func test_delivery_during_both_replies_and_rereading(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _during_reply)


func test_held_letter_keeps_the_other_unread(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _two_unread.bind("NinaLetter"))


func test_held_back_closes_journal_without_reading(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _two_unread.bind("JournalBack"))


func _two_unread(first: String) -> bool:
	for locale in ["ru", "en"]:
		var state := GameState.new()
		state.stage = GameState.AUTOMATED
		state.solved = true
		state.workshop_unlocked = true
		state.radio_solved = true
		for room in ["kitchen", "workshop"]:
			state.assign_echo(room)
			state.advance(state.balance.letter_delay_ms)
		_game.state = state
		_game.options.large = true
		_game.set_language(locale)
		await _viewport.get_tree().process_frame
		await _tap("Journal")
		if not await _competing_letters(first):
			printerr(first, " ", locale, " ", state.snapshot())
			return false
		var nina_read := first == "NinaLetter"
		await _tap("JournalIndex" if nina_read else "Journal")
		var point := _button("NinaLetter").get_global_rect().get_center()
		var swipe := Vector2(24, 0)
		_touch(point, true)
		_drag(point + swipe, swipe)
		_touch(point + swipe, false)
		if state.letter_read != nina_read or not _button("SemyonLetter").is_visible_in_tree():
			return false
		await _tap("SemyonLetter")
		if not state.radio_letter_read or _label("LetterBody") != tr("journal.radio_letter"):
			return false
		await _tap("JournalBack")
		if not _button("Journal").is_visible_in_tree() or state.letter_read != nina_read:
			return false
	return true


func _competing_letters(first: String) -> bool:
	var state := _game.state
	if not state.letter or not state.radio_letter or state.letter_read or state.radio_letter_read:
		return false
	var held := _button(first).get_global_rect().get_center()
	var letter := _button("SemyonLetter")
	var second := letter.get_global_rect().get_center()
	_touch(held, true)
	_touch(second, true, false, 1)
	_touch(second, false, false, 1)
	if state.letter_read or state.radio_letter_read or not letter.is_visible_in_tree():
		return false
	_touch(held, false)
	await _viewport.get_tree().process_frame
	if state.radio_letter_read:
		return false
	if first == "JournalBack":
		return not state.letter_read and _button("Journal").is_visible_in_tree()
	return (
		state.letter_read
		and _button("JournalIndex").is_visible_in_tree()
		and _label("LetterBody") == tr("game.letter_line")
	)


func _during_reply() -> bool:
	var state := _game.state
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language("ru")
	state.stage = 3
	state.solved = true
	state.workshop_unlocked = true
	state.assign_echo("kitchen")
	_game.enter("workshop")
	_game.advance(899000)
	await _game.get_tree().process_frame
	await _tap("Reply")
	await _tap("Knock")
	var request := _label("Line")
	_game.advance(1000)
	if (
		_label("Line") != request
		or not state.letter
		or state.letter_read
		or not _button("Journal").text.contains("Нины")
	):
		return false
	var earned := state.fear
	await _tap("Journal")
	if not state.letter_read or _label("LetterBody") != _game.tr("game.letter_line"):
		return false
	await _language("English")
	if _label("LetterBody") != _game.tr("game.letter_line") or state.fear != earned:
		return false
	await _tap("JournalBack")
	if state.semyon.draft != PackedStringArray(["knock"]) or not state.answering:
		return false
	await _tap("Radio")
	await _tap("Send")
	if not state.radio_solved or state.echo != "kitchen":
		return false
	return await _reverse()


func _reverse() -> bool:
	var state := _game.state
	state.assign_echo("workshop")
	_game.enter("kitchen")
	_game.advance(899000)
	await _game.get_tree().process_frame
	await _tap("Reply")
	await _tap("Light")
	_game.advance(1000)
	if state.radio_letter_read or not _button("Journal").text.contains("Semyon"):
		return false
	await _tap("Journal")
	await _language("Russian")
	await _tap("JournalBack")
	if not state.radio_letter_read or state.nina.draft != PackedStringArray(["light"]):
		return false
	await _tap("Knock")
	await _tap("Send")
	var before := state.snapshot()
	await _tap("Journal")
	await _tap("NinaLetter")
	var ok := _label("LetterBody") == _game.tr("game.letter_line")
	await _tap("JournalBack")
	await _tap("Journal")
	await _tap("SemyonLetter")
	ok = ok and _label("LetterBody").contains("деда") and state.snapshot() == before
	_game.advance(5000)
	await _tap("JournalBack")
	return ok and state.fear == float(before.fear) + 5 and not state.answering


func test_unread_mail_draft_and_offline_summary_on_disk(tree: SceneTree) -> bool:
	var path := "user://mail_%d" % Time.get_ticks_usec()
	var original := TranslationServer.get_locale()
	var view := SubViewport.new()
	view.size = Vector2i(320, 640)
	tree.root.add_child(view)
	_viewport = view
	var result := await _restart(path)
	view.free()
	TranslationServer.set_locale(original)
	for ext in [".json", ".json.bak", ".cfg"]:
		if FileAccess.file_exists(path + ext):
			DirAccess.remove_absolute(path + ext)
	return result


func _load(path: String, now: int) -> void:
	_game = MAIN.instantiate()
	_game.time_source = func() -> int: return now
	_game.profile = path
	_viewport.add_child(_game)
	_game.set_process(false)
	await _game.get_tree().process_frame


func _restart(path: String) -> bool:
	await _load(path, 10000)
	_game.set_language("ru")
	var state := _game.state
	state.stage = 3
	state.solved = true
	state.workshop_unlocked = true
	state.echo = "kitchen"
	_game.enter("workshop")
	_game.advance(899000)
	_game.answer(true)
	await _game.get_tree().process_frame
	await _tap("Knock")
	_game.free()
	await _load(path, 11000)
	state = _game.state
	if (
		not state.letter
		or state.letter_read
		or not state.answering
		or state.semyon.draft != PackedStringArray(["knock"])
	):
		return false
	_game.free()
	await _load(path, 11000)
	if _game.state.letter_read or _game.state.fear != 1350:
		return false
	await _tap("Journal")
	await _language("English")
	await _tap("JournalBack")
	_game.free()
	await _load(path, 11000)
	if not _game.state.letter_read or _game.state.fear != 1350 or _game.options.language != "en":
		return false
	await _tap("Radio")
	await _tap("Send")
	return _game.state.radio_solved and not _game.state.answering


func test_resume_once_and_translate_without_recredit(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _resume)


func _resume() -> bool:
	var state := _game.state
	state.stage = 3
	state.solved = true
	state.spoon = true
	state.workshop_unlocked = true
	state.radio = true
	state.radio_solved = true
	state.echo = "workshop"
	_game.refresh()
	_game.time_source = func() -> int: return 100000
	_game.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	_game.time_source = func() -> int: return 36100000
	_game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	var notice := _game.find_child("ReturnNotice", true, false) as Label
	if not state.radio_letter or notice.visible or state.fear != 259200:
		return false
	_game.advance(800)
	await _language("Russian")
	var translated := (
		notice.visible and notice.text.contains("259200") and notice.text.contains("Дом")
	)
	await _language("English")
	_game.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	return translated and notice.text.contains("house") and state.fear == 259207.2


func test_capped_offline_intervals_on_disk(_tree: SceneTree) -> bool:
	var times: Array[int] = [-1000, 0, 120000, 900000, 28800000, 36000000]
	for ms in times:
		var state := GameState.new()
		state.stage = 3
		state.solved = true
		state.spoon = true
		state.workshop_unlocked = true
		state.radio_solved = true
		state.radio = true
		state.assign_echo("workshop")
		var slot := "user://absence_%s_%s.json" % [Time.get_ticks_usec(), ms]
		var save := SaveGame.new(slot)
		var expected := clampi(ms, 0, 28800000) * 9.0 / 1000
		var ok := save.save(state, 10000) and save.load_into(state, 10000 + ms)
		ok = ok and save.offline_gain == expected and state.fear == expected
		ok = ok and state.radio_letter == (ms >= 900000) and not state.letter
		ok = (
			ok
			and save.load_into(state, 10000 + ms)
			and save.offline_gain == 0
			and state.fear == expected
		)
		for file in [slot, slot + ".bak"]:
			if FileAccess.file_exists(file):
				DirAccess.remove_absolute(file)
		if not ok:
			printerr("Incorrect interval ", ms)
			return false
	return true


func test_new_letter_does_not_take_over_journal_press(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _delivery_during_press)


func _delivery_during_press() -> bool:
	var state := _game.state
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.assign_echo("kitchen")
	_game.advance(state.balance.letter_delay_ms - 1)
	_game.refresh()
	await _game.get_tree().process_frame
	var journal := _button("Journal") as MailButton
	var point := journal.get_global_rect().get_center()
	_touch(point, true)
	if not journal.is_held():
		return false
	_game.advance(1)
	_touch(point, false)
	await _game.get_tree().process_frame
	if not state.letter or state.letter_read or not journal.is_visible_in_tree():
		return false
	await _tap("Journal")
	return state.letter_read and _label("LetterBody") == _game.tr("game.letter_line")
