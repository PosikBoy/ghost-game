class_name ShiftPanel
extends MarginContainer

signal selected(id: String)
signal changed
signal closed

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
var _detail := Label.new()
var _echo: ActionButton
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
	body.add_child(_breakdown)
	body.add_child(_info)
	_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_detail.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size.y = 104
	_detail.add_theme_stylebox_override("normal", Palette.box(ShopTheme.STEEL, 9, 8))
	_detail.add_theme_constant_override("line_spacing", 6)
	var stamp := Control.new()
	stamp.custom_minimum_size.y = 36
	stamp.draw.connect(func(): ShopIcons.draw(stamp, "echo", stamp.size / 2))
	_info.add_theme_constant_override("separation", 8)
	_info.add_child(stamp)
	_info.add_child(_detail)
	_echo = Palette.action(_info, "Assign", "", _assign)
	_echo.custom_minimum_size.y = 54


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
	_page = page
	changed.emit()


func cancel_offer() -> void:
	if not preview.is_empty():
		_rows[preview].cancel()


func _begin(id: String) -> void:
	if blocked or not preview.is_empty():
		_rows[id].cancel()
		return
	preview = id
	changed.emit()


func _end(id: String) -> void:
	if preview == id:
		preview = ""
		changed.emit()


func _assign() -> void:
	_state.assign_echo("" if _state.echo == _state.room else _state.room)
	changed.emit()


func present(state: GameState, letter: String) -> void:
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
	_goal.text = ShopForecast.goal(state, preview)
	if _page == Page.INCOME:
		_goal.text = tr("shop.sources")
	if _page == Page.ECHO and state.workshop_unlocked:
		var radio := state.balance.radio_per_second if state.radio else 0
		var boost := radio if state.room == "workshop" else state.kitchen_base()
		_goal.text = tr("shift.total") % GameText.rate(state.kitchen_base() + radio + boost * 0.5)
	_goal.add_theme_font_size_override("font_size", 18 if large else 16)
	_goods.visible = _page == Page.GOODS
	_info.visible = _page == Page.ECHO
	_breakdown.visible = _page == Page.INCOME
	if _goods.visible:
		_present_goods(large)
	elif _breakdown.visible:
		_breakdown.present(state)
	else:
		_present_info(letter)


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
			tr("shop.radio"),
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


func _present_info(letter: String) -> void:
	var upstairs := _state.room == "workshop"
	var solved := _state.radio_solved if upstairs else _state.solved
	var active := _state.echo == _state.room
	var kitchen := _state.kitchen_base()
	var radio := _state.balance.radio_per_second if _state.radio else 0
	_echo.visible = _page == Page.ECHO and solved
	if not solved:
		_detail.text = tr("shop.locked" if _state.stage == GameState.AUTOMATED else "shop.start")
		return
	var status := (
		tr("shift.none") if _state.echo.is_empty() else tr("house.on") % tr("game." + _state.echo)
	)
	_detail.text = status + "\n" + letter
	var bonus := (radio if upstairs else kitchen) * 0.5
	_echo.text = (
		tr("shift.free")
		if active
		else tr("shift.assign" if _state.echo == "" else "shift.move") % GameText.rate(bonus)
	)
	ShopTheme.button(_echo, ShopTheme.STEEL if active else ShopTheme.SEA)
