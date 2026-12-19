class_name RoomHeader
extends Control

var room := "kitchen"
var points := 0
var rate := 0.0
var large := false


func _draw() -> void:
	var bold := get_theme_font("font", "Title")
	var font := get_theme_default_font()
	var ink := Palette.PAPER
	var address := tr("game.address")
	var title := tr("game." + room)
	draw_string(bold, Vector2(16, 31), address, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Palette.LILAC)
	var title_size := 21 if large else 19
	if bold.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size).x > size.x - 196:
		title_size = 16
	draw_string(bold, Vector2(16, 59), title, HORIZONTAL_ALIGNMENT_LEFT, -1, title_size, ink)
	var x := size.x - 172
	draw_style_box(Palette.box(Palette.SURFACE, 14), Rect2(x, 15, 103, 56))
	_drop(Vector2(x + 11, 34))
	var amount := str(points)
	draw_string(
		bold,
		Vector2(x + 39, 42),
		amount,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		19 if points < 10000 else 14,
		Palette.GOLD
	)
	var number := str(rate).replace(".0", "") if rate == int(rate) else str(rate)
	if TranslationServer.get_locale().begins_with("ru"):
		number = number.replace(".", ",")
	draw_string(
		font,
		Vector2(x + 39, 60),
		tr("game.per_second") % number,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		14,
		Palette.MINT
	)
	var center := Vector2(size.x - 36, 43)
	for i in range(8):
		var direction := Vector2.from_angle(i * TAU / 8)
		draw_line(center + direction * 8, center + direction * 13, ink, 4)
	draw_circle(center, 10, ink)
	draw_circle(center, 5, Palette.NIGHT)


func _drop(pos: Vector2) -> void:
	var widths := [1, 2, 3, 4, 5, 5, 5, 4, 3]
	for y in range(widths.size()):
		var w: int = widths[y]
		draw_rect(Rect2(pos + Vector2(10 - 2 * w, y * 2), Vector2(4 * w, 2)), Palette.GOLD)
	for x in [6, 12]:
		draw_rect(Rect2(pos + Vector2(x, 8), Vector2(2, 5)), Palette.NIGHT)
