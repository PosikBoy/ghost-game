class_name RoomHeader
extends Control

const TEXT_LEFT := 56
const SETTINGS_SPACE := 68
const GAP := 8

var room := "kitchen"
var points := 0
var rate := 0.0
var large := false


func _draw() -> void:
	var bold := get_theme_font("font", "Title")
	var right := size.x - SETTINGS_SPACE
	var width := right - TEXT_LEFT - GAP
	_drop(Vector2(14, 21))
	var fear := tr("game.fear")
	var caption := 19 if large else 16
	draw_string(
		bold, Vector2(TEXT_LEFT, 26), fear, HORIZONTAL_ALIGNMENT_LEFT, -1, caption, Palette.PAPER
	)
	var title := tr("game." + room)
	var space := width - _width(bold, fear, caption)
	var heading := _fit(bold, title, 16 if large else 14, space)
	draw_string(
		bold,
		Vector2(right - _width(bold, title, heading), 26),
		title,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		heading,
		Palette.LILAC
	)

	var income := _rate_text()
	var rate_size := _fit(bold, income, 29 if large else 25, width * 0.4)
	var rate_width := _width(bold, income, rate_size)
	draw_string(
		bold,
		Vector2(right - rate_width, 65),
		income,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		rate_size,
		Palette.MINT
	)
	var amount := str(points)
	var digits := _fit(bold, amount, 44 if large else 38, width - rate_width)
	draw_string(
		bold, Vector2(TEXT_LEFT, 65), amount, HORIZONTAL_ALIGNMENT_LEFT, -1, digits, Palette.GOLD
	)
	_settings_icon(Vector2(size.x - 36, 43))


func _rate_text() -> String:
	var number := str(int(rate)) if rate == int(rate) else str(rate)
	if TranslationServer.get_locale().begins_with("ru"):
		number = number.replace(".", ",")
	return tr("game.per_second") % number


func _width(font: Font, value: String, pixels: int) -> float:
	return ceilf(font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x)


func _fit(font: Font, value: String, pixels: int, available: float) -> int:
	var measured := _width(font, value, pixels)
	if measured <= available:
		return pixels
	var scaled := maxi(1, floori(pixels * available / measured))
	while scaled > 1 and _width(font, value, scaled) > available:
		scaled -= 1
	return scaled


func _settings_icon(center: Vector2) -> void:
	for i in range(8):
		var direction := Vector2.from_angle(i * TAU / 8)
		draw_line(center + direction * 8, center + direction * 13, Palette.PAPER, 4)
	draw_circle(center, 10, Palette.PAPER)
	draw_circle(center, 5, Palette.NIGHT)


func _drop(pos: Vector2) -> void:
	const RADII := [1, 1, 2, 2, 3, 4, 4, 5, 5, 5, 5, 4, 3, 2]
	for y in range(RADII.size()):
		var radius: int = RADII[y] * 3
		var start := pos + Vector2(15 - radius, y * 3)
		draw_rect(Rect2(start, Vector2(radius * 2, 3)), Palette.CORAL)
		if y < 13:
			var shade := 3 if y >= 7 else 0
			draw_rect(Rect2(start, Vector2(radius * 2 - shade, 3)), Palette.GOLD)
	draw_rect(Rect2(pos + Vector2(9, 12), Vector2(3, 6)), Palette.LIGHT)
	draw_rect(Rect2(pos + Vector2(6, 18), Vector2(3, 3)), Palette.LIGHT)
	for x in [9, 18]:
		draw_rect(Rect2(pos + Vector2(x, 24), Vector2(3, 6)), Palette.NIGHT)
