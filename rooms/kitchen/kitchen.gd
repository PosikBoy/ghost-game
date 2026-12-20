extends Control

# Everything is measured in source pixels from a fixed point above the table.
const CENTER := Vector2(80, 68)
const SHADE := Vector2(80, 39)
const BEAT_MS := 500
const OUTGOING_BEATS := 2
const REPLY_BEATS := 3
const LAST_REPLY_MS := (OUTGOING_BEATS + REPLY_BEATS - 1) * BEAT_MS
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

var _spoon := false
var _bulb := false
var _reply_ms := -1
var _phase_ms := 0
var _stage := 0
var _lit := false
var _manual_lit := false
var _ready_to_buy := false
var _intensity := 0
var _from_switch := false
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


func feedback(
	manual_lit: bool, ready_to_buy: bool, intensity: int, from_switch: bool = false
) -> void:
	if (
		_manual_lit == manual_lit
		and _ready_to_buy == ready_to_buy
		and _intensity == intensity
		and _from_switch == from_switch
	):
		return
	_manual_lit = manual_lit
	_ready_to_buy = ready_to_buy
	_intensity = intensity
	_from_switch = from_switch
	queue_redraw()


func upgrades(spoon: bool, bulb: bool, reply_ms: int, elapsed_ms: int) -> void:
	# Keep the waves on the game clock, independent of ambient animation.
	var step := BEAT_MS if _reduced else 25
	var reply := reply_ms - reply_ms % step if spoon and reply_ms >= 0 else -1
	var phase := 0 if _reduced or not (spoon or bulb) else elapsed_ms % 1000 - elapsed_ms % 50
	if _spoon == spoon and _bulb == bulb and _reply_ms == reply and _phase_ms == phase:
		return
	_spoon = spoon
	_bulb = bulb
	_reply_ms = reply
	_phase_ms = phase
	queue_redraw()


func lamp_center() -> Vector2:
	return _origin() + SHADE * _zoom()


func lamp_area() -> Rect2:
	var extent := Vector2(48, 48) * _zoom()
	return Rect2(lamp_center() - extent / 2, extent)


func _zoom() -> float:
	return maxf(1, floorf(minf(size.x / 142.0, (size.y - 100.0) / 128.0)))


func _origin() -> Vector2:
	var zoom := _zoom()
	var x := floorf(size.x * 0.5 - CENTER.x * zoom)
	var y := floorf((size.y - 128 * zoom - 140) * 0.62)
	return Vector2(x, maxf(-8 * zoom, y))


func _process(delta: float) -> void:
	if _reduced:
		return
	_elapsed += delta
	var next := floori(_elapsed * 6.0)
	if next != _tick:
		_tick = next
		queue_redraw()


func _draw() -> void:
	var origin := _origin()
	var zoom := _zoom()
	draw_set_transform(origin, 0.0, Vector2.ONE * zoom)
	var top := floori(-origin.y / zoom)
	var left := floori(-origin.x / zoom)
	var right := ceili((size.x - origin.x) / zoom)
	var bottom := ceili((size.y - origin.y) / zoom)
	_room(left, top, right, bottom)
	_window()
	if _bulb:
		_wall_light()
	_clock()
	var pipe_x := mini(149, right - 7)
	_radiator(top, pipe_x)
	_lamp(maxi(0, -top))
	_ceiling(left, top, right)
	_ghost()
	_nina()
	_table()
	_tea()
	_cat()
	if _spoon:
		_tapping_spoon(pipe_x)
		_pipe_reply(pipe_x)


func _block(x: int, y: int, width: int, height: int, paint: Color) -> void:
	draw_rect(Rect2(x, y, width, height), paint)


func _rounded(x: int, y: int, width: int, height: int, paint: Color) -> void:
	_block(x + 2, y, width - 4, height, paint)
	_block(x + 1, y + 1, width - 2, height - 2, paint)
	_block(x, y + 2, width, height - 4, paint)


func _spark(x: int, y: int, paint: Color) -> void:
	_block(x - 1, y, 3, 1, paint)
	_block(x, y - 2, 1, 5, paint)


func _room(left: int, top: int, right: int, bottom: int) -> void:
	var length := right - left
	_block(left, top, length, bottom - top, PAPER)
	for x in range(left - posmod(left, 14), right, 14):
		_block(x, top, 3, 72 - top, Color("#ffe4b9"))
		for y in range(top - posmod(top, 14) + 3, 70, 14):
			_block(x + 7, y, 1, 3, Color("#ffd097"))
			_block(x + 6, y + 1, 3, 1, Color("#ffd097"))
	_block(left, 71, length, 32, ROSE)
	for x in range(left - posmod(left, 10), right, 10):
		_block(x, 74, 8, 24, Color("#ffc295"))
		_block(x, 74, 1, 24, BUTTER)
	_block(left, 70, length, 2, WOOD)
	_block(left, 72, length, 1, GOLD)
	_block(left, 98, length, 5, WINE)
	_block(left, 99, length, 3, WOOD)
	_block(left, 103, length, bottom - 103, Color("#e58d6f"))
	for row in range(104, bottom, 9):
		_block(left, row, length, 1, WOOD)
		_block(left, row + 1, length, 1, PEACH)
		for x in range(left - posmod(left - row * 2, 51), right, 51):
			_block(x, row, 1, 9, WOOD)
			_block(x + 4, row + 6, 9, 1, ROSE)
			_block(x + 13, row + 3, 19, 1, PEACH)
	_rug()
	if bottom > 150:
		_yarn()


func _ceiling(left: int, top: int, right: int) -> void:
	if top > 0:
		return
	var length := right - left
	_block(left, top, length, 6, WOOD)
	_block(left, top + 1, length, 4, PEACH)
	_block(left, top + 2, length, 1, BUTTER)
	_block(left, top + 6, length, 1, ROSE)
	_rounded(71, top, 18, 7, WINE)
	_block(73, top + 1, 14, 3, GOLD)
	_block(76, top + 6, 8, 3, WOOD)
	if top > -20:
		return
	# A shelf above the clock and a trailing plant above the curtains.
	_block(98, -1, 39, 3, WOOD)
	_block(98, -1, 39, 1, PEACH)
	for x in [102, 129]:
		_block(x, 2, 3, 3, WOOD)
		_rounded(x, -11, 6, 10, WINE)
		_block(x + 1, -8, 4, 6, GOLD)
		_block(x, -11, 6, 2, RED)
		_block(x + 1, -7, 4, 2, PAPER)
	for i in range(3):
		_block(111 + i * 5, -12 - i, 5, 11 + i, INK)
		_block(111 + i * 5, -12 - i, 4, 10 + i, [CORAL, SKY, LILAC][i])
		_block(111 + i * 5, -10 - i, 4, 1, LIGHT)
	for i in range(4):
		var x := 11 + 12 * i
		var drop := 10 + (i * 7) % 12
		_block(x, top + 6, 1, drop, TEAL)
		for n in range(0, drop, 4):
			var leaf := x - 4 if n % 8 == 0 else x
			_rounded(leaf, top + 7 + n, 5, 5, TEAL)
			_block(leaf + 1, top + 8 + n, 2, 2, MINT)


func _yarn() -> void:
	_block(32, 148, 18, 2, WOOD)
	_block(45, 146, 12, 1, WINE)
	_block(57, 145, 7, 1, WINE)
	_block(64, 144, 5, 1, WINE)
	_block(69, 145, 2, 1, WINE)
	_rounded(33, 137, 13, 12, INK)
	_rounded(34, 138, 11, 10, VIOLET)
	for i in range(4):
		_block(35 + i, 140 + i * 2, 4, 1, LILAC)
		_block(41 - i, 139 + i, 3, 1, Color("#e8cbff"))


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


func _wall_light() -> void:
	var shining := _reduced or _phase_ms < 350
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


func _radiator(top: int, pipe_x: int) -> void:
	_block(pipe_x, top, 6, 99 - top, WINE)
	_block(pipe_x + 1, top, 4, 99 - top, CORAL)
	_block(pipe_x + 2, top, 1, 99 - top, PEACH)
	for y in [13, 60, 89]:
		_block(pipe_x - 2, y, 10, 5, WINE)
		_block(pipe_x - 1, y + 1, 8, 2, PEACH)
	_block(126, 74, pipe_x - 124, 15, WINE)
	_block(126, 77, pipe_x - 124, 9, ROSE)
	for x in range(120, 146, 6):
		_rounded(x, 68, 7, 29, WINE)
		_rounded(x + 1, 69, 5, 26, PEACH)
		_block(x + 2, 71, 2, 20, PAPER)
	if _solved and not _spoon:
		for y in [45, 51]:
			_block(pipe_x - 4, y, 14, 2, TEAL)
			_block(pipe_x - 3, y, 12, 1, MINT)


func _pipe_reply(pipe_x: int) -> void:
	var total := OUTGOING_BEATS + REPLY_BEATS
	var beat := total if _reply_ms < 0 else floori(_reply_ms / float(BEAT_MS))
	# Keep a tally on the pipe, including in the still poses and after a reload.
	for i in range(mini(beat + 1, total)):
		var y := 30 + i * 4 + (4 if i >= OUTGOING_BEATS else 0)
		_block(pipe_x - 3, y, 10, 3, INK)
		_block(pipe_x - 2, y, 8, 2, GOLD if i < OUTGOING_BEATS else MINT)
		_block(pipe_x - 1, y, 2, 1, LIGHT)
	if beat >= total:
		return
	var upward := beat < OUTGOING_BEATS
	var travel := roundi(43.0 * (_reply_ms % BEAT_MS) / BEAT_MS)
	var y := 59 - travel if upward else 16 + travel
	var edge := WINE if upward else TEAL
	_rounded(pipe_x - 7, y - 3, 14, 7, edge)
	_rounded(pipe_x - 6, y - 2, 12, 5, GOLD if upward else MINT)
	_block(pipe_x - 4, y - 1, 8, 2, LIGHT)
	for i in range(3):
		_block(pipe_x - 3 + i, y + ((-5 - i) if upward else (4 + i)), 6 - i * 2, 2, edge)


func _tapping_spoon(pipe_x: int) -> void:
	var hit := _reduced or _phase_ms < 200
	if _reply_ms >= 0:
		hit = _reply_ms < OUTGOING_BEATS * BEAT_MS and _reply_ms % BEAT_MS < 150
	var head := pipe_x - 4 if hit else 134
	for step in range(6):
		var x := 135 + roundi((head - 136) * step / 5.0)
		_block(x, 89 - step * 3, 4, 4, INK)
		_block(x + 1, 89 - step * 3, 2, 3, ICE)
	_rounded(head - 4, 66, 9, 12, INK)
	_rounded(head - 3, 67, 7, 9, LIGHT)
	_rounded(head - 2, 68, 5, 7, ICE)
	_block(head - 1, 69, 2, 3, LIGHT)
	if hit:
		_spark(head - 3, 63, INK)
		_spark(head - 8, 68, GOLD)


func _lamp(extra: int) -> void:
	var dip := 2 if _manual_lit and not _reduced else 0
	var glow := Color("#ffda6755") if _lit else Color("#ffdf7828")
	if _manual_lit:
		glow = glow.lerp(Color("#ffb54099"), _intensity / 4.0)
	for step in range(17):
		var radius := 13 + step + (step if _lit else 0)
		_block(80 - radius, 42 + dip + step * 3, radius * 2, 3, glow)
	_block(78, -extra, 4, 24 + extra, INK)
	_block(79, -extra, 1, 23 + extra, WOOD)
	var automatic := _stage >= 3 and _lit and not _manual_lit
	_pull_cord(dip, automatic)
	_shade(dip, _lit or _stage >= 3)
	if _manual_lit:
		for x in [53, 102]:
			_block(x, 36 + dip, 5, 2, RED)
			_block(x + 1, 31 + dip, 3, 2, CORAL)
	elif automatic:
		_spark(57, 28, RED)
		_spark(101, 24, RED)


func _pull_cord(dip: int, automatic: bool) -> void:
	var tug := 1 if automatic and not _reduced else 0
	for i in range(7 + tug):
		var y := 39 + dip + 2 * i
		_block(93 + i % 2, y, 2, 2, WINE)
		_block(94 + i % 2, y, 1, 1, GOLD)
	var handle := 51 + dip + tug * 2
	_rounded(90, handle, 10, 10, INK)
	_rounded(91, handle + 1, 8, 7, GOLD if automatic else CORAL)
	_block(93, handle + 2, 4, 2, LIGHT)
	if automatic:
		_block(93, handle + 5, 4, 1, WINE)


func _shade(dip: int, bright: bool) -> void:
	_rounded(74, 17 + dip, 12, 11, WINE)
	_block(75, 19 + dip, 10, 3, GOLD)
	_block(76, 19 + dip, 3, 3, LIGHT)
	_rounded(74, 36 + dip, 12, 10, WINE)
	_rounded(75, 37 + dip, 10, 8, LIGHT if bright else BUTTER)
	# Symmetric enamel dome with rolled brass rim.
	var widths: Array[int] = [8, 12, 15, 17, 18, 19, 19]
	for i in range(widths.size()):
		var w := widths[i]
		var y := 23 + dip + i * 2
		_block(80 - w, y, w * 2, 4, WINE)
		_block(82 - w, y + 1, w * 2 - 4, 3, RED)
		_block(82 - w, y + 1, w * 2 - 8, 3, CORAL)
		_block(84 - w, y + 1, 4, 2, PEACH)
	_block(71, 27 + dip, 4, 2, LIGHT)
	_block(68, 29 + dip, 3, 2, LIGHT)
	_rounded(58, 36 + dip, 44, 6, WINE)
	_block(59, 37 + dip, 42, 2, PEACH)
	_block(61, 39 + dip, 38, 2, LIGHT if bright else GOLD)
	_block(62, 37 + dip, 8, 2, LIGHT)
	if bright:
		_spark(70, 50 + dip, GOLD)
		_spark(86, 54 + dip, GOLD)
		_block(79, 48 + dip, 2, 5, GOLD)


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
	var placing := _spoon and _reply_ms >= LAST_REPLY_MS
	var hand_x := 38 if placing else 47
	var hand_y := 70 if surprise else 76
	if placing:
		hand_y = 73
	_rounded(hand_x, hand_y, 9, 7, WINE)
	_rounded(hand_x + 1, hand_y + 1, 7, 5, Color("#ffbb8d"))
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
			var gaze := y + (12 if _from_switch else 9)
			_block(x + 4, gaze, 3, 3, INK)
			_block(x + 5, gaze, 1, 1, GOLD)
		else:
			_block(x + 5, y + 9, 2, 1 if _tick % 28 == 21 else 4, INK)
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
	var radius := 38 if _lit else 27
	var halo := BUTTER if _lit else GOLD
	if _manual_lit:
		radius += 2 * _intensity
		halo = BUTTER.lerp(LIGHT, _intensity / 4.0)
	_rounded(80 - radius, 83, radius * 2, 10, halo)
	_rounded(84 - radius, 81, radius * 2 - 8, 14, halo)


func _cup_shadows() -> void:
	var phase := _phase_ms
	var right := 9 if _reduced or phase < 350 else 4
	var left := 14 if _reduced or (phase >= 250 and phase < 600) else 7
	for i in 5:
		var edge := 79 - roundi(i * left / 4.0)
		_block(edge, 90 + i, 11, 2, VIOLET)
		_block(77 + roundi(i * right / 4.0), 90 + i, 12, 2, WOOD)
	_block(76 - left, 93, 4, 2, VIOLET)
	_block(77 - left, 95, 4, 1, VIOLET)


func _tea() -> void:
	if _spoon and (_reply_ms < 0 or _reply_ms >= LAST_REPLY_MS):
		_cup(30, true)
	if _bulb:
		_cup_shadows()
	_cup(52, false)
	_cup(75 if _stage >= 2 else 88, true)
	if _lit and not _reduced:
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
	if _ready_to_buy:
		_block(99, 114, 6, 3, GOLD)
		_block(100, 113, 4, 5, GOLD)
		_block(100, 115, 2, 3, INK)
		_block(103, 114, 1, 1, LIGHT)
	else:
		_block(100, 115, 4, 1, GOLD)
	_block(109, 115, 4, 1, GOLD)
	_block(105, 117, 3, 1, ROSE)
	_rounded(99, 121, 7, 4, PAPER)
	for x in [117, 121]:
		_block(x, 109, 2, 5, VIOLET)
	if _spoon and (_reply_ms < 0 or _reply_ms >= OUTGOING_BEATS * BEAT_MS):
		_rounded(113, 109, 7, 14, INK)
		_block(115, 111, 3, 9, VIOLET)
		_rounded(109, 104, 10, 9, INK)
		_rounded(110, 105, 8, 7, PAPER)
		_block(113, 105, 1, 3, ROSE)
		_block(116, 106, 1, 2, ROSE)
	else:
		_rounded(109, 121, 7, 4, PAPER)
