extends "res://tests/functional/episode_case.gd"

const REELS := ["ReelKitchen", "HearKitchen", "ReelWorkshop", "HearWorkshop", "CloseReels"]
const SHOP := ["Done", "GoodsTab", "EchoTab", "IncomeTab", "StoreLamp", "Spoon", "Bulb"]


func test_wallet_at_reel_price_and_one_million(tree: SceneTree) -> bool:
	var muted := AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var passed := await _at_all_sizes(tree, _wallet, true)
	AudioServer.set_bus_mute(0, muted)
	return passed


func _wallet() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.large = true
	_game.options.reduced = true
	var passed := true
	for language in ["ru", "en"]:
		_start(language)
		await _settle()
		passed = await _reels(language) and passed
		passed = await _shop(language) and passed
		passed = await _two_letters(language) and passed
	return passed


func _start(language: String) -> void:
	var state := GameState.new()
	_game.state = state
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	state.radio = true
	state.spoon = true
	state.bulb = true
	state.assign_echo("workshop")
	for i in 4:
		state.reels.install("kitchen")
		state.reels.install("workshop")
	state.add_fear(35999)
	_game.set_language(language)


func _reels(language: String) -> bool:
	await _tap("Reels")
	await _settle()
	var before := _layout(REELS)
	var passed := await Snapshot.check(_viewport, "wallet_short_" + language, true)
	var offer := _button("ReelKitchen")
	passed = _balance(35999) and offer.disabled and passed
	_game.state.add_fear(1)
	_game.refresh()
	await _settle()
	passed = await Snapshot.check(_viewport, "wallet_ready_" + language, true) and passed
	passed = _balance(36000) and not offer.disabled and passed
	if before.is_empty() or before != _layout(REELS):
		printerr("Wallet or reel buttons moved at 36000 in ", language, " ", _viewport.size)
		passed = false
	await _tap("ReelKitchen")
	await _settle()
	passed = _balance(0) and _game.state.reels.level("kitchen") == 5 and passed
	await _tap("CloseReels")
	return passed


func _shop(language: String) -> bool:
	_game.state.fear = 999999
	_game.refresh()
	await _settle()
	await _tap("Shop")
	await _settle()
	var before := _layout(SHOP)
	var passed := _balance(999999)
	_game.state.add_fear(1)
	_game.refresh()
	await _settle()
	passed = await Snapshot.check(_viewport, "wallet_shop_" + language, true) and passed
	if before.is_empty() or before != _layout(SHOP):
		printerr("Wallet or shop buttons moved at 1000000 in ", language, " ", _viewport.size)
		passed = false
	passed = _balance(1000000) and passed
	await _tap("Done")
	return passed


func _two_letters(language: String) -> bool:
	var state := _game.state
	state.reels.install("workshop")
	state.advance(state.balance.letter_delay_ms)
	state.assign_echo("kitchen")
	state.advance(state.balance.letter_delay_ms)
	state.fear = 1000000000
	_game.refresh()
	await _settle()
	if not state.letter or not state.radio_letter or state.income() != 166.5:
		return false
	var passed := await Snapshot.check(_viewport, "wallet_letters_" + language, true)
	var before := _layout([])
	await _tap("Settings")
	if not _button("Back").is_visible_in_tree():
		return false
	await _tap("Back")
	await _settle()
	return passed and not before.is_empty() and before == _layout([]) and _balance(1000000000)


func _settle() -> void:
	for i in 3:
		await _viewport.get_tree().process_frame


func _balance(expected: int) -> bool:
	var wallet := _game.get_node("Game/Header/Balance") as RoomHeader
	var spoken := _game.tr("game.fear") + " " + str(expected)
	if (
		_game.state.fear != expected
		or wallet.points != expected
		or wallet.accessibility_name != spoken
	):
		printerr("Wallet mismatch ", spoken, " / ", wallet.points, " / ", wallet.accessibility_name)
		return false
	return true


func _layout(ids: Array) -> Array[Rect2]:
	var bounds := Rect2(Vector2.ZERO, Vector2(_viewport.size))
	var areas: Array[Rect2] = []
	if _game.size != bounds.size:
		printerr("Wallet overflow ", _game.size, " / ", bounds.size)
		return []
	for id in ["Balance", "Rate", "Journal", "Settings"] + ids:
		var item := _game.find_child(id, true, false) as Control
		var rect := item.get_global_rect()
		if (
			not item.is_visible_in_tree()
			or not bounds.encloses(rect)
			or (item is Button and (rect.size.x < 48 or rect.size.y < 48))
		):
			printerr("Inaccessible wallet control ", id, " ", rect)
			return []
		for other in areas:
			if rect.grow(8).intersects(other):
				printerr("Insufficient gap around ", id, " ", rect, " near ", other)
				return []
		areas.append(rect)
	return areas
