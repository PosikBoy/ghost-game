extends "res://tests/playtests/second_case.gd"


func test_second_offer_and_both_routes(tree: SceneTree) -> bool:
	return await each_size(tree, _compare)


func _compare() -> bool:
	await launch(false)
	if not await _shelf_frame("a", false):
		return false
	var original := _viewport.get_texture().get_image()
	var before := _game.state.snapshot()
	var area := _hint().get_global_rect()
	await launch(true)
	if not await _shelf_frame("b", false) or _game.state.snapshot() != before:
		return false
	if area != _hint().get_global_rect() or not _only_hint_changed(original):
		return false
	var drawing := _hint().get_node("SecondArt") as Control
	var center := drawing.get_global_rect().get_center()
	_touch(center, true)
	_touch(center, false)
	await settle()
	if before != _game.state.snapshot() or not _game._night.active():
		printerr("R50 the illustration changed the shelf or balance")
		return false
	return await _workshop_route() and await _cup_route()


func _hint() -> Control:
	return _game.find_child("SecondHint", true, false) as Control


func _only_hint_changed(original: Image) -> bool:
	var variant := _viewport.get_texture().get_image()
	if Snapshot.matches(original, variant):
		printerr("R50 missing next offer in B")
		return false
	var box := Rect2i(_hint().get_global_rect())
	variant.blit_rect(original, box, box.position)
	if not Snapshot.matches(original, variant):
		printerr("R50 changed pixels outside SecondHint at ", size)
		return false
	return true


func _workshop_route() -> bool:
	await tap("ReelWorkshop")
	if not await _shelf_frame("offer", true):
		return false
	await tap("CloseReels")
	if not await _room_frame("needle", "workshop", 4440, 22.5):
		return false
	trial.advance(500)
	await tap("SecondShelf")
	if not _shelf_fits(true):
		return false
	await tap("ReelWorkshop")
	if _game.state.reels.level("workshop") != 2 or _game.state.reels.level("kitchen") != 2:
		return false
	await tap("CloseReels")
	return await _room_frame("drivers", "workshop", 3000, 26.5)


func _cup_route() -> bool:
	await launch(false)
	await tap("ReelKitchen")
	if (
		_game.state.reels.level("kitchen") != 3
		or _game.state.reels.level("workshop") != 0
		or _hint().is_visible_in_tree()
	):
		return false
	await tap("CloseReels")
	return await _room_frame("cup", "kitchen", 0, 32.5)


func _shelf_frame(key: String, bought: bool) -> bool:
	await settle()
	if not _shelf_fits(bought):
		printerr("R50 invalid shelf ", key, " ", language, " ", size)
		return false
	return await Snapshot.check(_viewport, "r50_%s_%s" % [key, language], true)


func _shelf_fits(bought: bool) -> bool:
	var state := _game.state
	var ids := ["ReelKitchen", "ReelWorkshop", "CloseReels", "HearKitchen", "Settings"]
	if bought:
		ids.append("HearWorkshop")
	return (
		_game._night.active()
		and not _button("Journal").is_visible_in_tree()
		and _game.get_node("Game/Header/Balance").is_visible_in_tree()
		and _game.get_node("Game/Header/Rate").is_visible_in_tree()
		and state.echo == "kitchen"
		and state.fear == (4440 if bought else 4800)
		and state.income() == (22.5 if bought else 20.5)
		and state.reels.level("kitchen") == 2
		and state.reels.level("workshop") == int(bought)
		and _label("ReelTitle").contains(GameText.rate(state.income()))
		and _button("HearWorkshop").is_visible_in_tree() == bought
		and _targets_fit(ids)
		and _offer("kitchen", 4800, 34.5 if bought else 32.5)
		and _offer("workshop", 1440 if bought else 360, 26.5 if bought else 22.5)
		and _hint_fits(bought)
	)


func _offer(room: String, price: int, future: float) -> bool:
	var button := _button("Reel" + room.capitalize())
	for id in ["Room", "Item", "Price", "Forecast"]:
		var label := button.get_node(id) as Label
		if not _label_fits(label, button.get_global_rect()):
			return false
	var state := _game.state
	var name_key := "reel.%s.%d" % [room, state.reels.level(room) + 1]
	var rates := GameText.rate(state.income()) + " → " + GameText.rate(future)
	return (
		button.disabled == (state.fear < price)
		and button.get_node("Item").text == _game.tr(name_key)
		and button.get_node("Price").text == str(price)
		and button.get_node("Forecast").text.replace("\n", " ") == rates
	)


func _hint_fits(bought: bool) -> bool:
	var hint := _hint()
	if bought:
		return not hint.is_visible_in_tree()
	var box := hint.get_global_rect()
	if not hint.is_visible_in_tree() or not Rect2(Vector2.ZERO, Vector2(size)).encloses(box):
		return false
	var art := hint.get_node_or_null("SecondArt") as Control
	var label := hint.get_node_or_null("SecondText") as Label
	if not trial.show_next:
		return (
			(not art or not art.is_visible_in_tree())
			and (not label or not label.is_visible_in_tree() or label.text.is_empty())
		)
	if not art or not label or _game.tr("second.next") == "second.next":
		return false
	var drawing := art.get_global_rect()
	return (
		art.is_visible_in_tree()
		and drawing.has_area()
		and box.encloses(drawing)
		and not drawing.intersects(label.get_global_rect())
		and _label_fits(label, box)
		and label.tr(label.text).replace("\n", " ") == _game.tr("second.next").replace("\n", " ")
	)


func _label_fits(label: Label, box: Rect2) -> bool:
	var pt := label.get_theme_font_size("font_size")
	var font := label.get_theme_font("font")
	var text := label.tr(label.text)
	if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
		text = text.replace(" ", "\n")
	var extent := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt)
	if (
		not label.is_visible_in_tree()
		or text.is_empty()
		or not box.encloses(label.get_global_rect())
		or extent.x > label.size.x
		or label.get_visible_line_count() < label.get_line_count()
	):
		printerr("R50 unreadable ", label.name, " ", label.text, " ", label.get_global_rect())
		return false
	return true


func _room_frame(key: String, room: String, balance: int, rate: float) -> bool:
	await settle()
	var state := _game.state
	var ids := ["SecondShelf", "SecondVisit", "Journal"]
	if _button("Settings").is_visible_in_tree():
		ids.append("Settings")
	if (
		_game._night.active()
		or state.room != room
		or not _game._night._deck.art.is_visible_in_tree()
		or state.echo != "kitchen"
		or state.fear != balance
		or state.income() != rate
		or _game.get_node("Game/Header/Balance").is_visible_in_tree()
		or _game.get_node("Game/Header/Rate").is_visible_in_tree()
		or not _targets_fit(ids)
	):
		printerr("R50 invalid room ", key, " ", language, " ", size)
		return false
	if not await Snapshot.check(_viewport, "r50_%s_%s" % [key, language], true):
		return false
	return await _motion(key)


func _motion(key: String) -> bool:
	# Compare the prop itself after the purchase trail has faded.
	var art := _game._night._deck.art
	var kitchen := key == "cup"
	var center := Kitchen.CENTER if kitchen else Workshop.CENTER
	var height := 116.0 if kitchen else 86.0
	var zoom := maxf(1, floorf(minf(art.size.x / 150.0, art.size.y / height) * 4.0) / 4.0)
	var origin := art.global_position + (art.size * 0.5 - center * zoom).floor()
	var areas: Array[Rect2] = [Rect2(70, 79, 23, 11) if kitchen else Rect2(111, 43, 32, 13)]
	if key == "drivers":
		areas.append(Rect2(29, 42, 25, 26))
	trial.advance(3600 - trial._visual_ms % 1200)
	await RenderingServer.frame_post_draw
	var still := _viewport.get_texture().get_image()
	trial.advance(200)
	await RenderingServer.frame_post_draw
	var moved := _viewport.get_texture().get_image()
	for area in areas:
		var region := Rect2i(origin + area.position * zoom, area.size * zoom)
		if Snapshot.matches(still.get_region(region), moved.get_region(region)):
			printerr("R50 stationary prop ", key, " ", region)
			return false
	return true


func _targets_fit(ids: Array) -> bool:
	var bounds := Rect2(Vector2.ZERO, Vector2(size))
	var areas: Array[Rect2] = []
	for id in ids:
		var button := _button(id)
		var area := button.get_global_rect()
		if (
			not button.is_visible_in_tree()
			or (button.disabled and id not in ["ReelKitchen", "ReelWorkshop"])
			or not bounds.encloses(area)
			or area.size.x < 48
			or area.size.y < 48
		):
			printerr("R50 inaccessible target ", id, " ", area)
			return false
		for other in areas:
			if area.grow(8).intersects(other):
				printerr("R50 insufficient gap at ", id, " ", area, " / ", other)
				return false
		areas.append(area)
	return _game.size == bounds.size
