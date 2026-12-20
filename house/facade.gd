extends Control

const INK := Color("#281e4a")
const SKY := Color("#383579")
const DUSK := Color("#635299")
const WINE := Color("#843e66")
const BRICK := Color("#b65668")
const PEACH := Color("#ffa375")
const BUTTER := Color("#ffe39a")
const ICE := Color("#beeaff")
const MINT := Palette.MINT
const GOLD := Palette.GOLD
const PAPER := Palette.PAPER
const CORAL := Palette.CORAL
const ZOOM := Vector2(2, 2)

var open := false
var replying := false


func _draw() -> void:
	var w := floori(size.x / ZOOM.x)
	var step := size.y / 6.0
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	draw_set_transform(Vector2.ZERO, 0, ZOOM)
	_roof(w, floori(step / ZOOM.y))
	# Snap each story independently so the doors stay aligned with the rooms.
	for i in range(1, 6):
		var top := roundi(step * i)
		var h := ceili((roundi(step * (i + 1)) - top) / ZOOM.y)
		draw_set_transform(Vector2(0, top), 0, ZOOM)
		_floor(6 - i, w, h)


func _block(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _spark(x: int, y: int, color: Color) -> void:
	_block(x - 1, y, 3, 1, color)
	_block(x, y - 2, 1, 5, color)


func _roof(w: int, h: int) -> void:
	_block(0, 0, w, h, SKY)
	for i in 18:
		_block(4 + i * 41 % (w - 8), 3 + i * 11 % (h - 12), 1, 1, ICE)
	_spark(24, 6, GOLD)
	_spark(w - 43, 9, ICE)
	_spark(47, h - 17, Palette.LILAC)
	# A stepped crescent, clear of the distant roofline.
	var moon := w - 24
	const WIDTHS := [3, 4, 5, 6, 6, 7, 7, 7, 7, 6, 6, 5, 4, 3]
	for row in WIDTHS.size():
		var half: int = WIDTHS[row]
		_block(moon - half, 5 + row, 2 * half, 1, BUTTER if row < 10 else GOLD)
		if row < 11:
			_block(moon + 3 - half, 5 + row, 2 * half, 1, SKY)
	for x in range(0, w, 10):
		var height := 4 + x * 7 % 9
		_block(x, h - height - 4, 9, height, DUSK)
		_block(x + 2, h - height - 2, 2, 2, Palette.LILAC)
	_block(13, h - 21, 2, 17, INK)
	for i in 3:
		_block(6 + i, h - 18 + i * 4, 16 - i * 2, 2, CORAL)
		_block(6 + i, h - 18 + i * 4, 16 - i * 2, 1, PEACH)
	_block(13, h - 22, 2, 2, GOLD)
	_block(6, h - 6, w - 12, 6, WINE)
	_block(2, h - 5, w - 4, 3, CORAL)
	_block(4, h - 5, w - 8, 1, BUTTER)
	_reflection(floori(w * 0.5), h - 19)


func _reflection(x: int, y: int) -> void:
	# Two mint frames distinguish this window even without colour.
	for radius in [11, 10, 8, 7]:
		var color := MINT if radius in [11, 8] else INK
		_block(x - radius, y - radius, radius * 2, radius * 2, color)
	_block(x - 6, y - 6, 12, 12, Color("#278892"))
	_block(x - 5, y - 5, 10, 10, MINT)
	_block(x - 1, y - 6, 2, 12, INK)
	_block(x - 6, y - 2, 12, 1, INK)
	_spark(x - 14, y + 6, MINT)
	_spark(x + 14, y - 6, PAPER)


func _floor(level: int, w: int, h: int) -> void:
	var y := floori(h * 0.5)
	var walls := [INK, PEACH, Color("#41619a"), Palette.PLUM, Color("#9c597e"), WINE]
	var wall: Color = Color("#628fbc") if level == 2 and open else walls[level]
	_block(3, 0, w - 6, h - 2, wall)
	_block(3, 0, w - 6, 2, wall.darkened(0.25))
	_block(4, h - 4, w - 8, 2, wall.lightened(0.2))
	_block(3, h - 2, w - 6, 1, WINE)
	_block(3, h - 1, w - 6, 1, INK)
	_block(5, 0, 14, h - 2, Palette.SURFACE)
	_plaque(y, level)
	_pipe(w - 8, y, h)
	if level >= 4:
		var pitch := (w - 34) / 4.0
		for i in 4:
			var x := 21 + floori(pitch * i)
			_window(x + 3, y, floori(pitch) - 6, mini(15, y - 6), i + (5 - level) * 4)
	elif level == 3:
		for x in [22, w - 24]:
			_block(x, y - 9, 10, 16, Palette.SURFACE)
			for i in 4:
				_block(x + 1, y - 8 + 4 * i, 8, 2, DUSK)
			_block(x - 1, y + 7, 12, 2, BRICK)
	else:
		for x in range(23, w - 12, 13):
			_block(x, 2, 2, h - 6, wall.lightened(0.08))
		if level == 1:
			_lamp(y)
		else:
			_radio(y)


func _plaque(y: int, level: int) -> void:
	var light := level == 1 or (level == 2 and open)
	_block(5, y - 9, 14, 17, INK)
	_block(6, y - 8, 12, 14, GOLD if light else Palette.LILAC)
	_block(7, y - 7, 10, 1, PAPER)
	if level <= 3:
		for i in level:
			_block(11 - (level - 1) * 2 + i * 4, y - 4, 2, 7, INK)
	else:
		var x := 12 if level == 5 else 14
		if level == 4:
			_block(7, y - 4, 2, 7, INK)
		for i in 3:
			_block(x - 4 + i, y - 4 + i * 2, 2, 3, INK)
			_block(x + 2 - i, y - 4 + i * 2, 2, 3, INK)


func _pipe(x: int, y: int, h: int) -> void:
	_block(x - 3, 0, 7, h, INK)
	_block(x - 2, 0, 5, h, BRICK)
	_block(x - 2, 0, 3, h, CORAL)
	_block(x - 1, 0, 1, h, PEACH)
	_block(x - 4, y - 3, 9, 5, WINE)
	_block(x - 4, y - 3, 9, 3, GOLD)
	_block(x - 3, y - 3, 2, 2, PAPER)


func _window(x: int, y: int, w: int, half: int, story: int) -> void:
	var top := y - half - 2
	var sill := y + half - 2
	var middle := x + floori(w * 0.5)
	var lit := story in [0, 2, 4, 5, 7]
	_block(x - 2, top - 2, w + 4, 2 * half + 4, INK)
	_block(x, top, w, 2 * half, GOLD if lit else SKY)
	_block(x, top + 3, w, 2 * half - 3, BUTTER if lit else DUSK)
	_block(middle - 1, top, 2, 2 * half, BRICK if lit else SKY)
	if lit:
		_curtains(x, top, w, half, CORAL if story in [0, 5] else Palette.LILAC)
		if story == 0:
			_cat(middle, sill)
		elif story in [2, 7]:
			_plant(middle, sill)
		else:
			for i in 4:
				var tall := 6 + (story + i * 3) % 4
				_block(middle - 6 + i * 3, sill - tall, 3, tall, DUSK if i % 2 else BRICK)
				_block(middle - 6 + i * 3, sill - tall + 2, 2, 1, PAPER)
	else:
		for i in range(1, half if story != 3 else half * 2, 3):
			_block(x, top + i, w, 2, SKY)
	_block(x - 3, sill, w + 6, 3, WINE)
	_block(x - 3, sill, w + 6, 1, PEACH if lit else Palette.LILAC)


func _curtains(x: int, top: int, w: int, half: int, color: Color) -> void:
	for i in half * 2:
		var width := 2 + floori(absi(half - i) * 0.32)
		_block(x, top + i, width, 1, color)
		_block(x + w - width, top + i, width, 1, color)
	_block(x, top, w, 2, color.darkened(0.2))
	_block(x + 1, top + 2, 1, half - 2, PAPER)
	_block(x + w - 2, top + 2, 1, half - 2, PAPER)


func _cat(x: int, y: int) -> void:
	_block(x - 5, y - 7, 10, 7, INK)
	for side in [-4, 2]:
		_block(x + side, y - 9, 2, 2, INK)
		_block(x + side + 1, y - 5, 1, 2, GOLD)
	_block(x - 1, y - 3, 2, 1, CORAL)
	_block(x + 5, y - 2, 2, 2, INK)
	_block(x + 6, y - 4, 2, 3, INK)


func _plant(x: int, y: int) -> void:
	_block(x - 1, y - 12, 2, 10, Palette.PLUM)
	_block(x - 5, y - 10, 4, 3, Color("#329183"))
	_block(x + 1, y - 12, 4, 3, Color("#329183"))
	_block(x - 4, y - 5, 8, 5, BRICK)
	_block(x - 5, y - 6, 10, 2, CORAL)
	_block(x - 2, y - 3, 1, 2, PAPER)


func _lamp(y: int) -> void:
	_block(31, 0, 2, y - 9, INK)
	_block(22, y + 8, 20, 2, GOLD)
	_block(25, y + 8, 14, 2, PAPER)
	_block(27, y - 9, 10, 1, INK)
	for i in 4:
		var width := 5 + i
		var top := y - 8 + 2 * i
		_block(32 - width, top, 2 * width, 2, INK)
		_block(33 - width, top, 2 * width - 2, 2, CORAL)
		_block(34 - width, top, 2, 1, PAPER)
		_block(29 + width, top, 2, 2, BRICK)
	_block(22, y, 20, 3, INK)
	_block(24, y + 1, 16, 1, GOLD)
	_block(28, y + 2, 8, 4, WINE)
	_block(29, y + 2, 6, 3, PAPER)


func _radio(y: int) -> void:
	var awake := replying or open
	if awake:
		_block(21, y - 6, 22, 16, ICE)
		_block(22, y - 7, 20, 18, ICE)
	for i in 4:
		_block(23 + i * 2, y - 6 - i * 2, 3, 2, PAPER)
	_block(22, y - 5, 20, 15, INK)
	_block(23, y - 4, 18, 12, CORAL)
	_block(23, y - 4, 18, 1, PEACH)
	for i in 4:
		_block(24 + i * 2, y - 2, 1, 8, INK)
	_block(32, y - 2, 8, 4, INK)
	_block(33, y - 1, 6, 2, MINT if awake else GOLD)
	_block(35, y + 3, 3, 3, PAPER)
	if replying:
		for i in 2:
			var top := y - 9 - i * 4
			_block(35 - i * 2, top, 5 + i * 4, 1, MINT)
			_block(34 - i * 2, top + 1, 1, 2, MINT)
			_block(40 + i * 2, top + 1, 1, 2, MINT)
