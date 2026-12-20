class_name ShelfItem
extends ActionButton

var _title := ""
var _detail := ""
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
		var fill := ShopTheme.SUN if affordable else ShopTheme.STEEL
		ShopTheme.button(self, fill)
	_detail = GameText.rate(gain)
	if affordable:
		_detail = "%s %d %s" % [tr("game.ready"), price, _detail]
	elif not owned:
		_detail = "%d/%d · %s" % [floori(fear), price, _detail]
	accessibility_name = "%s %s%s" % [title, "✓ " if owned else "", _detail]
	if _goal:
		accessibility_name = tr("shelf.goal") + " · " + accessibility_name
	queue_redraw()


func _draw() -> void:
	var ink := Color.WHITE
	var start := 23 if _goal else 7
	_line(_title, start, 21, size.x - start - 7, ink)
	if _goal:
		_bookmark()
	if disabled:
		_line(_detail, 0, 46, size.x, Palette.MINT)
		_check()
	else:
		_line(_detail, 28, 43, size.x - 32, ink)
		var bar := Rect2(12, 50, size.x - 24, 6)
		draw_rect(bar, Palette.NIGHT)
		bar.size.x = floorf(bar.size.x * _fraction)
		draw_rect(bar, Palette.PLUM if _affordable else Palette.GOLD)
	draw_set_transform(Vector2(6, 28 if disabled else 25), 0, Vector2(2, 2))
	if name == &"QuickSpoon":
		_spoon()
	else:
		_bulb()


func _line(label: String, x: int, baseline: int, width: float, ink: Color) -> void:
	var font := get_theme_font("font")
	var pt := 19 if _large else 16
	while pt > 13 and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x > width:
		pt -= 1
	draw_string_outline(
		font, Vector2(x, baseline), label, HORIZONTAL_ALIGNMENT_CENTER, width, pt, 3, ShopTheme.INK
	)
	draw_string(font, Vector2(x, baseline), label, HORIZONTAL_ALIGNMENT_CENTER, width, pt, ink)


func _bookmark() -> void:
	draw_rect(Rect2(9, 0, 12, 14), Palette.CORAL)
	for i in 3:
		draw_rect(Rect2(9, 14 + i * 2, 6 - i * 2, 2), Palette.CORAL)
		draw_rect(Rect2(15 + i * 2, 14 + i * 2, 6 - i * 2, 2), Palette.CORAL)
	draw_rect(Rect2(12, 5, 6, 2), Palette.NIGHT)
	draw_rect(Rect2(14, 3, 2, 6), Palette.NIGHT)


func _check() -> void:
	for i in 7:
		var y := 42 - 2 * absi(i - 2)
		draw_rect(Rect2(size.x - 30 + 2 * i, y, 4, 4), Palette.MINT)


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
