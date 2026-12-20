class_name Kitchen
extends Control

# Everything is measured in source pixels from a fixed point above the table.
const CENTER := Vector2(80, 68)
const SHADE := Vector2(80, 39)
const RADIATOR := Vector2(134, 82)
const INK := Color("#483464")
const WINE := Color("#833e59")
const RED := Color("#cd5059")
const CORAL := Color("#ff7166")
const PEACH := Color("#ffa375")
const GOLD := Color("#ffc574")
const BUTTER := Color("#ffe39a")
const PAPER := Color("#fff0d0")
const LIGHT := Color("#fffde8")
const ROSE := Color("#eea091")
const WOOD := Color("#aa575b")
const SKY := Color("#65ceff")
const BLUE := Color("#4772c6")
const VIOLET := Color("#7952a0")
const LILAC := Color("#bc98ff")
const ICE := Color("#beeaff")
const MINT := Color("#99e5d2")
const TEAL := Color("#389493")

var knock: bool = false:
	set(value):
		if knock != value:
			knock = value
			_knock_tick = _tick
			queue_redraw()

var _knock_tick := 0
var _bulb := false
var _spoon := false
var _echo := false
var _stage := 0
var _lit := false
var _manual := false
var _ready_to_buy := false
var _heat := 0.0
var _solved := false
var _letter := false
var _reduced := false
var _elapsed := 0.0
var _tick := 0


func present(stage: int, lit: bool, solved: bool, letter: bool, reduced: bool) -> void:
	if [_stage, _lit, _solved, _letter, _reduced] == [stage, lit, solved, letter, reduced]:
		return
	_stage = stage
	_lit = lit
	_solved = solved
	_letter = letter
	_reduced = reduced
	if reduced:
		_tick = 0
		_elapsed = 0.0
	queue_redraw()


func feedback(manual: bool, ready_to_buy: bool, level: float) -> void:
	var heat := snappedf(clampf(level, 0.0, 1.0), 0.05)
	if _manual == manual and _ready_to_buy == ready_to_buy and _heat == heat:
		return
	_manual = manual
	_ready_to_buy = ready_to_buy
	_heat = heat
	queue_redraw()


func upgrades(bulb: bool, spoon: bool, echo: bool) -> void:
	if bulb != _bulb or spoon != _spoon or echo != _echo:
		_bulb = bulb
		_spoon = spoon
		_echo = echo
		queue_redraw()


func lamp_center() -> Vector2:
	return _origin() + SHADE * _zoom()


func lamp_size() -> Vector2:
	return (Vector2(54, 52) * _zoom()).max(Vector2(48, 48))


func radiator_center() -> Vector2:
	return _origin() + RADIATOR * _zoom()


func _zoom() -> float:
	return maxf(1, floorf(minf(size.x / 150.0, size.y / 116.0) * 4.0) / 4.0)


func _origin() -> Vector2:
	return (size * 0.5 - CENTER * _zoom()).floor()


func _process(delta: float) -> void:
	if _reduced:
		return
	_elapsed += delta
	var next := floori(_elapsed * 6.0)
	if next != _tick:
		_tick = next
		queue_redraw()


func _draw() -> void:
	draw_set_transform(_origin(), 0.0, Vector2.ONE * _zoom())
	# Cover both margins, including the odd pixel left by a floored origin.
	var margin := ((size * 0.5).ceil() / _zoom() - CENTER).ceil().max(Vector2.ZERO)
	_room(int(margin.x), int(margin.y))
	_window()
	_clock()
	_radiator()
	_lamp(int(margin.y))
	_ghost()
	_nina()
	_table()
	_tea()
	_cat()
	if _spoon:
		_block(138, 64, 2, 18, INK)
		_rounded(135, 59, 8, 10, WINE)
		_rounded(136, 60, 6, 8, LIGHT)
		_block(137, 62, 3, 5, ICE)
	if _echo:
		_rounded(8, 71, 16, 11, INK)
		_rounded(9, 72, 14, 9, MINT)
		for i in 3:
			_block(12 + i * 3, 75 - i, 2, 3 + i * 2, TEAL)


func _block(x: int, y: int, width: int, height: int, paint: Color) -> void:
	draw_rect(Rect2(x, y, width, height), paint)


func _rounded(x: int, y: int, width: int, height: int, paint: Color) -> void:
	_block(x + 2, y, width - 4, height, paint)
	_block(x + 1, y + 1, width - 2, height - 2, paint)
	_block(x, y + 2, width, height - 4, paint)


func _spark(x: int, y: int, paint: Color) -> void:
	_block(x - 1, y, 3, 1, paint)
	_block(x, y - 2, 1, 5, paint)


func _room(overhang: int, extra: int) -> void:
	var length := 160 + overhang * 2
	_block(-overhang, -extra, length, 136 + extra * 2, PAPER)
	for x in range(-overhang, 161 + overhang, 14):
		_block(x, -extra, 3, 72 + extra, Color("#ffe4b9"))
		for y in range(3 - extra, 72, 14):
			_block(x + 7, y, 1, 3, Color("#ffd097"))
			_block(x + 6, y + 1, 3, 1, Color("#ffd097"))
	_block(-overhang, -extra, length, 6, ROSE)
	_block(-overhang, 2 - extra, length, 3, PEACH)
	_block(-overhang, 6 - extra, length, 1, BUTTER)
	_block(-overhang, 71, length, 32, ROSE)
	for x in range(-overhang, 161 + overhang, 10):
		_block(x, 74, 8, 24, Color("#ffc295"))
		_block(x, 74, 1, 24, BUTTER)
	_block(-overhang, 70, length, 2, WOOD)
	_block(-overhang, 72, length, 1, GOLD)
	_block(-overhang, 98, length, 5, WINE)
	_block(-overhang, 99, length, 3, WOOD)
	_block(-overhang, 103, length, 33 + extra, Color("#e58d6f"))
	for row in range(104, 136 + extra, 9):
		_block(-overhang, row, length, 1, WOOD)
		_block(-overhang, row + 1, length, 1, PEACH)
		for x in range(-overhang + row % 41, 161 + overhang, 51):
			_block(x, row, 1, 9, WOOD)
			_block(x + 4, row + 6, 9, 1, ROSE)
			_block(x + 13, row + 3, 19, 1, PEACH)
	_rug()


func _rug() -> void:
	_rounded(11, 114, 139, 24, WOOD)
	_rounded(11, 112, 139, 24, WINE)
	_rounded(13, 114, 135, 20, CORAL)
	_rounded(15, 116, 131, 16, GOLD)
	_rounded(16, 117, 129, 14, RED)
	for x in range(20, 144, 8):
		_spark(x, 124, PEACH)
		_block(x + 3, 119, 2, 1, PEACH)
		_block(x + 3, 128, 2, 1, PEACH)


func _window() -> void:
	_rounded(7, 9, 50, 57, ROSE)
	_block(8, 8, 47, 56, INK)
	_block(9, 9, 45, 54, GOLD)
	_block(11, 11, 41, 50, WINE)
	_block(12, 12, 39, 48, Color("#473d90"))
	_block(12, 30, 39, 30, Color("#6353b1"))
	_block(12, 36, 39, 24, BLUE)
	_rounded(36, 15, 10, 10, BUTTER)
	_rounded(39, 13, 10, 10, Color("#473d90"))
	_spark(25, 16, LIGHT)
	_spark(44, 30, ICE)
	for i in range(5):
		var h := 10 + (i * 17) % 12
		var x := 13 + 7 * i
		_block(x, 60 - h, 7, h, Color("#484084"))
		_block(x + 2, 59 - h, 1, 3, INK)
		for j in range(3):
			_block(x + 2 + j % 2 * 3, 58 - j * 4, 2, 2, SKY)
	for i in range(14):
		var drop := (i * 11 + _tick * 2) % 42
		_block(14 + i * 7 % 35 + (i % 3), 13 + drop, 1, 3, Color("#acdfff97"))
	_block(31, 11, 3, 50, WINE)
	_block(31, 11, 2, 50, PAPER)
	_block(11, 28, 41, 3, WINE)
	_block(11, 28, 41, 2, PAPER)
	_block(5, 62, 53, 5, WINE)
	_block(5, 62, 53, 2, LIGHT)
	_block(6, 64, 51, 2, GOLD)
	_windows_at_night()
	_curtains()


func _windows_at_night() -> void:
	_block(18, 30, 12, 31, INK)
	_block(20, 29, 8, 2, INK)
	for i in range(5):
		_block(22, 32 + 6 * i, 5, 3, GOLD)
		_block(22, 32 + 6 * i, 5, 1, BUTTER)
	if _solved:
		_rounded(19, 20, 11, 10, MINT)
		_rounded(20, 21, 9, 8, INK)
		_rounded(21, 22, 7, 6, MINT)
		_block(22, 23, 5, 4, LIGHT)


func _curtains() -> void:
	_rounded(4, 5, 55, 4, WOOD)
	for i in range(10):
		_block(7 + 5 * i, 7, 4, 6 - i % 2, CORAL)
		_block(7 + 5 * i, 12 - i % 2, 4, 1, WINE)
	for y in range(13, 60, 3):
		var width := 5 + floori(absf(39 - y) * 0.33)
		_block(5, y, width, 3, RED)
		_block(5, y, width - 2, 3, CORAL)
		_block(7, y, 1, 3, PEACH)
		if y % 2 == 0:
			_block(5 + floori(width * 0.5), y, 1, 1, PAPER)
	_block(4, 38, 8, 3, GOLD)
	_block(5, 41, 6, 1, WINE)


func _clock() -> void:
	_rounded(108, 13, 19, 23, WINE)
	_rounded(106, 14, 23, 20, WINE)
	_rounded(107, 15, 21, 17, CORAL)
	_rounded(109, 13, 17, 21, CORAL)
	_rounded(110, 16, 15, 15, LIGHT)
	_rounded(109, 18, 17, 11, LIGHT)
	_block(117, 16, 1, 2, RED)
	_block(110, 23, 2, 1, RED)
	_block(117, 29, 1, 2, RED)
	_block(117, 23, 6, 2, INK)
	_block(116, 23, 2, 6, INK)
	_block(115, 28, 1, 2, INK)
	_block(132, 31, 13, 17, ROSE)
	_block(131, 30, 13, 16, LIGHT)
	_block(134, 30, 7, 2, GOLD)
	_block(135, 33, 5, 5, LILAC)
	for i in range(3):
		_block(133, 40 + i * 2, 9 - i, 1, ROSE)


func _radiator() -> void:
	_block(149, -ceili(size.y), 6, ceili(size.y) + 99, WINE)
	_block(150, -ceili(size.y), 4, ceili(size.y) + 99, CORAL)
	_block(151, -ceili(size.y), 1, ceili(size.y) + 99, PEACH)
	for y in [13, 60, 89]:
		_block(147, y, 10, 5, WINE)
		_block(148, y + 1, 8, 2, PEACH)
	_block(126, 74, 25, 15, WINE)
	_block(126, 77, 25, 9, ROSE)
	for x in range(120, 146, 6):
		_rounded(x, 68, 7, 29, WINE)
		_rounded(x + 1, 69, 5, 26, PEACH)
		_block(x + 2, 71, 2, 20, PAPER)
	if knock or _solved:
		var rise := 0 if _reduced or not knock else clampi(_tick - _knock_tick, 0, 6) * 5
		for y in [46, 54]:
			_rounded(142, y - rise, 18, 6, TEAL)
			_rounded(143, y - rise + 1, 16, 4, MINT)
			_block(146, y - rise + 2, 10, 2, LIGHT)


func _warmth() -> float:
	if _reduced:
		return 1.0 if _manual else 0.0
	return _heat


func _lamp(extra: int) -> void:
	var bright := _lit or _manual or _stage >= 3
	var warmth := _warmth()
	var glow := Color("#ffd05988") if _lit or _manual else Color("#ffcd5844")
	glow = glow.lerp(Color("#ffb53dc4"), warmth)
	for step in range(14):
		var radius := 19 + step + (step if _lit or _manual else 0) + roundi(step * warmth * 0.4)
		_block(80 - radius, 42 + step * 3, radius * 2, 3, glow)
		_block(69 - step, 42 + step * 3, 22 + step * 2, 3, Color("#fff9d862"))
	_block(78, -extra, 4, 21 + extra, INK)
	_block(79, -extra, 1, 21 + extra, WOOD)
	_rounded(69, -extra, 22, 6, WINE)
	_rounded(73, 3 - extra, 14, 5, WOOD)
	_block(71, 1 - extra, 18, 2, GOLD)
	# The ceiling mount and hit target stay fixed while the shade gives under a tap.
	var dip := 2 if _manual and not _reduced else 0
	if dip > 0:
		draw_set_transform(_origin() + Vector2.DOWN * dip * _zoom(), 0.0, Vector2.ONE * _zoom())
	_rounded(73, 14, 14, 10, INK)
	_block(75, 16, 10, 4, GOLD)
	_block(76, 16, 3, 4, LIGHT)
	_rounded(72, 36, 16, 13, WINE)
	_rounded(73, 37, 14, 11, LIGHT if bright else BUTTER)
	_block(75, 45, 10, 2, LIGHT)
	_pull_switch()
	_shade(bright)
	if _bulb:
		_block(64, 42, 2, 4, INK)
		_rounded(60, 45, 10, 10, WINE)
		_rounded(61, 46, 8, 8, BUTTER)
		_spark(65, 50, LIGHT)
	_block(79, 51, 2, 5, GOLD)
	for offset in 3:
		_block(72 - offset, 50 + offset, 2, 2, GOLD)
		_block(86 + offset, 50 + offset, 2, 2, GOLD)
	if _manual:
		_block(94, 64, 2, 4, INK)
		for i in 3:
			_block(89 - i, 62 + i, 2, 2, INK)
			_block(100 + i, 62 + i, 2, 2, INK)
	if dip > 0:
		draw_set_transform(_origin(), 0.0, Vector2.ONE * _zoom())
	if _lit or _manual:
		_spark(59, 22, RED)
		_spark(99, 22, RED)
		_spark(75, 61, LIGHT)
		_spark(88, 66, LIGHT)


func _shade(bright: bool) -> void:
	# Stacked bands keep the enamel continuous from cap to rolled rim.
	const WIDTHS := [9, 13, 16, 18, 20, 21, 22, 22, 23]
	for i in WIDTHS.size():
		var w: int = WIDTHS[i]
		_block(80 - w, 20 + i * 2, 2 * w, 2, INK)
	for i in WIDTHS.size():
		var w: int = WIDTHS[i]
		var y := 21 + i * 2
		_block(82 - w, y, 2 * w - 4, 2, RED)
		_block(82 - w, y, 2 * w - 7, 2, CORAL)
		_block(84 - w, y, 4, 2, PEACH)
	_block(71, 23, 5, 2, LIGHT)
	_block(67, 25, 4, 2, LIGHT)
	_block(65, 27, 3, 3, LIGHT)
	_rounded(55, 36, 50, 7, INK)
	_block(57, 37, 46, 4, RED)
	_block(58, 37, 42, 2, PEACH)
	_block(60, 40, 40, 2, LIGHT if bright else GOLD)
	_block(60, 37, 10, 2, LIGHT)


func _pull_switch() -> void:
	var y := 51 if not _lit or _reduced or _manual else 53
	_block(94, 40, 3, y - 38, INK)
	for step in range(43, y, 3):
		_block(94, step, 2, 1, GOLD)
		_block(95, step + 1, 2, 1, GOLD)
	_rounded(89, y - 1, 13, 13, INK)
	_rounded(90, y, 11, 10, RED)
	_rounded(90, y, 11, 8, CORAL)
	_block(92, y, 7, 1, PEACH)
	for i in 3:
		_block(92 + i, y + 3 + i, 2, 2, LIGHT)
		_block(97 - i, y + 3 + i, 2, 2, LIGHT)


func _ghost() -> void:
	var bounce := 0 if _reduced else roundi(sin(_tick * 0.45) * 2)
	var y := 48 + bounce
	# A ribbon of receipt paper trailing behind Vera.
	_block(119, y + 10, 14, 4, SKY)
	_block(132, y + 8, 6, 4, SKY)
	_block(137, y + 5, 3, 4, SKY)
	_block(125, y + 11, 6, 2, LIGHT)
	_rounded(107, y, 16, 17, VIOLET)
	_rounded(108, y + 1, 14, 15, ICE)
	_rounded(109, y + 1, 12, 12, LIGHT)
	_block(110, y + 5, 2, 4, INK)
	_block(116, y + 5, 2, 4, INK)
	_block(113, y + 9, 2, 1, INK)
	_block(119, y + 9, 2, 1, ROSE)
	_block(107, y + 11, 16, 3, SKY)
	for x in range(109, 123, 5):
		_block(x, y + 15, 3, 3, VIOLET)
		_block(x, y + 14, 3, 3, ICE)
	_spark(103, y + 3, VIOLET)


func _nina() -> void:
	var surprise := _stage == 1
	var y := 46 if surprise else 49
	# Chair, robe and broad contrasting lapels.
	_rounded(21, 60, 33, 42, WINE)
	_rounded(23, 62, 29, 36, PEACH)
	_block(25, 99, 5, 15, WINE)
	_rounded(27, 68, 36, 22, INK)
	_rounded(29, 69, 32, 20, VIOLET)
	_rounded(33, 69, 27, 20, LILAC)
	for i in range(5):
		_block(39 + i * 2, 70 + 2 * i, 5, 3, PAPER)
		_block(54 - i, 70 + 2 * i, 3, 3, PAPER)
	_block(45, 70, 9, 3, ROSE)
	_face(y, surprise)
	_rounded(32, 73, 17, 10, INK)
	_rounded(33, 74, 15, 8, LILAC)
	_block(35, 75, 7, 2, Color("#e8cbff"))
	_block(44, 75, 3, 7, PAPER)
	var hand_y := 70 if surprise else 76
	_rounded(47, hand_y, 9, 7, WINE)
	_rounded(48, hand_y + 1, 7, 5, Color("#ffbb8d"))
	if surprise:
		_block(63, 46, 2, 5, RED)
		_block(63, 53, 2, 2, RED)
		_block(66, 45, 2, 3, RED)


func _face(y: int, surprise: bool) -> void:
	var bun := y - (12 if surprise else 10)
	_rounded(30, bun, 15, 13, INK)
	_rounded(31, bun + 1, 13, 11, Color("#baa1d5"))
	_rounded(33, bun + 1, 10, 7, PAPER)
	_block(36, bun + 2, 5, 1, LIGHT)
	_block(32, y - 3, 13, 3, RED)
	_rounded(30, y, 28, 19, INK)
	_rounded(33, y - 3, 20, 24, INK)
	_rounded(31, y + 1, 26, 17, Color("#b895c6"))
	_rounded(33, y - 2, 20, 18, Color("#e7d3e2"))
	_rounded(36, y + 5, 23, 17, WINE)
	_rounded(37, y + 6, 21, 15, Color("#ffbf94"))
	_rounded(36, y, 20, 6, PAPER)
	_rounded(33, y + 2, 11, 8, PAPER)
	_block(36, y + 1, 8, 1, LIGHT)
	_rounded(33, y + 12, 6, 6, WINE)
	_block(34, y + 13, 4, 4, ROSE)
	_block(35, y + 17, 2, 2, GOLD)
	_block(41, y + 16, 5, 2, CORAL)
	_block(55, y + 16, 3, 2, CORAL)
	_block(37, y + 10, 22, 2, INK)
	for x in [40, 51]:
		_block(x + 2, y + (5 if surprise else 6), 4, 1, INK)
		_rounded(x, y + 8, 9, 8, INK)
		_rounded(x + 1, y + 9, 7, 6, LIGHT)
		if surprise:
			_block(x + 4, y + 9, 3, 3, INK)
			_block(x + 4, y + 9, 1, 1, LIGHT)
		elif _tick % 28 == 21:
			_block(x + 2, y + 12, 5, 1, INK)
		else:
			var gaze_y := y + 9 if _stage == 0 else y + 10
			_block(x + 5, gaze_y, 3, 4, INK)
			_block(x + 5, gaze_y, 1, 1, LIGHT)
	_block(49, y + 14, 3, 2, PEACH)
	_block(50, y + 15, 3, 1, RED)
	_block(49, y + 18, 3, 2 if surprise else 1, INK)
	if _stage >= 2:
		_block(48, y + 17, 1, 1, INK)
		_block(52, y + 17, 1, 1, INK)


func _table() -> void:
	_rounded(24, 117, 110, 6, WINE)
	for x in [33, 113]:
		_block(x, 101, 9, 20, WINE)
		_block(x + 1, 103, 6, 15, WOOD)
		_block(x + 1, 111, 2, 6, PEACH)
	_rounded(22, 79, 111, 30, WINE)
	_block(24, 80, 107, 17, PEACH)
	_block(24, 97, 107, 10, CORAL)
	for x in range(25, 129, 10):
		_block(x, 80, 5, 17, Color("#ffd397"))
		_block(x, 97, 5, 10, PEACH)
	for y in range(83, 106, 7):
		_block(24, y, 107, 3, Color("#ffe4bd83"))
	for x in range(24, 130, 9):
		_rounded(x, 105, 8, 6, WINE)
		_rounded(x, 104, 8, 6, PAPER)
		_block(x + 3, 106, 2, 2, ROSE)
	var warmth := _warmth()
	var radius := (44 if _lit or _manual else 33) + roundi(5 * warmth)
	var rim := GOLD.lerp(PEACH, warmth)
	_rounded(80 - radius, 83, radius * 2, 10, rim)
	_rounded(84 - radius, 81, radius * 2 - 8, 14, rim)
	_rounded(88 - radius, 83, radius * 2 - 16, 10, BUTTER.lerp(LIGHT, warmth))
	if _lit or _manual:
		_rounded(54, 85, 52, 6, LIGHT)
		_spark(45, 84, LIGHT)
		_spark(117, 91, LIGHT)


func _tea() -> void:
	if _solved:
		_cup(30, true)
	_cup(52, false)
	_cup(75 if _stage >= 2 else 88, true)
	if knock:
		_block(61, 70, 2, 7, INK)
		_block(60, 68, 4, 4, WOOD)
		_spark(67, 71, LIGHT)
	elif _lit or _manual:
		_block(61, 81, 9, 1, INK)
		_block(68, 80, 4, 2, WOOD)
	else:
		_block(60, 74, 1, 8, INK)
		_block(59, 73, 2, 4, WOOD)
	if _stage >= 3:
		_kettle()
	if _letter:
		_rounded(64, 91, 13, 5, TEAL)
		_block(65, 92, 11, 2, ICE)
		for x in [66, 70, 74]:
			_block(x, 89, 3, 4, WOOD)
			_block(x, 89, 3, 3, LIGHT)
		_rounded(85, 91, 23, 14, INK)
		_rounded(86, 92, 21, 12, PAPER)
		for i in range(5):
			_block(87 + i * 2, 93 + i, 2, 1, TEAL)
			_block(104 - i * 2, 93 + i, 2, 1, TEAL)
		_block(94, 97, 5, 4, RED)
		_block(95, 97, 3, 2, CORAL)


func _cup(x: int, empty: bool) -> void:
	_rounded(x - 3, 88, 18, 5, WOOD)
	_block(x - 2, 89, 16, 2, PAPER)
	_rounded(x + 10, 81, 7, 7, INK)
	_block(x + 11, 83, 4, 3, GOLD)
	_rounded(x, 79, 13, 11, INK)
	_rounded(x + 1, 80, 11, 9, ICE if empty else LIGHT)
	_block(x + 2, 80, 9, 2, PAPER if empty else WOOD)
	_block(x + 1, 83, 11, 1, BLUE if empty else CORAL)
	_block(x + 5, 85, 3, 2, BLUE if empty else RED)
	_block(x + 6, 84, 1, 4, BLUE if empty else RED)


func _kettle() -> void:
	_rounded(106, 67, 15, 15, INK)
	_rounded(108, 69, 11, 10, PAPER)
	for i in range(4):
		_block(97 + i * 2, 74 + i * 2, 5, 4, WINE)
		_block(98 + i * 2, 75 + i * 2, 4, 2, CORAL)
	_rounded(103, 75, 20, 15, WINE)
	_rounded(104, 76, 18, 12, CORAL)
	_block(108, 73, 10, 3, INK)
	_block(111, 71, 4, 3, INK)
	_block(106, 78, 3, 5, PAPER)
	_block(105, 85, 16, 1, GOLD)
	for i in range(4):
		_block(96 + (_tick + i) % 3, 70 - i * 3, 2, 3, LIGHT)


func _cat() -> void:
	_rounded(89, 122, 49, 5, WINE)
	_rounded(96, 110, 34, 15, INK)
	_rounded(99, 108, 26, 13, INK)
	_rounded(124, 114, 12, 9, INK)
	_rounded(128, 112, 6, 7, VIOLET)
	_block(98, 104, 4, 8, INK)
	_block(101, 107, 4, 5, INK)
	_block(111, 104, 4, 8, INK)
	_block(108, 107, 4, 5, INK)
	_block(99, 107, 2, 3, CORAL)
	_block(112, 107, 2, 3, CORAL)
	for x in [100, 109]:
		if _ready_to_buy:
			_block(x, 115, 4, 1, GOLD)
			if x == 109:
				_block(x - 1, 114, 6, 3, BUTTER)
				_block(x, 115, 2, 2, INK)
		elif _lit or knock:
			_block(x, 113, 4, 4, BUTTER)
			_block(x + 1, 113, 1, 3, INK)
		else:
			_block(x, 115, 4, 1, GOLD)
	_block(105, 117, 3, 1, ROSE)
	for x in [99, 109]:
		_rounded(x, 121, 7, 4, PAPER)
	for x in [117, 121]:
		_block(x, 109, 2, 5, VIOLET)
