class_name AlarmClock
extends Control

const INK := Palette.NIGHT
const CREAM := Palette.PAPER
const BRASS := Palette.GOLD
const RED := Palette.CORAL
const SHADE := Color("#a83e51")
const BLUE := Color("#4661a0")
const ICE := Palette.MINT

var _version := ""


func present(version: String) -> void:
	if _version != version:
		_version = version
		queue_redraw()


func _draw() -> void:
	var pixel := maxf(2, floorf(minf(size.x / 112, size.y / 48)))
	var mid := (size / 2).floor()
	var half := ceili(size.x / (2 * pixel))
	var inset := Vector2.RIGHT * maxi(66 - half, 0) * pixel
	draw_set_transform(mid, 0, Vector2.ONE * pixel)
	_dawn(half, ceili(size.y / (2 * pixel)))
	draw_set_transform(mid + inset, 0, Vector2.ONE * pixel)
	_lamp(_version == "spoon")
	draw_set_transform(mid - inset, 0, Vector2.ONE * pixel)
	_radio(_version in ["indicator", "spoon"])
	draw_set_transform(mid, 0, Vector2.ONE * pixel)
	_clock()


func _box(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _disc(x: int, y: int, radius: int, color: Color) -> void:
	for row in range(-radius, radius + 1):
		var length := floori(sqrt((radius + 0.3) ** 2 - row * row))
		_box(x - length, y + row, 2 * length + 1, 1, color)


func _dawn(w: int, h: int) -> void:
	_box(-w, -h, 2 * w, h + 18, BLUE)
	_box(-w, -20, 2 * w, 38, Color("#9287d7"))
	_box(-w, -14, 2 * w, 32, Color("#e08ab1"))
	_box(-w, -8, 2 * w, 26, Color("#ffb37b"))
	_disc(-26, -6, 8, BRASS)
	_disc(-26, -6, 6, CREAM)
	for x in range(-w, w, 11):
		var y := (x * x) % 13 - 3
		_box(x, y, 11, 18 - y, BLUE)
		_box(x + 2, y - 3, 2, 4, BLUE)
		for window in 3:
			_box(x + 1 + window * 3, y + 2, 2, 2, BRASS if window == 1 else Palette.LILAC)
	for x in range(-w + 5, w, 17):
		var star_y := -23 - (x * x) % 12
		_box(x, star_y, 1, 1, CREAM)
		if x % 2:
			_box(x + 3, star_y - 6, 3, 1, Palette.LILAC)
			_box(x + 4, star_y - 7, 1, 3, CREAM)
	for x in [-59, -35, 44]:
		_box(x, -16, 11, 1, Color("#ffcfbb"))
		_box(x + 5, -17, 8, 1, Color("#ffcfbb"))
	_box(-w, 15, 2 * w, h - 15, Color("#86445f"))
	_box(-w, 15, 2 * w, 1, INK)
	_box(-w, 16, 2 * w, 3, Color("#df795c"))
	_box(-w, 19, 2 * w, 1, BRASS)
	_box(-w, 21, 2 * w, 2, Color("#603654"))
	for y in range(25, h, 8):
		_box(-w, y, 2 * w, 1, Color("#603654"))
		_box(-w, y + 1, 2 * w, 1, SHADE)
		_box((y * 17) % w - 42, y + 4, 17, 1, Color("#603654"))


func _clock() -> void:
	_box(-17, 18, 35, 2, SHADE)
	_box(-2, -22, 5, 6, INK)
	_box(-4, -22, 9, 3, INK)
	_box(-3, -21, 7, 1, BRASS)
	for side in [-1, 1]:
		var x: int = side * 13
		_disc(x, -15, 7, INK)
		_disc(x, -15, 6, SHADE)
		_disc(x, -16, 5, RED)
		_box(x - 3, -19, 4, 2, CREAM)
		_box(x - 7, -13, 15, 2, INK)
		_box(x - 6, -13, 12, 1, BRASS)
		_box(x - 2, 12, 5, 7, INK)
		_box(x - 1, 13, 3, 4, BRASS)
	_disc(0, 1, 17, INK)
	_disc(0, 1, 16, SHADE)
	_disc(0, 0, 15, RED)
	_disc(0, 0, 13, INK)
	_disc(0, 0, 12, BRASS)
	_disc(0, 1, 11, CREAM)
	for tick in 12:
		var point := Vector2.UP.rotated(TAU * tick / 12) * 10
		_box(roundi(point.x), roundi(point.y), 1, 2 if tick % 3 == 0 else 1, INK)
	_hands()
	_disc(0, 0, 2, SHADE)
	_box(0, 0, 1, 1, BRASS)
	if _version == "relay":
		for i in 6:
			_box(i - 3, i + 3, 2, 1, SHADE)
			_box(2 - i, i + 3, 2, 1, SHADE)
	elif _version == "indicator":
		_disc(0, 6, 2, INK)
		_disc(0, 6, 1, ICE)
	elif _version == "spoon":
		_box(-5, 4, 2, 2, SHADE)
		_box(-3, 6, 2, 2, SHADE)
		for i in 6:
			_box(i - 1, 7 - i, 2, 1, SHADE)


func _hands() -> void:
	# Two marks on the same dial let the player compare the knock and the flash.
	var knock := _version == "spoon"
	var flash := _version in ["indicator", "spoon"]
	if _version.is_empty():
		for i in 8:
			_box(i, -roundi(i * 0.6), 2, 2, INK)
		for i in 6:
			_box(-i, -i, 2, 2, INK)
		return
	if not knock:
		_box(-1, -8, 2, 8, INK)
	else:
		for i in 6:
			_box(-i, -i, 2, 2, INK)
		_disc(-6, -6, 2, INK)
		_disc(-6, -6, 1, CREAM)
	if flash:
		for i in 6:
			_box(i, -i, 2, 2, SHADE)
		_box(4, -6, 5, 1, SHADE)
		_box(6, -8, 1, 5, SHADE)


func _lamp(lit: bool) -> void:
	_box(-60, 16, 23, 3, INK)
	_box(-57, 14, 17, 3, INK)
	_box(-56, 15, 15, 2, BRASS)
	_box(-51, -2, 5, 17, INK)
	_box(-50, 0, 2, 14, BRASS)
	_disc(-49, -1, 5, INK)
	_disc(-49, -1, 4, CREAM if lit else BLUE)
	for i in 6:
		_box(-56 - i, -13 + i * 2, 15 + i * 2, 2, INK)
		_box(-55 - i, -12 + i * 2, 13 + i * 2, 2, BRASS if lit else Palette.LILAC)
		_box(-53 - i, -12 + i * 2, 3, 2, CREAM if lit else ICE)
	_box(-61, -2, 25, 2, INK)
	if lit:
		for side in [-1, 1]:
			for i in 4:
				_box(-49 + side * (8 + i), 2 + i, 2, 2, CREAM)
		_box(-50, -21, 3, 5, CREAM)
		for ring in [6, 3]:
			_disc(-32, 8, ring, INK)
			_disc(-32, 8, ring - 1, CREAM)
			_disc(-32, 8, ring - 2, BLUE)
		_box(-32, 8, 1, 1, CREAM)


func _radio(on: bool) -> void:
	for i in 14:
		_box(49 + i, -5 - i, 2, 2, INK)
	_disc(63, -19, 2, INK)
	_disc(63, -19, 1, CREAM)
	_box(27, -6, 34, 24, INK)
	_box(25, -4, 38, 20, INK)
	_box(27, -4, 34, 20, RED)
	_box(28, -4, 32, 1, BRASS)
	_box(29, -1, 30, 7, INK)
	_box(30, 0, 23, 4, CREAM)
	for i in 7:
		_box(31 + i * 3, 0, 1, 2, SHADE)
	_box(46 if on else 33, -1, 2, 6, RED)
	_disc(56, 2, 1, ICE if on else SHADE)
	for i in 7:
		_box(30 + i * 2, 8, 1, 6, INK)
	for x in [48, 56]:
		_disc(x, 11, 3, INK)
		_disc(x, 11, 2, BRASS)
		_box(x, 9, 1, 2, INK)
	if on:
		for x in [28, 38]:
			for i in 5:
				_box(x + 4 - i, -19 + i, 3, 2, CREAM)
				_box(x + 6 - i, -15 + i, 3, 2, CREAM)
		_box(28, -15, 16, 1, CREAM)
