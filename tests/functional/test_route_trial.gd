extends "res://tests/playtests/route_case.gd"


func test_visit_each_address_without_automation(tree: SceneTree) -> bool:
	return await each_size(tree, _manual_routes)


func test_ticket_cancel_second_finger_language_and_focus(tree: SceneTree) -> bool:
	return await each_size(tree, _guard)


func test_suspended_trial_reloads_separately_and_resets(tree: SceneTree) -> bool:
	return await each_size(tree, _relaunch)


func _manual_routes() -> bool:
	for variant in [false, true]:
		for send in [false, true]:
			await launch(variant)
			if not fits() or button("AfterDelivery").is_visible_in_tree() != variant:
				return false
			var state := trial.model.state
			if variant:
				await tap("AfterDelivery")
				if not trial.model.pending or state.echo != "workshop":
					return false
				if not send:
					await tap("AfterDelivery")
			if send:
				await tap("Assign")
			if trial.model.pending or state.fear != 0:
				return false
			if not await _return_after_minute(send):
				return false
	return true


func _return_after_minute(send: bool) -> bool:
	await tap("Done")
	if not fits() or not button("Resume").is_visible_in_tree():
		return false
	now += 60000
	await tap("Resume")
	if (
		not fits()
		or trial.model.state.fear != (690 if send else 660)
		or not _envelopes(send, not send)
	):
		return false
	await tap("NinaLetter" if send else "SemyonLetter")
	return _letter(send) and fits()


func test_no_room_overflow_after_long_absence(tree: SceneTree) -> bool:
	return await each_size(tree, _long_absence)


func _long_absence() -> bool:
	await launch(true)
	await tap("AfterDelivery")
	await tap("Done")
	now += 28799733
	await tap("Resume")
	return fits() and trial.model.state.fear == 331186.9295 and _envelopes(true, true)


func _guard() -> bool:
	await launch(true)
	for pair in [
		["Language", "AfterDelivery"],
		["AfterDelivery", "Language"],
		["Assign", "AfterDelivery"],
		["AfterDelivery", "AfterDelivery"]
	]:
		touch(pair[0], true)
		touch(pair[1], true, 1)
		touch(pair[1], false, 1)
		touch(pair[0], false)
		await settle()
		if (
			trial.model.pending
			or trial.model.state.echo != "workshop"
			or trial.model.language != language
		):
			return false
	touch("AfterDelivery", true)
	touch("AfterDelivery", false, 0, true)
	await tap("Language")
	if trial.model.pending or trial.model.language == language:
		return false
	await tap("AfterDelivery")
	await tap("Language")
	if trial.model.language != language or not _pending() or not fits():
		return false
	touch("Assign", true)
	trial.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	trial.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	now += 19000
	trial.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	trial.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	touch("Assign", false)
	await settle()
	if (
		not _pending()
		or trial.model.state.fear != 209
		or not trial._shelf._detail.text.contains(trial.tr("route.left") % 1)
	):
		return false
	await tap("AfterDelivery")
	await tap("Done")
	now += 41000
	await tap("Resume")
	return trial.model.state.fear == 660 and _envelopes(false, true)


func _relaunch() -> bool:
	await launch(true, true)
	if trial.model.language != language:
		await tap("Language")
	await tap("AfterDelivery")
	await tap("Done")
	now += 19000
	await launch(false, true)
	if (
		trial.model.state.fear != 0
		or trial.model.pending
		or button("AfterDelivery").is_visible_in_tree()
	):
		return false
	await launch(true, true)
	if not _pending() or trial.model.state.fear != 209 or trial.model.language != language:
		return false
	for step in [
		[1000, 220.0, false],
		[29000, 553.5, false],
		[1000, 565.0, true],
		[10000, 680.0, true],
		[0, 680.0, true]
	]:
		trial.free()
		now += step[0]
		await launch(true, true)
		var state := trial.model.state
		if (
			state.echo != "kitchen"
			or trial.model.pending
			or button("AfterDelivery").is_visible_in_tree()
			or state.fear != step[1]
			or not _envelopes(step[2], true)
			or not fits()
			or not trial._balance.text.contains(GameText.number(step[1]))
		):
			printerr("Trial load failed at ", step, " actual ", state.fear)
			return false
	return await _read_and_reset()


func _read_and_reset() -> bool:
	var nina_first := language == "ru"
	for nina: bool in [nina_first, not nina_first]:
		await tap("NinaLetter" if nina else "SemyonLetter")
		if not _letter(nina):
			return false
		await tap("Language")
		if not _letter(nina) or not fits():
			return false
		await tap("JournalBack")
		await launch(true, true)
		var state := trial.model.state
		if (
			not _envelopes(true, true)
			or state.letter_read != (nina_first or nina)
			or state.radio_letter_read != (not nina_first or not nina)
		):
			return false
	await tap("Done")
	await tap("NewTrial")
	if not fits():
		return false
	await tap("CancelReset")
	await tap("Resume")
	if trial.model.state.fear != 680 or not trial.model.state.radio_letter_read:
		return false
	await tap("Done")
	await tap("NewTrial")
	await tap("Reset")
	await launch(true, true)
	return (
		fits()
		and trial.model.state.fear == 0
		and not trial.model.pending
		and _envelopes(false, false)
	)


func _pending() -> bool:
	return (
		trial.model.pending
		and trial.model.state.echo == "workshop"
		and button("AfterDelivery").text == trial.tr("route.cancel")
		and trial._shelf._goal.text == trial.tr("route.now.workshop")
	)


func _envelopes(nina: bool, semyon: bool) -> bool:
	var state := trial.model.state
	return (
		trial._shelf._goal.text == trial.tr("route.now." + state.echo)
		and button("NinaLetter").is_visible_in_tree() == nina
		and button("SemyonLetter").is_visible_in_tree() == semyon
		and state.letter == nina
		and state.radio_letter == semyon
	)


func _letter(nina: bool) -> bool:
	return (
		trial._journal.is_visible_in_tree()
		and trial._journal._body.is_visible_in_tree()
		and (
			trial._journal._body.text
			== trial.tr("game.letter_line" if nina else "journal.radio_letter")
		)
		and not trial._shelf.is_visible_in_tree()
	)
