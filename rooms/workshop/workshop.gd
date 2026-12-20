class_name Workshop
extends Control

const CENTER := Vector2(80, 48)
const DIAL := Vector2(126, 62)
const RADIATOR := Vector2(28, 54)
const INK := Color("#483464")
const SEA := Color("#397ba8")
const SKY := Color("#65ceff")
const LIGHT := Color("#b5efff")
const CORAL := Color("#ff7166")
const ROSE := Color("#aa545f")
const GOLD := Color("#ffc574")
const PAPER := Color("#fff0d0")
const MINT := Color("#99e5d2")
const BLUE := Color("#4772c6")
const COPPER := Color("#e88b58")
const PEACH := Color("#ffb980")
const WHITE := Color("#fffde8")
const STEEL := Color("#a99bd3")

var knock: bool = false:
	set(value):
		if knock != value:
			knock = value
			_knock_tick = _tick
			queue_redraw()

var _automated := false
var _lit := false
var _solved := false
var _letter := false
var _reduced := false
var _tick := 0
var _knock_tick := 0
var _elapsed := 0.0


func present(stage: int, lit: bool, solved: bool, letter: bool, reduced: bool) -> void:
	var automatic := stage == 3
	if [_automated, _lit, _solved, _letter, _reduced] == [automatic, lit, solved, letter, reduced]:
		return
	_automated = automatic
	_lit = lit
	_solved = solved
	_letter = letter
	_reduced = reduced
	if reduced:
		_tick = 0
		_knock_tick = 0
		_elapsed = 0.0
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED or what == NOTIFICATION_THEME_CHANGED:
		queue_redraw()
	elif what == NOTIFICATION_VISIBILITY_CHANGED and is_visible_in_tree():
		_elapsed = 0.0
		_tick = 0
		_knock_tick = 0
		queue_redraw()


func receiver_bounds() -> Rect2:
	# The paper tag is part of the free receiver, separate from the purchase shelf.
	var zoom := _zoom()
	return Rect2(_origin() + Vector2(67, 34) * zoom, Vector2(85, 56) * zoom)


func lamp_center() -> Vector2:
	return _origin() + DIAL * _zoom()


func radiator_center() -> Vector2:
	return _origin() + RADIATOR * _zoom()


func _zoom() -> float:
	return maxf(1, floorf(minf(size.x / 150.0, size.y / 86.0) * 4.0) / 4.0)


func _origin() -> Vector2:
	return (size * 0.5 - CENTER * _zoom()).floor()


func _process(delta: float) -> void:
	if _reduced or not is_visible_in_tree():
		return
	_elapsed += delta
	var next := floori(_elapsed * 6.0)
	if next != _tick:
		_tick = next
		queue_redraw()


func _block(x: int, y: int, width: int, height: int, paint: Color) -> void:
	draw_rect(Rect2(x, y, width, height), paint)


func _rounded(x: int, y: int, width: int, height: int, paint: Color) -> void:
	_block(x + 2, y, width - 4, height, paint)
	_block(x + 1, y + 1, width - 2, height - 2, paint)
	_block(x, y + 2, width, height - 4, paint)


func _draw() -> void:
	draw_set_transform(_origin(), 0, Vector2.ONE * _zoom())
	var extra := ((size * 0.5).ceil() / _zoom() - CENTER).ceil().max(Vector2.ZERO)
	_wall(int(extra.x), int(extra.y))
	_window()
	_radiator(int(extra.y))
	_diagram()
	_semyon()
	_bench(int(extra.x), int(extra.y))
	_radio()
	if _solved:
		_receipt()
	else:
		_free_reception()


func _free_reception() -> void:
	# The tag rests on the bezel. Typeset at viewport scale to keep Cyrillic crisp.
	_rounded(68, 72, 83, 18, ROSE)
	_rounded(67, 71, 83, 18, INK)
	_rounded(68, 72, 81, 16, PAPER)
	for x in [80, 135]:
		_block(x, 69, 8, 5, GOLD)
	_print_tag(tr("radio.free"), 69, 80, 79)


func _print_tag(message: String, x: int, y: int, span: int) -> void:
	var font := get_theme_font("font", "Title")
	var width := span * _zoom()
	var font_size := get_theme_default_font_size()
	while (
		font_size > 10
		and font.get_string_size(message, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width
	):
		font_size -= 1
	var baseline := _origin() + Vector2(x, y) * _zoom()
	baseline.y += (font.get_ascent(font_size) - font.get_descent(font_size)) / 2
	draw_set_transform(Vector2.ZERO, 0, Vector2.ONE)
	draw_string(font, baseline.round(), message, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, INK)


func _wall(side: int, top: int) -> void:
	var width := 160 + side * 2
	_block(-side, -top, width, 69 + top, SKY)
	for x in range(-side, 160 + side, 8):
		for y in range(-top, 67, 8):
			_block(x, y, 1, 1, LIGHT)
	_block(-side, 53, width, 15, SEA)
	for x in range(-side, 160 + side, 10):
		_block(x, 54, 9, 14, BLUE)
		_block(x + 1, 54, 1, 14, SKY)
	# Spare wire and parts on the high shelf in tall windows.
	for x in [24, 44, 94, 114, 134]:
		_rounded(x, -19, 16, 16, INK)
		_rounded(x + 1, -18, 14, 14, CORAL if x < 90 else PAPER)
		_block(x + 2, -16, 12, 3, GOLD)
		_block(x + 5, -12, 6, 6, ROSE if x < 90 else SEA)
	_block(20, -3, 134, 5, SEA)
	_block(20, -3, 134, 2, GOLD)
	_block(21, 2, 3, 4, SEA)
	_block(146, 2, 3, 4, SEA)
	for i in 3:
		_block(57 + i * 7, -top, 2, top + 5 + i * 2, SEA)
		_rounded(55 + i * 7, 2 + i * 2, 6, 6, INK)
		_rounded(56 + i * 7, 3 + i * 2, 4, 4, GOLD)


func _window() -> void:
	_rounded(19, 9, 30, 32, INK)
	_block(20, 10, 28, 30, PAPER)
	_block(22, 12, 24, 26, INK)
	_block(22, 27, 24, 11, BLUE)
	_block(17, 39, 34, 3, SEA)
	_block(17, 39, 34, 1, WHITE)
	for i in 6:
		_block(23 + i * 4, 13 + (i * 11 + _tick) % 21, 1, 3, SKY)
	var y := 17 + roundi(sin(_tick * 0.4))
	_rounded(27, y, 14, 15, STEEL)
	_rounded(28, y + 1, 12, 13, WHITE)
	_block(32, y + 5, 2, 3, INK)
	_block(37, y + 5, 2, 3, INK)
	_block(27, y + 10, 14, 2, SKY)
	_block(23, y + 8, 5, 2, SKY)
	for x in [28, 33, 38]:
		_block(x, y + 13, 2, 3, LIGHT)


func _radiator(top: int) -> void:
	_block(9, -top, 7, top + 68, INK)
	_block(10, -top, 5, top + 68, CORAL)
	_block(11, -top, 1, top + 68, GOLD)
	for y in [11, 34, 60]:
		_rounded(7, y, 11, 5, ROSE)
		_block(8, y + 1, 9, 2, PEACH)
	_block(13, 50, 28, 10, ROSE)
	for x in range(17, 40, 6):
		_rounded(x, 44, 7, 23, INK)
		_rounded(x + 1, 45, 5, 21, PEACH)
		_block(x + 2, 46, 2, 17, PAPER)
	if knock or _solved:
		var rise := 0 if _reduced or not knock else mini(_tick - _knock_tick, 5) * 3
		for y in [28 - rise, 34 - rise]:
			_rounded(5, y, 15, 5, SEA)
			_rounded(6, y + 1, 13, 3, MINT)
			_block(9, y + 1, 7, 1, WHITE)


func _diagram() -> void:
	_rounded(84, 10, 55, 22, SEA)
	_rounded(83, 8, 55, 22, INK)
	_rounded(84, 9, 53, 20, PAPER)
	for x in [87, 130]:
		_block(x, 7, 5, 4, GOLD)
	_block(87, 18, 15, 3, ROSE)
	for x in [88, 93, 98]:
		_block(x, 13, 4, 12, INK)
		_block(x + 1, 14, 2, 10, CORAL)
	_block(105, 18, 12, 3, INK)
	for i in 5:
		_block(111 + i, 14 + i, 3, 3, INK)
		_block(111 + i, 22 - i, 3, 3, INK)
	_rounded(120, 14, 14, 11, INK)
	_block(121, 15, 12, 9, CORAL)
	_block(122, 17, 4, 5, INK)
	_block(127, 17, 5, 2, PAPER)
	_block(129, 20, 2, 2, GOLD)
	_block(131, 12, 1, 3, INK)


func _semyon() -> void:
	_rounded(42, 44, 34, 30, INK)
	_rounded(44, 45, 30, 27, BLUE)
	_block(52, 48, 16, 19, PAPER)
	_block(56, 53, 7, 11, ROSE)
	_block(50, 45, 4, 24, SEA)
	_block(67, 45, 4, 24, SEA)
	_block(51, 59, 18, 9, INK)
	_block(53, 60, 14, 8, SEA)
	for x in [52, 67]:
		_block(x, 58, 2, 2, GOLD)
	_face()
	# His screwdriver pauses mid-repair when the pipe answers.
	var lift := 4 if knock else 0
	_block(76, 33 - lift, 3, 23, INK)
	_block(77, 34 - lift, 1, 20, WHITE)
	_block(75, 31 - lift, 5, 5, INK)
	_block(76, 32 - lift, 3, 3, STEEL)
	_rounded(73, 49 - lift, 9, 16, INK)
	_rounded(74, 50 - lift, 7, 14, CORAL)
	_block(75, 51 - lift, 4, 2, GOLD)
	_rounded(69, 54 - lift, 11, 9, INK)
	_rounded(70, 55 - lift, 9, 7, PEACH)
	_block(75, 58 - lift, 4, 1, ROSE)
	_rounded(41, 58, 10, 12, INK)
	_rounded(42, 59, 8, 9, BLUE)
	_block(43, 61, 6, 4, LIGHT)


func _face() -> void:
	_rounded(43, 18, 29, 28, INK)
	_rounded(48, 15, 19, 34, INK)
	_rounded(45, 19, 26, 26, STEEL)
	_rounded(49, 16, 17, 32, PAPER)
	_rounded(49, 25, 23, 24, INK)
	_rounded(50, 26, 21, 22, PEACH)
	_rounded(44, 33, 8, 8, INK)
	_rounded(45, 34, 6, 6, PEACH)
	_block(46, 36, 3, 2, CORAL)
	# Brass goggles on the forehead.
	_block(43, 23, 30, 4, INK)
	for x in [48, 61]:
		_rounded(x, 19, 11, 11, INK)
		_rounded(x + 1, 20, 9, 9, GOLD)
		_rounded(x + 2, 21, 7, 7, SEA)
		_block(x + 3, 22, 4, 2, LIGHT)
		_block(x + 3, 24, 2, 2, WHITE)
	for x in [53, 65]:
		_block(x, 30, 6, 2, WHITE)
		_block(x + (0 if knock else 2), 33, 2, 1 if _tick % 29 == 22 else 4, INK)
	_block(52, 37, 4, 2, CORAL)
	_block(69, 37, 3, 2, CORAL)
	_rounded(53, 40, 18, 5, STEEL)
	_rounded(54, 39, 16, 5, WHITE)
	_rounded(59, 36, 8, 5, ROSE)
	_rounded(59, 35, 8, 5, PEACH)
	_block(60, 37, 5, 2, CORAL)
	_block(61, 44, 4, 3 if _lit else 1, INK)


func _bench(side: int, bottom: int) -> void:
	var width := 160 + side * 2
	_block(-side, 67, width, 18, GOLD)
	_block(-side, 67, width, 2, PAPER)
	_block(-side, 84, width, bottom + 12, COPPER)
	_block(-side, 85, width, 3, ROSE)
	for x in range(-side, 160 + side, 12):
		_block(x, 72 + x % 4, 8, 1, PEACH)
		_block(x + 4, 80 - x % 3, 7, 1, PAPER)
	for y in range(89, 96 + bottom, 22):
		for x in range(-42, 160 + side, 62):
			_rounded(x, y, 60, 21, ROSE)
			_rounded(x + 1, y + 1, 58, 18, COPPER)
			_block(x + 1, y + 1, 58, 2, GOLD)
			_rounded(x + 20, y + 6, 20, 7, INK)
			_block(x + 22, y + 7, 16, 3, PEACH)
	# A coil of cable and its stray jack plug.
	for x in [22, 31]:
		_rounded(x, 71, 20, 10, INK)
		_rounded(x + 2, 73, 16, 6, GOLD)
	_block(35, 76, 28, 2, INK)
	_block(61, 74, 9, 6, INK)
	_block(62, 75, 7, 4, CORAL)
	_block(70, 76, 7, 2, ROSE)
	_block(75, 76, 2, 2, INK)


func _radio() -> void:
	_rounded(79, 70, 73, 6, COPPER)
	for x in [87, 139]:
		_block(x, 69, 7, 5, INK)
	_block(145, 17, 3, 23, INK)
	_block(146, 18, 1, 20, WHITE)
	_rounded(143, 13, 7, 7, INK)
	_rounded(144, 14, 5, 5, GOLD)
	_rounded(82, 35, 69, 36, INK)
	_rounded(84, 37, 65, 32, ROSE)
	_rounded(84, 37, 65, 29, CORAL)
	_block(87, 37, 59, 2, GOLD)
	_rounded(87, 40, 59, 26, INK)
	for x in range(90, 109, 4):
		_block(x, 43, 2, 20, GOLD)
		_block(x, 43, 2, 2, PAPER)
		_block(x, 60, 2, 3, COPPER)
	_scale()
	if _automated or _lit:
		var shift := 0 if _reduced else _tick % 2
		for i in 3:
			_block(139 + i * 3, 29 - i * 3 - shift, 2, 5, INK)
			_block(139 + i * 3, 29 - i * 3 - shift, 2, 3, WHITE)
			_block(140 + i * 3, 29 - i * 3 - shift, 3, 2, WHITE)


func _scale() -> void:
	_block(111, 43, 32, 12, MINT if _solved else GOLD)
	_block(111, 43, 32, 2, WHITE if _lit else PAPER)
	for x in range(113, 142, 3):
		_block(x, 46, 1, 2 if x % 2 else 4, INK)
	var needle := 135 if _solved else 116
	if not _reduced and not _solved and _tick < 4:
		needle += (4 - _tick) * 5
	elif _lit and not _reduced:
		needle = 114 + (_tick * 5) % 26
	elif _lit:
		needle = 139
	_block(needle, 44, 2, 10, ROSE)
	_block(needle, 44, 1, 9, CORAL)
	if not _solved:
		# The pointer keeps facing the pipe even when the dial is still.
		for i in 4:
			_block(112 + i, 50 - i, 2, 1 + 2 * i, INK)
	_block(112, 59, 5, 3, MINT if _automated else ROSE)
	_rounded(120, 56, 12, 12, INK)
	_rounded(121, 57, 10, 10, GOLD)
	_rounded(123, 58, 6, 7, PAPER)
	_block(125, 57, 2, 4, ROSE)
	_block(137, 59, 4, 4, STEEL)
	_block(138, 60, 2, 2, INK)


func _receipt() -> void:
	# Leave the printed clue in view when the letter arrives.
	_block(87, 65, 30, 4, INK)
	_block(90, 66, 24, 6, STEEL)
	_block(91, 67, 22, 4, PAPER)
	_rounded(64, 71, 70, 17, ROSE)
	_rounded(63, 70, 70, 17, INK)
	_rounded(64, 71, 68, 15, PAPER)
	for x in range(67, 130, 6):
		_block(x, 85, 3, 1, STEEL)
	if _letter:
		_rounded(53, 71, 9, 10, CORAL)
		_rounded(50, 74, 6, 5, CORAL)
		_block(53, 80, 9, 3, ROSE)
		_block(54, 81, 7, 1, GOLD)
		_block(55, 74, 5, 1, WHITE)
		_block(57, 72, 1, 5, WHITE)
	_tape_tail()
	_print_tag(tr("radio.stamp"), 65, 78, 66)


func _tape_tail() -> void:
	_block(136, 66, 4, 12, INK)
	_block(137, 67, 1, 10, ROSE)
	_block(137, 76, 11, 3, INK)
	_block(140, 77, 6, 1, ROSE)
	_block(146, 77, 4, 8, INK)
	_block(147, 79, 1, 5, ROSE)
	_block(136, 83, 12, 3, INK)
	_block(137, 84, 9, 1, ROSE)
	_block(135, 85, 4, 4, INK)
	_block(136, 88, 6, 2, INK)
