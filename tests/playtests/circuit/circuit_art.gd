class_name CircuitArt
extends Control

const INK := ShopTheme.INK
const MINT := Palette.MINT
const GOLD := Palette.GOLD
const RED := Palette.CORAL
const CREAM := Palette.PAPER

var _mode := ""
var _paired := false
var _turn := 0
var _lit := false
var _step := 0


func _init() -> void:
	clip_contents = true
	custom_minimum_size.y = 124


func present(model: CircuitModel, recent: bool, reduced: bool) -> void:
	var turn := floori(30 * (1.0 - model.remaining_ms() / float(CircuitModel.PERIOD)))
	var step := 0 if reduced else floori(model.elapsed_ms / 125.0) % 8
	if [_mode, _paired, _lit, _turn, _step] == [model.mode, model.paired(), recent, turn, step]:
		return
	_mode = model.mode
	_paired = model.paired()
	_lit = recent
	_turn = turn
	_step = step
	queue_redraw()


func _draw() -> void:
	var pixel := maxf(1, floorf(minf(size.x / 144, size.y / 62) * 4) / 4)
	var origin := (size * 0.5 - Vector2(72, 31) * pixel).floor()
	draw_set_transform(origin, 0, Vector2.ONE * pixel)
	var x := ceili(origin.x / pixel) + 1
	var y := ceili(origin.y / pixel) + 1
	_box(-x, -y, 144 + x * 2, 62 + y * 2, Color("#403463"))
	for row in range(-y, 42, 8):
		for col in range(-x, 144 + x, 12):
			_box(col, row, 2, 2, Color("#5e4881"))
	if y >= 27:
		_window(-y + 3, y - 5)
	_box(-x, 41, 144 + x * 2, y + 21, INK)
	if y >= 22:
		_drawer(-x, y + 2)
	_box(-x, 43, 144 + x * 2, 4, Color("#d57559"))
	_box(-x, 44, 144 + x * 2, 1, GOLD)
	var auto := _mode == CircuitModel.AUTO
	var moved := (auto and _step < 3) or (_lit and _mode == CircuitModel.HAND)
	_lamp(_lit or auto, 2 if moved and auto else 0)
	_radio(moved)
	_recorder()
	if _paired:
		_wire()
	for i in 30:
		_box(12 + i * 4, 58, 3, 2, GOLD if i < _turn else Palette.PLUM)


func _box(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _window(top: int, height: int) -> void:
	_box(34, top, 86, height, INK)
	_box(36, top + 2, 82, height - 4, ShopTheme.STEEL)
	_box(37, top + 3, 80, height - 6, Color("#6363ac"))
	for i in 9:
		var y := 6 + i * 13 % (height - 10)
		_box(39 + i * 9, top + y, 1, 1, CREAM)
	draw_circle(Vector2(102, top + 9), 5, CREAM)
	draw_circle(Vector2(104, top + 7), 4, Color("#6363ac"))
	for i in 8:
		var roof := top + height - 9 - i * 7 % 6
		_box(37 + i * 10, roof, 10, top + height - 2 - roof, Palette.NIGHT)
		_box(39 + i * 10, roof + 2, 2, 3, GOLD if i % 2 else Palette.LILAC)
		_box(43 + i * 10, roof + 2, 2, 3, GOLD)
	_box(76, top, 2, height, INK)
	_box(32, top + height - 2, 90, 2, Palette.LILAC)


func _drawer(left: int, height: int) -> void:
	var width := 144 - left * 2
	_box(left, 62, width, height, Color("#7d405a"))
	_box(left + 3, 64, width - 6, height - 6, INK)
	_box(left + 5, 65, width - 10, height - 8, Color("#ac5357"))
	_box(left + 6, 65, width - 12, 1, Palette.CORAL)
	_box(59, 68, 26, 6, INK)
	_box(61, 69, 22, 3, GOLD)
	_box(62, 69, 20, 1, CREAM)


func _lamp(lit: bool, tug: int) -> void:
	_box(19, -200, 3, 210, INK)
	_box(20, -200, 1, 210, GOLD)
	_box(9, 17, 1, 17 + tug, CREAM)
	_box(7, 33 + tug, 5, 6, INK)
	_box(8, 34 + tug, 3, 4, RED)
	_box(16, 20, 9, 7, INK)
	_box(17, 20, 7, 6, CREAM if lit else Palette.LILAC)
	for i in 8:
		_box(13 - i, 6 + 2 * i, 15 + i * 2, 2, INK)
		_box(14 - i, 7 + 2 * i, 13 + i * 2, 2, GOLD if lit else RED)
		_box(15 - i, 7 + 2 * i, 4, 2, CREAM)
	_box(6, 21, 29, 2, INK)
	if lit:
		_box(19, 30, 2, 6, GOLD)
		for i in 4:
			_box(25 + i, 28 + i, 2, 2, CREAM)
			_box(14 - i, 28 + i, 2, 2, CREAM)


func _radio(moved: bool) -> void:
	for i in 12:
		_box(124 + i, 16 - i, 2, 2, CREAM)
	_box(133, 3, 5, 4, RED)
	_box(105, 15, 36, 28, INK)
	_box(107, 17, 32, 24, RED)
	_box(108, 18, 30, 1, GOLD)
	_box(109, 20, 28, 10, INK)
	_box(110, 21, 26, 8, CREAM)
	for i in 8:
		_box(111 + 3 * i, 21, 1, 2, Palette.PLUM)
	for i in 7:
		_box(122 + i * (1 if moved else -1), 28 - i, 2, 1, RED)
	for i in 8:
		_box(110 + 2 * i, 32, 1, 7, INK)
	_box(128, 32, 8, 7, INK)
	_box(129, 33, 6, 5, GOLD)


func _recorder() -> void:
	_box(41, 7, 60, 36, INK)
	_box(43, 9, 56, 32, ShopTheme.STEEL)
	_box(44, 10, 54, 2, MINT)
	_box(46, 28, 50, 11, INK)
	for i in 5:
		_box(48 + 6 * i, 31, 5, 6, RED if i == 0 else CREAM)
	for i in 6:
		_box(81 + 2 * i, 31, 1, 6, Palette.LILAC)
	for x in [57, 85]:
		draw_circle(Vector2(x, 15), 13, INK)
		draw_circle(Vector2(x, 15), 11, GOLD if x == 57 else MINT)
		draw_circle(Vector2(x, 15), 9, Palette.PLUM)
		if x == 85 and not _paired:
			continue
		for i in 3:
			var angle := TAU * (i / 3.0 + _step / 24.0)
			var pos := Vector2(x, 15) + Vector2.UP.rotated(angle) * 6
			_box(roundi(pos.x) - 2, roundi(pos.y) - 2, 4, 4, CREAM)
		_box(x - 2, 13, 4, 4, RED)


func _wire() -> void:
	_box(7, 45, 129, 11, INK)
	_box(9, 46, 125, 9, GOLD)
	for x in [9, 132]:
		_box(x - 2, 42, 5, 13, GOLD)
	if _mode == CircuitModel.OFF:
		_box(62, 45, 20, 11, INK)
		_box(58, 45, 5, 11, RED)
		_box(81, 45, 5, 11, RED)
		return
	var direction := -1 if _mode == CircuitModel.AUTO else 1
	for x in [26, 56, 86, 116]:
		_box(x - 7, 49, 15, 3, INK)
		for i in 5:
			_box(x + (7 - i) * direction - 1, 50 - i, 3, 1 + 2 * i, INK)
