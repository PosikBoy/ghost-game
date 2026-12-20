class_name ShelfItem
extends ActionButton

const Art := preload("res://ui/header_art.gd")

var _title := ""
var _price := ""
var _rate := ""
var _inset := Palette.box(ShopTheme.INK, 6)
var _gold := Palette.box(Art.GOLD, 4)
var _saving := Palette.box(Color("#264a72"), 4)
var _fraction := 0.0
var _large := false
var _goal := false
var _affordable := false


func _init() -> void:
	custom_minimum_size = Vector2(48, 62)
	size_flags_horizontal = SIZE_EXPAND_FILL
	ShopTheme.button(self, ShopTheme.STEEL)


func present(
	title: String,
	price: int,
	gain: float,
	owned: bool,
	fear: float,
	large: bool,
	focused_goal: bool
) -> void:
	disabled = owned
	_title = title
	_large = large
	_goal = focused_goal and not owned
	_fraction = clampf(fear / price, 0.0, 1.0)
	var affordable := not owned and fear >= price
	if affordable != _affordable:
		_affordable = affordable
		var fill := ShopTheme.SEA if affordable else ShopTheme.STEEL
		ShopTheme.button(self, fill)
	_rate = GameText.rate(gain)
	_price = str(price) if affordable else "%d/%d" % [floori(fear), price]
	var detail := "✓ " + _rate
	if affordable:
		detail = "%s %s %s" % [tr("game.ready"), _price, _rate]
	elif not owned:
		detail = "%s · %s" % [_price, _rate]
	accessibility_name = "%s %s" % [title, detail]
	if _goal:
		accessibility_name = tr("shelf.goal") + " · " + accessibility_name
	queue_redraw()


func _draw() -> void:
	var title_width := size.x - 31 - (22 if _goal else 7)
	Art.caption(self, _title, Vector2(31, 21), title_width, 19 if _large else 16)
	if _goal:
		_bookmark()
	var strip := Rect2(6, 28, size.x - 12, 29)
	draw_style_box(_inset, strip)
	var split := floorf(size.x * 0.56)
	if disabled:
		_check()
	else:
		_draw_price(Rect2(8, 30, split - 8, 25))
	Art.caption(
		self, _rate, Vector2(split, 49), size.x - split - 6, 20 if _large else 18, ShopTheme.GREEN
	)
	draw_set_transform(Vector2(7, 5), 0, Vector2(2, 2))
	if name == &"QuickSpoon":
		_spoon()
	else:
		_bulb()


func _draw_price(tag: Rect2) -> void:
	draw_style_box(_gold if _affordable else _saving, tag)
	if _affordable:
		Art.sprite(self, Art.TOKEN, tag.get_center() - Vector2(15, 0), 1)
		draw_string(
			get_theme_font("font", "Title"),
			tag.get_center().floor() + Vector2(-4, 7),
			_price,
			HORIZONTAL_ALIGNMENT_CENTER,
			32,
			21 if _large else 19,
			ShopTheme.INK
		)
	else:
		Art.sprite(self, Art.TOKEN, Vector2(18, 41), 1)
		Art.caption(self, _price, Vector2(28, 47), tag.size.x - 22, 17 if _large else 15)
		var bar := Rect2(12, 51, tag.size.x - 8, 3)
		draw_rect(bar, ShopTheme.INK)
		bar.size.x = floorf(bar.size.x * _fraction)
		draw_rect(bar, Art.GOLD)


func _bookmark() -> void:
	var left := size.x - 18
	draw_rect(Rect2(left, 0, 12, 14), Palette.CORAL)
	for i in 3:
		draw_rect(Rect2(left, 14 + i * 2, 6 - i * 2, 2), Palette.CORAL)
		draw_rect(Rect2(left + 6 + i * 2, 14 + i * 2, 6 - i * 2, 2), Palette.CORAL)
	draw_rect(Rect2(left + 3, 5, 6, 2), Palette.NIGHT)
	draw_rect(Rect2(left + 5, 3, 2, 6), Palette.NIGHT)


func _check() -> void:
	for i in 9:
		var y := 46 - 2 * absi(i - 3)
		draw_rect(Rect2(floorf(size.x * 0.28) - 8 + 2 * i, y, 4, 4), ShopTheme.GREEN)


func _spoon() -> void:
	for i in 7:
		draw_rect(Rect2(i, 9 - i, 3, 2), Palette.NIGHT)
	for i in 7:
		draw_rect(Rect2(i + 1, 9 - i, 1, 1), Palette.GOLD)
	draw_rect(Rect2(5, 1, 6, 5), Palette.NIGHT)
	draw_rect(Rect2(6, 0, 4, 7), Palette.NIGHT)
	draw_rect(Rect2(6, 2, 4, 3), Palette.GOLD)
	draw_rect(Rect2(7, 1, 3, 2), Palette.LIGHT)
	draw_rect(Rect2(6, 4, 2, 2), Palette.CORAL)


func _bulb() -> void:
	draw_rect(Rect2(1, 1, 9, 6), Palette.NIGHT)
	draw_rect(Rect2(3, 0, 5, 10), Palette.NIGHT)
	draw_rect(Rect2(2, 2, 7, 4), Palette.GOLD)
	draw_rect(Rect2(3, 1, 5, 6), Palette.GOLD)
	draw_rect(Rect2(3, 2, 2, 2), Palette.LIGHT)
	draw_rect(Rect2(5, 5, 1, 3), Palette.CORAL)
	draw_rect(Rect2(4, 8, 3, 1), Palette.LILAC)
	draw_rect(Rect2(4, 10, 3, 1), Palette.NIGHT)
