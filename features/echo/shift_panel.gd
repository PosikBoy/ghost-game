class_name ShiftPanel
extends MarginContainer

signal selected(id: String)
signal changed
signal closed
signal reply_requested
signal presented(state: GameState, page: Page)

enum Page { GOODS, ECHO, INCOME }

var preview := ""
var blocked := false
var _page := Page.GOODS
var _state: GameState
var _tabs: Array[ActionButton] = []
var _rows: Dictionary[String, ShopOffer] = {}
var _goods := VBoxContainer.new()
var _info := VBoxContainer.new()
var _breakdown := ShopIncome.new()
var _goal := Label.new()
var _goal_action: ActionButton
var _reply := ShopReply.new()
var _detail := Label.new()
var _stamp := Control.new()
var _first := FirstEcho.new()
var _meter := ProgressBar.new()
var _compare := Label.new()
var _addresses := HBoxContainer.new()
var _echo: ActionButton
var _other: ActionButton
var _heading := Label.new()
var _close: ActionButton
var _count := 0


func _ready() -> void:
	for side in ["top", "left", "right", "bottom"]:
		add_theme_constant_override("margin_" + side, 10)
	var body := VBoxContainer.new()
	add_child(body)
	body.add_theme_constant_override("separation", 8)
	var top := HBoxContainer.new()
	body.add_child(top)
	var mark := Control.new()
	mark.custom_minimum_size.x = 40
	top.add_child(mark)
	mark.draw.connect(func(): ShopIcons.draw(mark, "shop", mark.size / 2))
	_heading.theme_type_variation = "Title"
	_heading.add_theme_font_size_override("font_size", 26)
	ShopTheme.outline(_heading)
	_heading.size_flags_horizontal = SIZE_EXPAND_FILL
	top.add_child(_heading)
	_close = Palette.action(top, "Done", "", closed.emit)
	ShopTheme.icon(_close, "close", ShopTheme.RED)
	var nav := HBoxContainer.new()
	body.add_child(nav)
	for id: String in ["GoodsTab", "EchoTab", "IncomeTab"]:
		var tab := Palette.action(nav, id, "", _switch.bind(_tabs.size()))
		tab.clip_text = true
		_tabs.append(tab)
	_tabs[0].draw.connect(func(): ShopTheme.badge(_tabs[0], _count))
	_goal.name = "ShopGoal"
	_goal.theme_type_variation = "Title"
	_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_goal.custom_minimum_size.y = 28
	_goal.add_theme_color_override("font_color", Color("#fff9d8"))
	_goal.add_theme_stylebox_override("normal", Palette.box(Color("#213e64"), 5))
	body.add_child(_goal)
	body.add_child(_reply)
	_reply.hide()
	_reply.started.connect(_begin_reply)
	_reply.confirmed.connect(_open_reply)
	body.add_child(_goods)
	_goods.add_theme_constant_override("separation", 8)
	for id: String in ["lamp", "spoon", "bulb", "radio"]:
		var item := ShopOffer.new()
		item.name = (
			"StoreLamp" if id == "lamp" else "StoreRadio" if id == "radio" else id.capitalize()
		)
		item.started.connect(_begin.bind(id))
		item.ended.connect(_end.bind(id))
		item.confirmed.connect(selected.emit.bind(id))
		_goods.add_child(item)
		_rows[id] = item
	_rows["radio"].add_child(PanelTouchGuard.new())
	body.add_child(_breakdown)
	_info.hide()
	body.add_child(_info)
	_detail.name = "EchoProgress"
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size.y = 104
	_detail.add_theme_stylebox_override("normal", Palette.box(ShopTheme.STEEL, 9, 5))
	_detail.add_theme_constant_override("line_spacing", 6)
	_stamp.custom_minimum_size.y = 36
	_stamp.draw.connect(func(): ShopIcons.draw(_stamp, "echo", _stamp.size / 2))
	_info.add_theme_constant_override("separation", 8)
	_info.add_child(_stamp)
	_info.add_child(_first)
	_info.add_child(_detail)
	_meter.name = "NoteProgress"
	_meter.custom_minimum_size.y = 10
	_meter.show_percentage = false
	_meter.add_theme_stylebox_override("background", Palette.box(ShopTheme.INK, 5))
	_meter.add_theme_stylebox_override("fill", Palette.box(ShopTheme.GREEN, 5))
	_info.add_child(_meter)
	_compare.name = "EchoComparison"
	_compare.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_compare.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info.add_child(_compare)
	_info.add_child(_addresses)
	_echo = Palette.action(_addresses, "Assign", "", _assign.bind(false))
	_other = Palette.action(_addresses, "AssignOther", "", _assign.bind(true))
	for item: ActionButton in [_echo, _other]:
		item.custom_minimum_size.y = 54
		item.started.connect(_begin_transfer.bind(item))
	for tab in _tabs:
		guard_contact(tab)
	guard_contact(_close)


func _draw() -> void:
	var area := Rect2(Vector2.ZERO, size)
	draw_style_box(Palette.box(ShopTheme.INK, 12), area)
	draw_style_box(Palette.box(Color("#7797c9"), 10), area.grow(-3))
	draw_style_box(Palette.box(Color("#516f9a"), 9), area.grow_individual(-5, -4, -5, -6))
	draw_style_box(Palette.box(Color("#285078"), 8), Rect2(3, 3, size.x - 6, 57))
	draw_rect(Rect2(3, 55, size.x - 6, 6), Color("#285078"))
	draw_rect(Rect2(3, 60, size.x - 6, 2), ShopTheme.INK)


func open(goods: bool) -> void:
	_page = Page.GOODS if goods else Page.ECHO
	show()


func _switch(page: Page) -> void:
	if not preview.is_empty():
		return
	cancel_offer()
	_page = page
	changed.emit()


func guard_contact(button: ActionButton) -> void:
	for item: ActionButton in _rows.values():
		button.exclude_simultaneous_presses_with(item)
	for item: ActionButton in [_reply, _echo, _other]:
		button.exclude_simultaneous_presses_with(item)


func register_goal_action(button: ActionButton) -> void:
	_goal_action = button
	guard_contact(button)
	button.exclude_simultaneous_presses_with(_close)
	for tab in _tabs:
		button.exclude_simultaneous_presses_with(tab)


func busy() -> bool:
	return (
		(_goal_action != null and _goal_action.is_held())
		or not preview.is_empty()
		or _reply.is_held()
		or _echo.is_held()
		or _other.is_held()
	)


func _begin_reply() -> void:
	if blocked or not preview.is_empty():
		_reply.cancel()


func _open_reply() -> void:
	if not _reply.is_visible_in_tree() or blocked or not preview.is_empty():
		return
	hide()
	reply_requested.emit()


func cancel_offer() -> void:
	if _goal_action:
		_goal_action.cancel()
	_reply.cancel()
	_echo.cancel()
	_other.cancel()
	if not preview.is_empty():
		_rows[preview].cancel()


func _begin(id: String) -> void:
	if blocked or busy():
		_rows[id].cancel()
		return
	preview = id
	changed.emit()


func _end(id: String) -> void:
	if preview == id:
		preview = ""
		changed.emit()


func _begin_transfer(item: ActionButton) -> void:
	var other := _other if item == _echo else _echo
	if blocked or other.is_held():
		item.cancel()


func _other_room() -> String:
	return "workshop" if _state.room == "kitchen" else "kitchen"


func _assign(other: bool) -> void:
	var room := _other_room() if other else _state.room
	if _state.assign_echo("" if _state.echo == room else room):
		changed.emit()


func present(state: GameState) -> void:
	_state = state
	_count = ShopForecast.available(state)
	_heading.text = tr("shop.title")
	_close.accessibility_name = tr("game.close")
	var large := get_theme_default_font_size() >= 19
	_tabs[0].size_flags_stretch_ratio = 1.2
	for i in _tabs.size():
		var tab := _tabs[i]
		var key: String = ["shop.goods", "shop.echo", "shop.income"][i]
		tab.text = tr(key)
		var active := i == _page
		ShopTheme.button(tab, ShopTheme.SEA if active else ShopTheme.STEEL, 17 if large else 16)
		if active:
			var style := tab.get_theme_stylebox("normal") as StyleBoxFlat
			style.border_color = Color("#99efff")
		tab.queue_redraw()
	_present_reply(large)
	_goal.text = ShopForecast.goal(state, preview)
	if _page == Page.INCOME:
		_goal.text = tr("shop.sources")
	if _page == Page.ECHO and state.workshop_unlocked and not state.radio_solved:
		_goal.text = tr("shift.total") % GameText.rate(_total(state.room))
	_goal.add_theme_font_size_override("font_size", 18 if large else 16)
	_goods.visible = _page == Page.GOODS
	_info.visible = _page == Page.ECHO
	_breakdown.visible = _page == Page.INCOME
	if _goods.visible:
		_present_goods(large)
	elif _breakdown.visible:
		_breakdown.present(state)
	else:
		_present_info()
	presented.emit(state, _page)


func _present_reply(large: bool) -> void:
	var upstairs := _state.room == "workshop"
	var solved := _state.radio_solved if upstairs else _state.solved
	var invite := not solved and _state.stage == GameState.AUTOMATED and _page != Page.INCOME
	_reply.visible = invite and preview.is_empty()
	_goal.visible = not _reply.visible
	# Keep the prices under the same finger while the balance preview replaces the invitation.
	_goal.custom_minimum_size.y = 48 if invite else 28
	if _reply.visible:
		var rules := _state.semyon if upstairs else _state.nina
		_reply.present(upstairs, large, not rules.draft.is_empty())
	else:
		_reply.cancel()


func _present_goods(large: bool) -> void:
	var money := _state.balance
	var upstairs := _state.room == "workshop"
	var active := _state.stage == GameState.AUTOMATED
	var factor := 1.5 if _state.echo == _state.room else 1.0
	for key in _rows:
		_rows[key].custom_minimum_size.y = 74 if get_viewport_rect().size.y < 700 else 86
		_rows[key].visible = upstairs == (key == "radio")
	if upstairs:
		_rows["radio"].present(
			"radio",
			tr("radio.buy"),
			money.radio_cost,
			money.radio_per_second * factor,
			_state.radio,
			_state.fear,
			large,
			GameText.eta(_state, money.radio_cost)
		)
		return
	_rows["lamp"].present(
		"lamp",
		tr("shop.lamp"),
		_state.lamp_cost(),
		money.lamp_per_second * factor,
		active,
		_state.fear,
		large,
		"%d/%d" % [floori(_state.fear), _state.lamp_cost()]
	)
	var wallet := _state.fear if active else 0.0
	_rows["spoon"].present(
		"spoon",
		tr("shift.spoon"),
		money.spoon_cost,
		money.spoon_per_second * factor,
		_state.spoon,
		wallet,
		large,
		GameText.eta(_state, money.spoon_cost) if active else tr("shop.first")
	)
	_rows["bulb"].present(
		"bulb",
		tr("upgrade.bulb"),
		money.bulb_cost,
		money.bulb_per_second * factor,
		_state.bulb,
		wallet,
		large,
		GameText.eta(_state, money.bulb_cost) if active else tr("shop.first")
	)


func _present_info() -> void:
	var upstairs := _state.room == "workshop"
	var solved := _state.radio_solved if upstairs else _state.solved
	var active := _state.echo == _state.room
	_addresses.visible = solved
	_other.visible = _state.radio_solved
	_first.visible = solved and not upstairs and not _state.radio_solved
	_meter.visible = _first.visible
	_detail.custom_minimum_size.y = 70 if _first.visible else 104
	_stamp.visible = not _state.radio_solved and not _first.visible
	_compare.visible = _state.radio_solved
	if not solved:
		_detail.text = tr("shop.radio_locked" if upstairs else "shop.locked")
		if _state.stage != GameState.AUTOMATED:
			_detail.text = tr("shop.start")
		return
	if _first.visible:
		_present_first(active)
		return
	var status := (
		tr("shift.none") if _state.echo.is_empty() else tr("house.on") % tr("game." + _state.echo)
	)
	_detail.text = status + "\n" + _letter_progress()
	_compare.text = tr("shift.compare")
	var kitchen_button := _other if upstairs else _echo
	if kitchen_button.get_index() != 0:
		_addresses.move_child(kitchen_button, 0)
	_address(_echo, _state.room)
	_address(_other, _other_room())


func countdown_changed(ms: int, previous_fear: float) -> bool:
	if _state.elapsed_ms % 1000 < ms:
		return true
	if _page != Page.ECHO:
		return false
	if _state.echo == "kitchen" and not _state.letter and _state.echo_ms % 1000 < ms:
		return true
	if _state.echo == "workshop" and not _state.radio_letter and _state.radio_ms % 1000 < ms:
		return true
	if (
		not _first.visible
		or _state.workshop_unlocked
		or previous_fear >= _state.balance.workshop_cost
	):
		return false
	var price := _state.balance.workshop_cost
	var total := _total("kitchen")
	return ceili((price - previous_fear) / total) != ceili((price - _state.fear) / total)


func _present_first(active: bool) -> void:
	var total := _total("kitchen")
	_goal.text = FirstEcho.forecast(_state, total)
	_first.present(_state, total, get_theme_default_font_size() >= 19)
	_detail.text = FirstEcho.note(_state)
	_meter.max_value = _state.balance.letter_delay_ms
	_meter.value = _state.echo_ms
	_meter.accessibility_name = _detail.text
	_echo.text = tr("shift.free" if active else "echo.call")
	ShopTheme.button(_echo, ShopTheme.STEEL if active else ShopTheme.SEA)


func _address(item: ActionButton, room: String) -> void:
	var active := _state.echo == room
	var action := tr("shift.place" if _state.echo.is_empty() else "shift.transfer")
	var total := GameText.rate(_total(room))
	if active:
		total = "✓  " + total
		action = tr("shift.free")
	item.text = "%s\n%s\n%s" % [tr("game." + room), total, action]
	ShopTheme.button(
		item, ShopTheme.STEEL if active else ShopTheme.SEA, get_theme_default_font_size()
	)


func _total(room: String) -> float:
	var radio := _state.workshop_base()
	var kitchen := Economy.income_units_per_ms(_state.kitchen_base(), room == "kitchen")
	var workshop := Economy.income_units_per_ms(radio, room == "workshop")
	return (kitchen + workshop) * 1000.0 / Economy.UNITS_PER_POINT


func _letter_progress() -> String:
	return (
		"%s %s\n%s %s"
		% [
			tr("shift.nina"),
			_progress(_state.echo_ms, _state.letter),
			tr("shift.semyon"),
			_progress(_state.radio_ms, _state.radio_letter)
		]
	)


func _progress(ms: int, delivered: bool) -> String:
	if delivered:
		return "✓"
	return _clock(ms) + "/" + _clock(_state.balance.letter_delay_ms)


func _clock(ms: int) -> String:
	return "%d:%02d" % [floori(ms / 60000.0), floori(ms / 1000.0) % 60]
