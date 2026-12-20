class_name ReelArt
extends Control

# Coordinates use each room's source pixels, including its quarter-step camera zoom.
const KITCHEN_TARGETS := [
	Vector2(95, 55), Vector2(114, 71), Vector2(77, 85), Vector2(47, 98), Vector2(91, 67)
]
const WORKSHOP_TARGETS := [
	Vector2(128, 50), Vector2(40, 58), Vector2(138, 69), Vector2(99, 52), Vector2(78, 35)
]
const INK := Kitchen.INK
const WHITE := Kitchen.LIGHT
const GOLD := Kitchen.GOLD
const MINT := Kitchen.MINT
const CORAL := Kitchen.CORAL
const TEAL := Kitchen.TEAL

var _room := ""
var _level := 0
var _tick := 0
var _highlighted := false


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func present(room: String, level: int, elapsed_ms: int, reduced: bool, highlighted: bool) -> void:
	var tick := 2 if reduced else floori(elapsed_ms / 100.0)
	if _room == room and _level == level and _tick == tick and _highlighted == highlighted:
		return
	_room = room
	_level = clampi(level, 0, KITCHEN_TARGETS.size())
	_tick = tick
	_highlighted = highlighted
	visible = _level > 0
	if visible:
		queue_redraw()


func _draw() -> void:
	if _level == 0:
		return
	var kitchen := _room == "kitchen"
	var center := Kitchen.CENTER if kitchen else Workshop.CENTER
	var height := 116.0 if kitchen else 86.0
	var zoom := maxf(1, floorf(minf(size.x / 150.0, size.y / height) * 4.0) / 4.0)
	draw_set_transform((size * 0.5 - center * zoom).floor(), 0, Vector2.ONE * zoom)
	var deck := Vector2(8, 85 if kitchen else 68)
	_recorder(int(deck.x), int(deck.y))
	if kitchen:
		_kitchen()
	else:
		_workshop()
	if _highlighted:
		var targets := KITCHEN_TARGETS if kitchen else WORKSHOP_TARGETS
		_trail(deck + Vector2(20, 6), targets[_level - 1], kitchen)


func _block(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _round_box(x: int, y: int, w: int, h: int, color: Color) -> void:
	_block(x + 1, y, w - 2, h, color)
	_block(x, y + 1, w, h - 2, color)


func _spark(x: int, y: int) -> void:
	_block(x - 3, y - 1, 7, 3, INK)
	_block(x - 1, y - 3, 3, 7, INK)
	_block(x - 2, y, 5, 1, WHITE)
	_block(x, y - 2, 1, 5, WHITE)


func _recorder(x: int, y: int) -> void:
	_round_box(x - 1, y + 13, 23, 4, Kitchen.WINE)
	_round_box(x, y, 21, 15, INK)
	_round_box(x + 1, y + 1, 19, 12, TEAL)
	_block(x + 2, y + 9, 17, 3, INK)
	_block(x + 4, y + 10, 7, 1, MINT)
	_block(x + 14, y + 10, 3, 1, CORAL)
	for offset in [5, 15]:
		var cx: int = x + offset
		_round_box(cx - 4, y + 1, 9, 8, INK)
		_round_box(cx - 3, y + 2, 7, 6, GOLD)
		_block(cx - 1, y + 4, 3, 2, INK)
		if _tick % 4 < 2:
			_block(cx - 2, y + 2, 2, 2, WHITE)
			_block(cx + 1, y + 6, 2, 2, Kitchen.RED)
		else:
			_block(cx + 1, y + 2, 2, 2, WHITE)
			_block(cx - 2, y + 6, 2, 2, Kitchen.RED)


func _trail(start: Vector2, target: Vector2, kitchen: bool) -> void:
	# A broken tape line stays legible when the playhead is frozen.
	var bend := start.lerp(target, 0.6)
	bend.y = minf(start.y, target.y) - 12 if kitchen else 62
	var steps := maxi(5, ceili(start.distance_to(target) / 5.0))
	for i in range(1, steps):
		var t := float(i) / steps
		var point := start.lerp(bend, t).lerp(bend.lerp(target, t), t).round()
		var x := int(point.x)
		var y := int(point.y)
		_round_box(x - 2, y - 2, 5, 5, INK)
		_block(x - 1, y - 1, 3, 3, WHITE if i == 1 + _tick % (steps - 1) else MINT)
	_spark(int(target.x) + 4, int(target.y) - 5)


func _kitchen() -> void:
	_cord()
	if _level >= 2:
		_lid()
	if _level >= 3:
		_sugar_cup()
	if _level >= 4:
		_shadows()
	if _level >= 5:
		_steam_band()


func _cord() -> void:
	# Two short pulls and a long rest.
	var beat := _tick % 14
	var y := 55 if beat in [0, 2] else 52
	_block(94, 43, 3, y - 42, INK)
	for i in range(44, y, 3):
		_block(94, i, 3, 2, GOLD)
	_round_box(89, 50, 13, 16, INK)
	_round_box(90, 51, 11, 14, Kitchen.WINE)
	_round_box(90, y, 11, 10, GOLD)
	_block(91, y + 2, 9, 5, WHITE)
	_block(92, y + 3, 2, 3, CORAL)
	_block(97, y + 3, 2, 3, CORAL)
	if beat in [0, 1, 2, 3]:
		for i in 2:
			_block(83 - i * 4, y + 2 - i * 3, 2, 5, Kitchen.WINE)
			_block(84 - i * 4, y + 1 - i * 3, 2, 4, WHITE)


func _lid() -> void:
	var y := 66 + roundi(2.0 * sin(_tick * 0.65))
	_block(108, 72, 10, 4, INK)
	_block(109, 73, 8, 2, Kitchen.WINE)
	for x in [110, 114]:
		_block(x, y + 3, 2, 73 - y, WHITE)
	_round_box(105, y, 16, 5, INK)
	_block(106, y + 1, 14, 2, GOLD)
	_block(108, y + 1, 4, 1, WHITE)
	_round_box(110, y - 4, 6, 5, INK)
	_block(111, y - 3, 4, 2, CORAL)


func _sugar_cup() -> void:
	var x := 72 - roundi(2.0 * sin(_tick * 0.52))
	# Cover the old cup, preserving the envelope immediately below its saucer.
	_round_box(74, 79, 18, 12, Kitchen.BUTTER)
	_block(88, 82, 5, 5, Kitchen.BUTTER)
	_round_box(x + 10, 81, 7, 7, INK)
	_block(x + 11, 83, 4, 3, GOLD)
	_round_box(x, 79, 13, 11, INK)
	_round_box(x + 1, 80, 11, 9, Kitchen.ICE)
	_block(x + 2, 80, 9, 2, Kitchen.WOOD)
	_block(x + 1, 83, 11, 1, Kitchen.BLUE)
	_block(x + 4, 85, 2, 2, INK)
	_block(x + 8, 85, 2, 2, INK)
	_round_box(63, 91, 15, 5, TEAL)
	_block(64, 92, 12, 2, MINT)
	for cube in [65, 69]:
		_block(cube, 88, 4, 5, Kitchen.WOOD)
		_block(cube, 88, 3, 4, WHITE)
	for i in 2:
		_block(x + 18, 82 + 4 * i, 5 - 2 * i, 2, Kitchen.WOOD)


func _shadows() -> void:
	for i in 2:
		var x := 33 + i * 20
		var lift := roundi(2.0 * sin(_tick * 0.6 + i * PI))
		var y := 94 + lift
		_round_box(x + lift, y, 11, 7, Kitchen.VIOLET)
		_block(x + 1 + lift, y, 9, 2, INK)
		_block(x + 10 + lift, y + 1, 4, 4, INK)
		_block(x + 11 + lift, y + 2, 2, 2, Kitchen.PEACH)
		for foot in [1, 7]:
			_block(x + foot, y + 6, 3, 3, INK)
			_block(x + foot + lift, y + 8, 4, 1, INK)


func _steam_band() -> void:
	for i in 4:
		var x := 94 - i * 7
		var y := 69 - i + roundi(sin(_tick * 0.5 + i) * 2)
		_round_box(x - 2, y, 9, 6, Kitchen.ICE)
		_round_box(x - 1, y, 7, 4, WHITE)
		_round_box(x, y, 5, 3, Kitchen.VIOLET)
		_block(x + 3, y - 6, 2, 7, Kitchen.VIOLET)
		_block(x + 5, y - 5, 2, 2, Kitchen.VIOLET)


func _workshop() -> void:
	_needle()
	if _level >= 2:
		_drivers()
	if _level >= 3:
		_paper_snake()
	if _level >= 4:
		_chase_lights()
	if _level >= 5:
		_conductor()


func _needle() -> void:
	_block(111, 43, 32, 12, Kitchen.BUTTER)
	_block(111, 43, 32, 2, WHITE)
	for x in range(113, 142, 3):
		_block(x, 46, 1, 2 if x % 2 else 4, INK)
	var lean := roundi(7.0 * sin(_tick * 0.6))
	for i in 10:
		var x := 126 + roundi(lean * i / 9.0)
		_block(x - 1, 53 - i, 4, 2, INK)
		_block(x, 53 - i, 2, 1, CORAL)
	_round_box(123, 51, 8, 5, INK)
	_block(125, 52, 4, 2, MINT)


func _drivers() -> void:
	for i in 3:
		var x := 32 + 7 * i
		var lift := 3 if _tick % 12 in [2 * i, 2 * i + 1] else 0
		var y := 55 - 4 * i - lift
		_block(x + 1, y + 6, 3, 70 - y, INK)
		_block(x + 2, y + 6, 1, 69 - y, WHITE)
		_round_box(x - 1, y, 7, 11, INK)
		_round_box(x, y + 1, 5, 8, MINT if i == 1 else CORAL)
		_block(x + 1, y + 2, 1, 5, WHITE)
		if lift:
			_block(x, y - 4, 5, 2, WHITE)
	_round_box(29, 68, 25, 8, INK)
	_block(30, 69, 23, 4, Workshop.SEA)
	_block(32, 70, 19, 1, MINT)


func _paper_snake() -> void:
	# Follow the loose tape on the right so the printed clue stays readable.
	var bend := roundi(2 * sin(_tick * 0.55))
	_block(134, 66, 9, 4, INK)
	_block(135, 67, 7, 12, INK)
	_block(136, 68, 5, 9, WHITE)
	_round_box(135, 73, 16, 8, INK)
	_block(136, 74, 14, 5, WHITE)
	_block(144, 78, 7, 8 + bend, INK)
	_block(145, 78, 5, 7 + bend, WHITE)
	_round_box(133, 82 + bend, 18, 8, INK)
	_block(134, 83 + bend, 16, 5, WHITE)
	for offset in [0, 4, 8]:
		_block(138 + offset, 75, 2, 3, Kitchen.VIOLET)
	_round_box(134, 81 + bend, 12, 10, INK)
	_round_box(135, 82 + bend, 10, 8, WHITE)
	_block(137, 84 + bend, 2, 2, INK)
	_block(141, 84 + bend, 2, 2, INK)
	_block(137, 88 + bend, 3, 4, CORAL)


func _chase_lights() -> void:
	_round_box(88, 42, 22, 23, INK)
	for i in 8:
		var p := Vector2(98, 53) + Vector2.from_angle(i * TAU / 8.0) * 8
		var x := roundi(p.x)
		var y := roundi(p.y)
		var lag := posmod(_tick - i, 8)
		if lag == 0:
			_round_box(x - 4, y - 4, 8, 8, Kitchen.VIOLET)
		else:
			_round_box(x - 2, y - 2, 5, 5, GOLD if lag < 4 else Workshop.SEA)
			_block(x - 1, y - 1, 2, 2, WHITE if lag < 4 else MINT)
	_round_box(95, 50, 7, 7, Kitchen.WINE)
	_block(97, 52, 3, 3, CORAL)


func _conductor() -> void:
	# Keep the hand fixed. The insulated grip pivots below the copper tip.
	var swing := roundi(5 * sin(_tick * 0.6))
	_block(75, 27, 5, 22, Workshop.SKY)
	for i in 23:
		var x := 77 + roundi(swing * i / 22.0)
		var width := 3 if i < 13 else 2 if i < 18 else 1
		_block(x - width, 54 - i, 2 * width + 1, 2, INK)
		_block(x + 1 - width, 54 - i, 2 * width - 1, 1, TEAL if i < 13 else GOLD)
		_block(x, 54 - i, 1, 1, WHITE)
	_round_box(69, 54, 11, 9, INK)
	_round_box(70, 55, 9, 7, Workshop.PEACH)
	_block(75, 58, 4, 1, Workshop.ROSE)
	_spark(77 + swing, 30)
	for i in 3:
		_block(75 + i * 3, 21 + abs(1 - i), 2, 2, WHITE)
