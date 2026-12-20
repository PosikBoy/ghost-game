extends ActionButton

const Art := preload("res://ui/header_art.gd")
const CHIP := 92
var _preview := preload("res://features/reels/reel_preview.gd").new()
var _room := Label.new()
var _item := Label.new()
var _price := Label.new()
var _wait := Label.new()
var _forecast := Label.new()
var _rates := ""
var _remaining := 0
var _level := 0
var _kitchen := false


func _init(channel: String) -> void:
	name = "Reel" + channel.capitalize()
	_kitchen = channel == "kitchen"
	custom_minimum_size = Vector2(48, 112)
	size_flags_horizontal = SIZE_EXPAND_FILL
	add_child(_preview)
	_preview.position = Vector2(8, 6)
	_caption(_room, "Room", Color("#cce8ff"))
	_caption(_item, "Item", Color.WHITE)
	_caption(_price, "Price", Color.WHITE)
	_caption(_wait, "Wait", Color("#bcecff"))
	_wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption(_forecast, "Forecast", ShopTheme.GREEN)
	_price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_forecast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_forecast.add_theme_constant_override("line_spacing", -2)
	ShopTheme.button(self, Color("#336eb3") if _kitchen else Color("#176f88"))
	resized.connect(_layout)
	_price.minimum_size_changed.connect(_layout_price)
	_wait.minimum_size_changed.connect(_layout_price)
	started.connect(queue_redraw)
	ended.connect(queue_redraw)


func _caption(label: Label, id: String, color: Color) -> void:
	label.name = id
	label.mouse_filter = MOUSE_FILTER_IGNORE
	label.theme_type_variation = "Title"
	label.clip_text = true
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	ShopTheme.outline(label)
	add_child(label)


func present(state: GameState, channel: String, cost: int, key: String, show_wait: bool) -> void:
	_level = state.reels.level(channel)
	disabled = cost > state.fear
	_room.text = tr("game." + channel) + "   %d/5" % _level
	_item.text = tr(key)
	_preview.show_item(channel, 0 if key == "radio.buy" else _level + 1)
	_price.visible = cost > 0
	_wait.visible = show_wait and disabled
	_forecast.visible = cost > 0
	accessibility_name = _room.text + " · " + _item.text
	if cost > 0:
		_price.text = GameText.balance(cost) if show_wait else str(cost)
		_rates = (
			GameText.rate(state.income()) + " → " + GameText.rate(state.reel_forecast(channel))
		)
		accessibility_name += " · %s %d · %s" % [tr("game.fear"), cost, _rates]
	if _wait.visible:
		_remaining = state.wait_seconds(cost)
		_wait.text = (
			"%d:%02d" % [floori(_remaining / 60.0), _remaining % 60] if _remaining > 0 else "—"
		)
		accessibility_name += " · " + tr("house.wait") % GameText.eta(state, cost)
	_layout()
	queue_redraw()


func countdown_changed(state: GameState, cost: int) -> bool:
	return _wait.visible and _remaining != state.wait_seconds(cost)


func _fit(label: Label, rect: Rect2, pt: int) -> void:
	var font := label.get_theme_font("font")
	while (
		pt > 13
		and (
			font.get_multiline_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
			> rect.size.x - 4
		)
	):
		pt -= 1
	if label.get_theme_font_size("font_size") != pt:
		label.add_theme_font_size_override("font_size", pt)
	label.position = rect.position
	label.size = rect.size


func _layout() -> void:
	if size.x < 150:
		return
	var large := get_theme_default_font_size() >= 19
	_fit(_room, Rect2(62, 4, size.x - 119, 23), 16 if large else 15)
	_fit(_item, Rect2(62, 25, size.x - 72, 30), 22 if large else 20)
	if not _price.visible:
		return
	_layout_price()
	var width := size.x - CHIP - 24
	var font := _forecast.get_theme_font("font")
	var wrap := font.get_string_size(_rates, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x > width - 4
	_forecast.text = _rates.replace(" → ", "\n→ ") if wrap else _rates
	_fit(_forecast, Rect2(10, 57, width, 44), 17 if wrap or not large else 19)


func _layout_price() -> void:
	if not _price.visible or size.x < 150:
		return
	var price_left := size.x - CHIP + 17
	if _wait.visible:
		_fit(_price, Rect2(price_left, 56, CHIP - 28, 23), 18)
		_fit(_wait, Rect2(price_left, 79, CHIP - 28, 21), 16)
	else:
		_fit(_price, Rect2(price_left, 58, CHIP - 28, 42), 22)


func _draw() -> void:
	var ink := ShopTheme.INK
	var backdrop := Color("#a3cdf2") if _kitchen and _level == 3 else Color("#213957")
	draw_style_box(Palette.box(backdrop, 7), Rect2(7, 6, 50, 48))
	for index in 5:
		var pip := Rect2(size.x - 52 + index * 9, 12, 8, 10)
		draw_style_box(Palette.box(ink, 2), pip)
		if index < _level:
			draw_rect(pip.grow(-2), ShopTheme.GREEN)
	var offset := 2 if is_held() else 0
	if not _price.visible:
		var band := Rect2(9, 58 + offset, size.x - 18, 44)
		draw_style_box(ShopTheme.face(ShopTheme.SEA, is_held()), band)
		var center := band.get_center()
		for i in 9:
			draw_rect(Rect2(center.x - 7 + 2 * i, center.y - 10 + i, 2, 20 - 2 * i), Color.WHITE)
		return
	draw_style_box(Palette.box(ink, 6), Rect2(9, 57, size.x - CHIP - 22, 45))
	var chip := Rect2(size.x - CHIP - 8, 56 + offset, CHIP, 46)
	var fill := ShopTheme.STEEL if disabled else ShopTheme.SUN
	draw_style_box(ShopTheme.face(fill, is_held()), chip)
	Art.sprite(self, Art.TOKEN, chip.position + Vector2(15, 13 if _wait.visible else 23), 1)
	if _wait.visible:
		_draw_clock(chip.position + Vector2(15, 34))


func _draw_clock(center: Vector2) -> void:
	draw_circle(center, 8, ShopTheme.INK)
	draw_circle(center, 6, Color("#bcecff"))
	draw_rect(Rect2(center - Vector2(1, 4), Vector2(2, 5)), ShopTheme.INK)
	draw_rect(Rect2(center, Vector2(4, 2)), ShopTheme.INK)
