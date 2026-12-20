extends "res://tests/functional/episode_case.gd"


func test_store_lamp_to_both_free_requests(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _both_rooms)


func test_reply_and_purchase_are_exclusive(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _two_fingers)


func _start(language: String, fear: int) -> void:
	_game.state = GameState.new()
	_game.state.add_fear(fear)
	_game.options.large = true
	_game.options.reduced = true
	_game.set_language(language)
	await _game.get_tree().process_frame
	await _tap("Shop")


func _offered() -> bool:
	var reply := _button("ShopReply")
	var rect := reply.get_global_rect()
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	for id in ["GoodsTab", "EchoTab", "IncomeTab", "StoreLamp", "StoreRadio"]:
		var other := _button(id)
		if other.is_visible_in_tree() and rect.grow(8).intersects(other.get_global_rect()):
			printerr("ShopReply too close to ", id, " at ", rect)
			return false
	return (
		reply.is_visible_in_tree()
		and not reply.disabled
		and bounds.encloses(rect)
		and rect.size.x >= 48
		and rect.size.y >= 48
	)


func _both_rooms() -> bool:
	for language in ["ru", "en"]:
		await _start(language, 12)
		if _button("ShopReply").is_visible_in_tree():
			return false
		await _tap("EchoTab")
		if _button("ShopReply").is_visible_in_tree():
			return false
		await _tap("GoodsTab")
		await _tap("StoreLamp")
		if _game.state.fear != 0 or _game.state.income() != 1 or not _offered():
			return false
		if not await _kitchen_request():
			return false
		if not await _workshop_request():
			return false
	return true


func _kitchen_request() -> bool:
	var state := _game.state
	var point := _button("ShopReply").get_global_rect().get_center()
	_touch(point, true)
	_drag(point + Vector2.UP * 20, Vector2.UP * 20)
	_touch(point, false)
	_touch(point, true)
	_touch(point, false, true)
	if not _offered() or state.answering:
		return false
	await _tap("ShopReply")
	if not _empty_slots() or not state.nina.draft.is_empty() or not state.answering:
		return false
	for action in ["Light", "Leave", "Shop", "IncomeTab"]:
		await _tap(action)
	if _button("ShopReply").is_visible_in_tree():
		return false
	await _tap("EchoTab")
	if (
		not _offered()
		or _button("Assign").is_visible_in_tree()
		or not _label("EchoProgress").contains(
			"Нине" if TranslationServer.get_locale() == "ru" else "Nina"
		)
		or _button("ShopReply").text != _game.tr("shop.resume")
	):
		return false
	await _tap("ShopReply")
	if state.nina.draft != PackedStringArray(["light"]) or not _button("Send").disabled:
		return false
	for action in ["Knock", "Send", "Shop"]:
		await _tap(action)
	var forecast := (
		not _button("ShopReply").is_visible_in_tree() and _label("ShopGoal").contains("II")
	)
	await _tap("EchoTab")
	return (
		forecast
		and state.solved
		and state.echo.is_empty()
		and state.fear == 0
		and not state.spoon
		and not state.bulb
		and _button("Assign").is_visible_in_tree()
		and not _button("ShopReply").is_visible_in_tree()
	)


func _workshop_request() -> bool:
	await _tap("Done")
	var kitchen := _game.state.snapshot()
	for balance in [0, 159, 160]:
		if not _game.state.restore(kitchen):
			return false
		_game.enter("kitchen")
		_game.advance((120 + balance) * 1000)
		await _game.get_tree().process_frame
		for action in ["House", "Unlock", "Shop"]:
			await _tap(action)
		if not await _free_request(balance):
			printerr("Workshop request at ", balance, " in ", TranslationServer.get_locale())
			return false
	return true


func _free_request(balance: int) -> bool:
	var state := _game.state
	if state.room != "workshop" or state.fear != balance or not _radio_actions(false):
		return false
	if not await _start_reply(balance):
		return false
	for action in ["Knock", "Leave", "Shop"]:
		await _tap(action)
	if state.fear != balance or state.radio or not _radio_actions(true):
		return false
	await _tap("EchoTab")
	if not _offered() or not _label("EchoProgress").contains(_game.tr("game.semyon")):
		return false
	if balance != 0:
		await _tap("GoodsTab")
	await _tap("ShopReply")
	if not state.answering or state.semyon.draft != PackedStringArray(["knock"]):
		return false
	for action in ["Radio", "Send", "Shop"]:
		await _tap(action)
	var complete := (
		state.radio_solved
		and not state.radio
		and state.fear == balance
		and state.echo.is_empty()
		and not _button("ShopReply").is_visible_in_tree()
	)
	await _tap("EchoTab")
	complete = (
		complete
		and not _button("ShopReply").is_visible_in_tree()
		and _button("Assign").is_visible_in_tree()
	)
	await _tap("Done")
	return complete


func _radio_actions(resume: bool) -> bool:
	var reply := _button("ShopReply")
	var offer := _button("StoreRadio") as ShopOffer
	var name := "Автоповтор" if TranslationServer.get_locale() == "ru" else "Auto-repeat"
	var action := _game.tr("shop.resume" if resume else "radio.reply_free")
	var price := _game.tr("game.fear") + " 160"
	return (
		_offered()
		and reply.text == action
		and reply.accessibility_name == _game.tr("shop.tune") % action
		and not reply.accessibility_name.contains("160")
		and offer.is_visible_in_tree()
		and offer.disabled == (_game.state.fear < 160)
		and offer._title == name
		and offer._price == "160"
		and offer._rate == GameText.rate(4)
		and offer.accessibility_name.contains(name)
		and offer.accessibility_name.contains(price)
		and offer.accessibility_name.contains(offer._rate)
		and not offer.accessibility_name.contains(action)
		and _button("Done").accessibility_name == _game.tr("game.close")
	)


func _start_reply(balance: int) -> bool:
	var state := _game.state
	var before := state.snapshot()
	if balance < 160:
		await _tap("StoreRadio")
	else:
		var reply := _button("ShopReply") as ActionButton
		var first := reply.get_global_rect().get_center()
		var price := _button("StoreRadio").get_global_rect().get_center()
		_touch(first, true)
		if not reply.is_held():
			printerr("ShopReply missed initial touch at ", first)
			return false
		_drag(price, price - first)
		if reply.is_held():
			printerr("ShopReply still active after dragging to ", price)
			return false
		_second_tap("StoreRadio")
		_touch(price, false)
		await _game.get_tree().process_frame
		if state.snapshot() != before:
			printerr(
				"Drag ShopReply → StoreRadio, second finger on price: fear ",
				balance,
				" → ",
				state.fear,
				", radio=",
				state.radio,
				", answering=",
				state.answering
			)
			return false
	if state.snapshot() != before or not _offered():
		return false
	var point := _button("ShopReply").get_global_rect().get_center()
	_touch(point, true)
	_second_tap("StoreRadio")
	_touch(point, false)
	await _game.get_tree().process_frame
	return (
		state.answering
		and _empty_slots()
		and state.semyon.draft.is_empty()
		and state.fear == balance
		and not state.radio
	)


func _two_fingers() -> bool:
	for language in ["ru", "en"]:
		await _start(language, 108)
		await _tap("StoreLamp")
		var state := _game.state
		var point := _button("Spoon").get_global_rect().get_center()
		var before := _button("Spoon").get_global_rect()
		_touch(point, true)
		await _game.get_tree().process_frame
		if (
			_button("Spoon").get_global_rect() != before
			or _label("ShopGoal") != _game.tr("shop.left") % 60
		):
			return false
		_second_tap("ShopReply")
		if state.answering or state.fear != 96 or _button("ShopReply").is_visible_in_tree():
			return false
		_touch(point, false)
		await _game.get_tree().process_frame
		if not state.spoon or state.fear != 60 or _button("Bulb").disabled:
			return false
		point = _button("ShopReply").get_global_rect().get_center()
		_touch(point, true)
		_second_tap("Bulb")
		if state.answering or state.bulb or state.fear != 60:
			return false
		_touch(point, false)
		await _game.get_tree().process_frame
		if not state.answering or not _empty_slots() or state.bulb or state.fear != 60:
			return false
		await _tap("Leave")
	return true


func _second_tap(id: String) -> void:
	var point := _button(id).get_global_rect().get_center()
	_touch(point, true, false, 1)
	_touch(point, false, false, 1)


func test_shop_hold_blocks_scene_shortcuts(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _scene_contacts)


func _scene_contacts() -> bool:
	await _start("ru", 108)
	await _tap("StoreLamp")
	if not await _exclusive("Spoon", "PipeMarks"):
		return false
	var state := _game.state
	state.solved = true
	state.add_fear(184)
	if not state.buy("workshop"):
		return false
	_game.enter("workshop")
	await _game.get_tree().process_frame
	await _tap("Shop")
	return await _exclusive("StoreRadio", "Receiver")


func _exclusive(product: String, contact: String) -> bool:
	var state := _game.state
	if not _button(product).is_visible_in_tree() or not _button(contact).is_visible_in_tree():
		return false
	var initial := state.fear
	var price := _button(product).get_global_rect().get_center()
	var sign_pos := _button(contact).get_global_rect().get_center()
	_touch(price, true)
	_second_tap(contact)
	if state.answering or state.fear != initial:
		printerr(contact, " interrupted shop preview")
		return false
	_touch(price, false, true)
	await _game.get_tree().process_frame
	_touch(sign_pos, true)
	_second_tap(product)
	_touch(sign_pos, false)
	await _game.get_tree().process_frame
	if state.fear != initial or not state.answering:
		printerr(product, " interrupted room contact")
		return false
	await _tap("Leave")
	return true


func test_echo_and_pipe_respect_first_touch(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _echo_and_pipe)


func _echo_and_pipe() -> bool:
	await _start("en", 48)
	for id in ["StoreLamp", "Spoon", "ShopReply", "Light", "Knock", "Send", "Shift"]:
		await _tap(id)
	var state := _game.state
	var sign_pos := _button("PipeMarks").get_global_rect().get_center()
	var assign_pos := _button("Assign").get_global_rect().get_center()
	if not _button("PipeMarks").is_visible_in_tree() or not _button("Assign").is_visible_in_tree():
		return false
	_touch(assign_pos, true)
	_touch(sign_pos, true, false, 1)
	_touch(assign_pos, false)
	_touch(sign_pos, false, false, 1)
	if state.echo != "kitchen" or state.answering:
		return false
	_touch(sign_pos, true)
	_second_tap("Assign")
	_touch(sign_pos, false)
	return state.answering and state.echo == "kitchen"


func test_echo_tab_hold_blocks_spoon_purchase(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _echo_tab_hold)


func _echo_tab_hold() -> bool:
	for language in ["ru", "en"]:
		await _start(language, 48)
		await _tap("StoreLamp")
		var state := _game.state
		var spoon := _button("Spoon")
		var progress := _game.find_child("EchoProgress", true, false) as Label
		if state.fear != 36 or spoon.disabled or not spoon.is_visible_in_tree():
			return false
		var tab := _button("EchoTab").get_global_rect().get_center()
		_touch(tab, true)
		_second_tap("Spoon")
		var unchanged := state.fear == 36 and not state.spoon and not progress.is_visible_in_tree()
		_touch(tab, false)
		await _game.get_tree().process_frame
		if not unchanged or state.fear != 36 or state.spoon or not progress.is_visible_in_tree():
			printerr("EchoTab interrupted by Spoon in ", language, ": ", state.snapshot())
			return false
		await _tap("GoodsTab")
		if not spoon.is_visible_in_tree() or spoon.disabled:
			return false
		await _tap("Spoon")
		if not state.spoon or state.fear != 0 or state.income() != 3:
			return false
		_game.advance(12000)
		await _tap("Spoon")
		if not spoon.disabled or state.fear != 36 or state.income() != 3:
			return false
		await _tap("Done")
	return true
