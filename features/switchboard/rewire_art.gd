extends RefCounted

const Art := preload("res://features/tea/tea_art.gd")
const INK := Palette.NIGHT
const FACE := Color("#ffb980")
const SHADE := Color("#dd7864")
const HAIR := Palette.LILAC
const WHITE := Palette.LIGHT
const LENS := Color("#284e77")
const GLOW := Color("#fff9a6")
const GLYPHS := {
	"С": [7, 4, 4, 4, 7],
	"В": [6, 5, 6, 5, 6],
	"Е": [7, 4, 7, 4, 7],
	"Т": [7, 2, 2, 2, 2],
	"L": [4, 4, 4, 4, 7],
	"I": [7, 2, 2, 2, 7],
	"G": [7, 4, 5, 5, 7],
	"H": [5, 5, 7, 5, 5],
	"T": [7, 2, 2, 2, 2],
}


static func draw(canvas: Control, lamp: Array) -> void:
	var scale := maxf(1, floorf(minf(canvas.size.x / 94, canvas.size.y / 70)))
	var offset := (canvas.size * 0.5 - Vector2(47, 35) * scale).floor()
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), ShopTheme.INK)
	canvas.draw_set_transform(offset, 0, Vector2.ONE * scale)
	var edge := ceili(offset.x / scale) + 1
	_box(canvas, -edge, 3, 94 + edge * 2, 63, Palette.PLUM)
	for i in range(-edge, 94 + edge, 9):
		_box(canvas, i, 3, 2, 63, Color("#62457a"))
	_box(canvas, 36, 7, 43, 58, INK)
	_box(canvas, 31, 12, 52, 33, INK)
	_box(canvas, 34, 13, 47, 27, HAIR)
	_box(canvas, 38, 9, 39, 8, WHITE)
	_box(canvas, 45, 7, 20, 7, WHITE)
	_box(canvas, 59, 12, 18, 5, HAIR)
	_box(canvas, 37, 17, 38, 25, FACE)
	_box(canvas, 37, 17, 36, 12, GLOW)
	_box(canvas, 75, 29, 6, 12, SHADE)
	_box(canvas, 75, 31, 4, 4, FACE)
	_glasses(canvas, 33)
	_glasses(canvas, 56)
	_box(canvas, 51, 33, 5, 3, Palette.GOLD)
	_box(canvas, 51, 37, 5, 5, Palette.CORAL)
	_box(canvas, 38, 43, 38, 11, WHITE)
	_box(canvas, 42, 51, 30, 8, WHITE)
	_box(canvas, 47, 58, 18, 4, WHITE)
	_box(canvas, 38, 49, 5, 5, HAIR)
	_box(canvas, 48, 47, 12, 3, INK)
	_box(canvas, 50, 50, 7, 2, Palette.CORAL)
	_box(canvas, 6, 56, 23, 3, Palette.GOLD)
	_box(canvas, 14, 33, 6, 23, Palette.CORAL)
	Art.sprite(canvas, lamp, 7, 24, 1)
	for i in 3:
		_box(canvas, 24 + 4 * i, 22 - i, 3, 1, GLOW)
	_box(canvas, -edge, 63, 94 + edge * 2, 4, Color("#b85450"))
	_box(canvas, -edge, 63, 94 + edge * 2, 1, Palette.GOLD)
	var text := "СВЕТ" if TranslationServer.get_locale().begins_with("ru") else "LIGHT"
	var left := 56 - 3 * text.length()
	for ch in text:
		var rows: Array = GLYPHS[ch]
		for y in 5:
			for x in 3:
				if rows[y] & (4 >> x):
					_box(canvas, left + x, 20 + y, 1, 1, INK)
		left += 6


static func _glasses(canvas: Control, x: int) -> void:
	_box(canvas, x, 28, 19, 13, INK)
	_box(canvas, x + 1, 29, 17, 11, Palette.GOLD)
	_box(canvas, x + 3, 30, 13, 9, LENS)
	_box(canvas, x + 4, 31, 10, 4, Palette.MINT)
	_box(canvas, x + 6, 31, 4, 5, INK)
	_box(canvas, x + 5, 31, 2, 2, WHITE)
	for i in 4:
		_box(canvas, x + 14 - i, 31 + i, 1, 2, WHITE)


static func _box(canvas: Control, x: int, y: int, w: int, h: int, color: Color) -> void:
	canvas.draw_rect(Rect2(x, y, w, h), color)
