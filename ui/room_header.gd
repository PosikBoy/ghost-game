class_name RoomHeader
extends Control

var points: int = 0
var large: bool = false


func _init() -> void:
	custom_minimum_size.y = 58
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var bold := get_theme_font("font", "Title")
	var amount := str(points)
	var scale_px := 3 if size.x >= 142 else 2
	var left := 12 * scale_px + 9
	var width := size.x - left
	var number_size := 38 if large else 34
	while (
		number_size > 10
		and bold.get_string_size(amount, HORIZONTAL_ALIGNMENT_LEFT, -1, number_size).x > width
	):
		number_size -= 1
	var center := floorf(size.y / 2)
	draw_string(
		bold,
		Vector2(left, center - 13),
		tr("game.fear"),
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		17 if large else 14,
		Palette.PAPER
	)
	var baseline := center + 6 + roundf(number_size * 0.38)
	draw_string(
		bold,
		Vector2(left, baseline),
		amount,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		number_size,
		Palette.GOLD
	)
	draw_set_transform(Vector2(0, center - 7 * scale_px), 0.0, Vector2.ONE * scale_px)
	_drop()


func _drop() -> void:
	const WIDTHS := [1, 1, 2, 2, 3, 4, 5, 6, 6, 6, 6, 5, 4, 2]
	for y in WIDTHS.size():
		var w: int = WIDTHS[y]
		draw_rect(Rect2(6 - w, y, w * 2, 1), Palette.CORAL)
		if y < 12:
			draw_rect(Rect2(6 - w, y, w * 2 - 1, 1), Palette.GOLD)
	draw_rect(Rect2(4, 4, 2, 1), Palette.LIGHT)
	draw_rect(Rect2(2, 5, 2, 2), Palette.LIGHT)
	draw_rect(Rect2(1, 7, 1, 2), Palette.LIGHT)
	for x in [4, 8]:
		draw_rect(Rect2(x, 7, 1, 3), Palette.NIGHT)
	draw_rect(Rect2(6, 10, 1, 1), Palette.NIGHT)
	draw_rect(Rect2(2, 10, 2, 1), Palette.CORAL)
	draw_rect(Rect2(9, 10, 2, 1), Palette.CORAL)
