class_name Kitchen
extends Control

# Everything is measured in source pixels from a fixed point above the table.
const CENTER := Vector2(80, 68)
const SHADE := Vector2(80, 39)
const REFLECTION := Vector2(24, 22)
const RADIATOR := Vector2(134, 82)
const MARKS := Vector2i(149, 32)
const OUTGOING_MS := [0, 400]
const INCOMING_MS := [1200, 1600, 2000]
const SUGAR_MS := 550
const TRAVEL_MS := 600
const REPLY_END_MS := 2600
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

var inspecting := false:
	set(value):
		if inspecting != value:
			inspecting = value
			queue_redraw()

var knock: bool = false:
	set(value):
		if knock != value:
			knock = value
			_knock_tick = _tick
			queue_redraw()

var _knock_tick := 0
var _animation_ms := 0
var _spoon_start_ms := -1
var _preview := ""
var _sugar_start_ms := -1
var _sugar_used := false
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
		_sugar_start_ms = -1
		_spoon_start_ms = -1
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


func sugar(used: bool) -> void:
	if used == _sugar_used:
		return
	_sugar_used = used
	_sugar_start_ms = _animation_ms if used and _manual and not _reduced else -1
	queue_redraw()


func start_spoon() -> void:
	_spoon_start_ms = -1 if _reduced else _animation_ms
	queue_redraw()


func animate_at(ms: int) -> void:
	var moved := floori(ms / 50.0) != floori(_animation_ms / 50.0)
	_animation_ms = ms
	if _spoon_start_ms >= 0 and (ms < _spoon_start_ms or ms >= _spoon_start_ms + REPLY_END_MS):
		_spoon_start_ms = -1
		queue_redraw()
	if _sugar_start_ms >= 0 and (ms < _sugar_start_ms or ms >= _sugar_start_ms + SUGAR_MS):
		_sugar_start_ms = -1
		queue_redraw()
	if moved and not _reduced and (_bulb or _spoon or _sugar_start_ms >= 0 or _guiding()):
		queue_redraw()


func _reply_ms() -> int:
	# Ownership persists, the first exchange only plays on purchase.
	if _spoon_start_ms < 0 or _reduced:
		return REPLY_END_MS
	return _animation_ms - _spoon_start_ms


func upgrades(bulb: bool, spoon: bool, echo: bool) -> void:
	if not spoon:
		_spoon_start_ms = -1
	if bulb != _bulb or spoon != _spoon or echo != _echo:
		_bulb = bulb
		_spoon = spoon
		_echo = echo
		queue_redraw()


func lamp_center() -> Vector2:
	return _origin() + SHADE * _zoom()


func reflection_center() -> Vector2:
	# Leave room for half of the touch target and the gap beside the shade.
	var light := _origin() + REFLECTION * _zoom()
	var right := lamp_center().x - lamp_size().x * 0.5 - 32
	return Vector2(clampf(light.x, 24, right), clampf(light.y, 24, size.y - 24))


func lamp_size() -> Vector2:
	return (Vector2(54, 52) * _zoom()).max(Vector2(48, 48))


func has_marks() -> bool:
	return _spoon and _reply_ms() >= REPLY_END_MS


func mark_bounds() -> Rect2:
	var corner := Vector2(MARKS) - Vector2(6, 9)
	return Rect2(_origin() + corner * _zoom(), Vector2(12, 19) * _zoom())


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


func preview_product(id: String) -> void:
	if id != _preview:
		_preview = id
		queue_redraw()


func _guiding() -> bool:
	return _stage == GameState.AUTOMATED and not _spoon and not _solved


func _draw() -> void:
	draw_set_transform(_origin(), 0.0, Vector2.ONE * _zoom())
	# Cover both margins, including the odd pixel left by a floored origin.
	var margin := ((size * 0.5).ceil() / _zoom() - CENTER).ceil().max(Vector2.ZERO)
	_room(int(margin.x), int(margin.y))
	_window()
	if _bulb or _preview == "bulb":
		_wall_light()
	_clock()
	_radiator()
	_lamp(int(margin.y))
	if _guiding():
		_shadow()
		_pipe_cue()
		draw_set_transform(_origin() + Vector2(10, 0) * _zoom(), 0.0, Vector2.ONE * _zoom())
	_ghost()
	if _guiding():
		draw_set_transform(_origin(), 0.0, Vector2.ONE * _zoom())
	_nina()
	_table()
	_tea()
	_cat()
	if _spoon:
		_tapping_spoon()
	elif _preview == "spoon":
		_rounded(134, 58, 8, 11, INK)
		_rounded(135, 59, 6, 9, MINT)
		for i in 12:
			_block(136 - floori(i / 3.0), 68 + i, 3, 1, INK)
			_block(137 - floori(i / 3.0), 68 + i, 1, 1, LIGHT)
		_spark(131, 61, GOLD)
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
	if _solved:
		_reflection()


func _windows_at_night() -> void:
	_block(18, 30, 12, 31, INK)
	_block(20, 29, 8, 2, INK)
	for i in range(5):
		_block(22, 32 + 6 * i, 5, 3, GOLD)
		_block(22, 32 + 6 * i, 5, 1, BUTTER)


func _reflection() -> void:
	# A double frame above the roof sets the sixth light apart from the five panes.
	var x := int(REFLECTION.x)
	var y := int(REFLECTION.y)
	_rounded(x - 8, y - 8, 17, 17, INK)
	_rounded(x - 7, y - 7, 15, 15, MINT)
	_rounded(x - 5, y - 5, 11, 11, INK)
	_rounded(x - 4, y - 4, 9, 9, TEAL)
	_block(x - 3, y - 3, 7, 7, LIGHT)
	_spark(x - 9, y - 2, LIGHT)
	_spark(x + 7, y - 6, LIGHT)
	if not inspecting:
		return
	# On the other side of the glass, a copper riser runs past the second floor.
	_block(34, 13, 17, 23, INK)
	_block(35, 14, 9, 21, BLUE)
	for post in [36, 40]:
		_block(post, 19, 2, 10, LIGHT)
	_block(45, 13, 5, 23, WINE)
	_block(46, 13, 3, 23, CORAL)
	for band in [17, 26]:
		_rounded(43, band, 9, 6, INK)
		_block(44, band + 1, 7, 4, MINT)
		_block(45, band + 2, 5, 1, LIGHT)
	_block(20, 49, 9, 5, MINT)
	_block(22, 50, 5, 3, LIGHT)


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


func _wall_light() -> void:
	var shining := _reduced or _animation_ms % 1000 < 350
	var light := Color("#ffcf4f96") if shining else Color("#ffcf4f64")
	for step in range(12):
		_block(131 - 2 * step, 22 + 4 * step, 16 + 2 * step, 4, light)
	_rounded(134, 11, 10, 12, INK)
	_rounded(135, 12, 8, 9, GOLD)
	_rounded(132, 16, 13, 12, WINE)
	_rounded(133, 17, 11, 10, LIGHT if shining else BUTTER)
	_block(134, 23, 9, 2, BUTTER)
	_rounded(130, 13, 17, 8, INK)
	_block(132, 14, 13, 5, TEAL)
	_block(133, 14, 5, 3, MINT)
	_block(131, 18, 15, 2, GOLD)
	if shining:
		_spark(130, 25, LIGHT)
		_spark(145, 26, LIGHT)
		_block(137, 28, 2, 3, GOLD)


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
	if knock or (_solved and not _spoon):
		var rise := 0 if _reduced or not knock else clampi(_tick - _knock_tick, 0, 6) * 5
		for y in [46, 54]:
			_rounded(142, y - rise, 18, 6, TEAL)
			_rounded(143, y - rise + 1, 16, 4, MINT)
			_block(146, y - rise + 2, 10, 2, LIGHT)


func _pipe_wave(age: int, upward: bool) -> void:
	if age < 0 or age >= TRAVEL_MS:
		return
	var travel := roundi(49.0 * age / TRAVEL_MS)
	var y := 62 - travel if upward else 13 + travel
	var edge := WINE if upward else TEAL
	_rounded(141, y - 3, 17, 7, edge)
	_rounded(142, y - 2, 15, 5, GOLD if upward else MINT)
	_block(144, y - 1, 10, 2, LIGHT)
	for i in 3:
		_block(146 + i, y + ((-5 - i) if upward else (4 + i)), 6 - i * 2, 2, edge)


func _tapping_spoon() -> void:
	var age := _reply_ms()
	var hit := _reduced or _animation_ms % 1000 < 200
	if age < REPLY_END_MS:
		hit = false
		for start: int in OUTGOING_MS:
			var since := age - start
			_pipe_wave(since, true)
			hit = hit or (since >= 0 and since < 150)
		for start: int in INCOMING_MS:
			_pipe_wave(age - start, false)
	else:
		# The dents echo the two slots. Rivets recall the two outgoing and three return knocks.
		for i in 2:
			var y := MARKS.y - 9 + i * 10
			_rounded(MARKS.x - 6, y, 12, 9, INK)
			_rounded(MARKS.x - 5, y + 1, 10, 7, GOLD if i == 0 else MINT)
			_block(MARKS.x - 4, y + 2, 8, 4, WINE)
			for j in 2 + i:
				_block(MARKS.x - 2 - i * 2 + j * 3, y + 3, 2, 2, LIGHT)
		_spark(141, MARKS.y - 8, TEAL)
	var tilt := 2 if hit else -1
	for step in 6:
		var x := 135 + step * tilt
		_block(x, 83 - step * 3, 4, 4, INK)
		_block(x + 1, 83 - step * 3, 2, 3, ICE)
	var head := 136 + tilt * 5
	_rounded(head - 4, 60, 9, 12, INK)
	_rounded(head - 3, 61, 7, 9, LIGHT)
	_rounded(head - 2, 62, 5, 7, ICE)
	_block(head - 1, 63, 2, 3, LIGHT)
	if hit:
		_spark(143, 56, INK)
		_spark(138, 61, GOLD)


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


func _shadow() -> void:
	# The switch springs back at 350 ms. Its shadow keeps swinging towards the pipe.
	var phase := _animation_ms % 1000
	var swing := 1.0 if _reduced else sin((phase - 350) * TAU / 1000.0)
	var reach := 10 + roundi(swing * 3)
	for step in 8:
		_block(99 + roundi(step * reach / 8.0), 42 + step * 2, 3, 3, VIOLET)
	var x := 100 + reach
	_rounded(x - 5, 55, 11, 11, VIOLET)
	_rounded(x - 4, 56, 9, 9, INK)
	for i in 3:
		_block(x - 3 + i, 59 + i, 2, 1, LILAC)
		_block(x + 2 - i, 59 + i, 2, 1, LILAC)


func _pipe_cue() -> void:
	_block(65, 72, 57, 5, WINE)
	_block(66, 73, 55, 3, CORAL)
	_block(67, 73, 54, 1, BUTTER)
	for x in [65, 84]:
		_block(x, 71, 5, 7, WINE)
		_block(x + 1, 72, 3, 5, PEACH)
		_block(x + 1, 72, 3, 1, LIGHT)
	if knock:
		return
	var echo := _reduced or _animation_ms % 1000 >= 600
	for y in [MARKS.y - 8, MARKS.y + 2]:
		_rounded(MARKS.x - 6, y, 12, 7, INK)
		_block(MARKS.x - 5, y + 1, 10, 5, GOLD if echo else PEACH)
		_block(MARKS.x - 4, y + 2, 8, 2, LIGHT)
	if echo:
		_spark(MARKS.x - 9, MARKS.y - 2, RED)
		_spark(MARKS.x - 6, MARKS.y + 12, RED)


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
	var hand_y := 70 if surprise or _guiding() else 76
	_rounded(47, hand_y, 9, 7, WINE)
	_rounded(48, hand_y + 1, 7, 5, Color("#ffbb8d"))
	if _guiding():
		_block(54, 71, 12, 4, WINE)
		_block(53, 72, 12, 2, Color("#ffbb8d"))
		_spark(66, 67, RED)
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


func _cup_shadows() -> void:
	var phase := _animation_ms % 1000
	var right := 9 if _reduced or phase < 350 else 4
	var left := 14 if _reduced or (phase >= 250 and phase < 600) else 7
	for i in 5:
		var edge := 79 - roundi(i * left / 4.0)
		_block(edge, 90 + i, 11, 2, VIOLET)
		_block(77 + roundi(i * right / 4.0), 90 + i, 12, 2, WOOD)
	_block(76 - left, 93, 4, 2, VIOLET)
	_block(77 - left, 95, 4, 1, VIOLET)


func _tea() -> void:
	var answered := has_marks()
	if _solved or answered:
		_cup(30, true, _solved and answered)
	if _bulb:
		_cup_shadows()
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
		_sugar_dish()
		_rounded(85, 91, 23, 14, INK)
		_rounded(86, 92, 21, 12, PAPER)
		for i in range(5):
			_block(87 + i * 2, 93 + i, 2, 1, TEAL)
			_block(104 - i * 2, 93 + i, 2, 1, TEAL)
		_block(94, 97, 5, 4, RED)
		_block(95, 97, 3, 2, CORAL)


func _sugar_dish() -> void:
	_rounded(64, 91, 14, 5, TEAL)
	_block(65, 92, 12, 2, ICE)
	for x in [66, 70]:
		_block(x, 89, 3, 4, WOOD)
		_block(x, 89, 3, 3, LIGHT)
	var t := 1.0 if _sugar_used else 0.0
	if _sugar_start_ms >= 0:
		t = float(_animation_ms - _sugar_start_ms) / SUGAR_MS
	if t == 1.0:
		_block(77, 80, 9, 2, TEAL)
	var cube_x := roundi(lerpf(74, 80, t))
	var cube_y := roundi(lerpf(89, 78, t) - 64 * t * (1.0 - t))
	_block(cube_x, cube_y, 3, 4, WOOD)
	_block(cube_x, cube_y, 3, 3, LIGHT)


func _cup(x: int, empty: bool, turned := false) -> void:
	_rounded(x - 3, 88, 18, 5, WOOD)
	_block(x - 2, 89, 16, 2, PAPER)
	var handle := x - 4 if turned else x + 10
	_rounded(handle, 81, 7, 7, INK)
	_block(handle + 1, 83, 4, 3, GOLD)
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
	_rounded(99, 121, 7, 4, PAPER)
	for x in [117, 121]:
		_block(x, 109, 2, 5, VIOLET)
	if _spoon and _reply_ms() >= INCOMING_MS[0] + TRAVEL_MS:
		_rounded(113, 109, 7, 14, INK)
		_block(115, 111, 3, 9, VIOLET)
		_rounded(109, 104, 10, 9, INK)
		_rounded(110, 105, 8, 7, PAPER)
		_block(113, 105, 1, 3, ROSE)
		_block(116, 106, 1, 2, ROSE)
	else:
		_rounded(109, 121, 7, 4, PAPER)
