extends Control

const INK := Palette.PLUM
const MOON := Palette.PAPER
const WINDOW := Palette.GOLD
const BLUE := Color("#508dcb")
const BRICK := Color("#b35368")

var open := false
var replying := false


func _draw() -> void:
	var step := floorf(size.y / 6.0)
	var w := floorf(size.x)
	draw_rect(Rect2(Vector2.ZERO, size), Color("#302652"))
	for i in 28:
		var star := Vector2(i * 47 % int(w), i * 17 % int(step))
		draw_rect(Rect2(star, Vector2(2, 2)), Palette.LILAC)
	for i in 6:
		draw_rect(Rect2(w - 62 - i * 2, 10 + i * 3, 18 + i * 2, 20), WINDOW)
		draw_rect(Rect2(w - 48 - i * 2, 8 + i * 3, 15 + i * 2, 18), INK)
	draw_rect(Rect2(24, step - 35, 6, 35), Palette.CORAL)
	for i in 3:
		draw_rect(Rect2(14, step - 34 + i * 7, 26, 3), Palette.CORAL)
	draw_rect(Rect2(10, step - 12, w - 20, 12), BRICK)
	draw_rect(Rect2(5, step - 10, w - 10, 5), Palette.CORAL)
	# The reflection above the roof is separate from the five numbered floors.
	for radius in [21, 16, 11, 7]:
		var color := Palette.MINT if radius in [21, 11] else INK
		draw_rect(Rect2(w * 0.5 - radius, step - 35 - radius, radius * 2, radius * 2), color)
	for i in 5:
		draw_set_transform(Vector2(0, step * (i + 1)))
		_floor(5 - i, w, step)


func _floor(level: int, w: float, h: float) -> void:
	var y := floorf(h * 0.5)
	var active := level == 1 or (level == 2 and open)
	var wall := Color("#ffaf85") if level == 1 else BLUE
	draw_rect(Rect2(6, 0, w - 12, h - 5), wall if active else INK)
	draw_rect(Rect2(6, h - 6, w - 12, 3), Palette.CORAL if active else BRICK)
	draw_rect(Rect2(10, 0, 28, h - 6), Palette.SURFACE)
	draw_rect(Rect2(13, y - 17, 22, 32), Palette.MINT if active else Palette.LILAC)
	for i in level:
		draw_rect(Rect2(19 + (i % 3) * 5, y - 10 + floori(i / 3.0) * 10, 3, 7), INK)
	draw_rect(Rect2(w - 19, 0, 9, h), BRICK)
	draw_rect(Rect2(w - 18, 0, 4, h), Palette.CORAL)
	draw_rect(Rect2(w - 21, y - 2, 13, 6), WINDOW)
	if level >= 4:
		for col in 4:
			var x := 48 + col * floorf((w - 74) / 4)
			draw_rect(Rect2(x, y - 20, 40, 36), Palette.NIGHT)
			draw_rect(Rect2(x + 2, y - 17, 14, 30), Palette.SURFACE)
			draw_rect(Rect2(x + 19, y - 17, 18, 30), Palette.SURFACE)
			draw_rect(Rect2(x - 2, y + 14, 44, 4), BRICK)
	elif level == 1:
		draw_rect(Rect2(61, 0, 4, y), INK)
		draw_rect(Rect2(52, y - 14, 22, 9), BRICK)
		draw_rect(Rect2(47, y - 8, 32, 12), Palette.CORAL)
		draw_rect(Rect2(43, y + 1, 40, 5), INK)
		draw_rect(Rect2(56, y + 6, 14, 7), MOON)
		draw_rect(Rect2(44, y + 19, 38, 5), WINDOW)
	elif level == 2:
		draw_rect(Rect2(47, y - 23, 5, 15), MOON)
		draw_rect(Rect2(44, y - 12, 40, 28), BRICK)
		draw_rect(Rect2(46, y - 10, 36, 22), Palette.CORAL)
		for i in 4:
			draw_rect(Rect2(49 + i * 4, y - 6, 2, 14), INK)
		draw_rect(Rect2(66, y - 6, 14, 6), Palette.MINT if replying else WINDOW)
		draw_rect(Rect2(71, y + 3, 6, 6), MOON)
		if replying:
			draw_rect(Rect2(69, y - 6, 2, 6), INK)
			for i in 2:
				var top := y - 18 - 6 * i
				draw_rect(Rect2(68 - 4 * i, top, 10 + 8 * i, 3), Palette.MINT)
				draw_rect(Rect2(65 - 4 * i, top + 3, 3, 3), Palette.MINT)
				draw_rect(Rect2(78 + 4 * i, top + 3, 3, 3), Palette.MINT)
