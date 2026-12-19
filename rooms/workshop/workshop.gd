extends Control

const INK := Color("#483464")
const SEA := Color("#397ba8")
const SKY := Color("#65ceff")
const LIGHT := Color("#b5efff")
const CORAL := Color("#ff7166")
const ROSE := Color("#aa545f")
const GOLD := Color("#ffc574")
const PAPER := Color("#fff0d0")
const MINT := Color("#99e5d2")

var _tuned := false
var _letter := false


func present(_stage: int, lit: bool, solved: bool, letter: bool, _reduced: bool) -> void:
	var tuned := lit or solved
	if _tuned == tuned and _letter == letter:
		return
	_tuned = tuned
	_letter = letter
	queue_redraw()


func lamp_center() -> Vector2:
	return (size * 0.5).floor() + Vector2(16, 0) * _zoom()


func _zoom() -> float:
	return maxf(1, floorf(minf(size.x / 142.0, size.y / 115.0)))


func _block(x: int, y: int, width: int, height: int, paint: Color) -> void:
	draw_rect(Rect2(x, y, width, height), paint)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), SKY)
	draw_set_transform((size * 0.5).floor(), 0, Vector2.ONE * _zoom())
	var edge := ceili(size.x / _zoom() * 0.5)
	var height := ceili(size.y / _zoom() * 0.5)
	for x in range(-edge, edge, 8):
		for y in range(-height, 20, 8):
			_block(x, y, 1, 1, LIGHT)
	for x in [-67, 61]:
		_block(x, -height, 5, height + 21, ROSE)
		_block(x + 1, -height, 3, height + 21, CORAL)
		_block(x + 1, -height, 1, height + 21, GOLD)
	for x in [-52, 33]:
		_block(x, -44, 18, 12, INK)
		_block(x + 1, -43, 16, 10, PAPER)
		_block(x + 2, -42, 14, 2, GOLD)
		_block(x + 4, -38, 10, 1, SEA)
		_block(x + 4, -36, 7, 1, SEA)
	_block(-59, -32, 118, 4, INK)
	_block(-59, -32, 118, 2, GOLD)
	_block(-edge, 19, edge * 2, height, SEA)
	_block(-edge, 19, edge * 2, 20, GOLD)
	_block(-edge, 39, edge * 2, 4, ROSE)
	for x in range(-edge, edge, 14):
		_block(x, 43, 1, height, LIGHT)
	_block(-36, 28, 72, 4, ROSE)
	_radio()
	if _letter:
		_block(6, -12, 12, 15, PAPER)
		_block(10, -9, 5, 6, CORAL)
		_block(8, -7, 4, 3, CORAL)
		_block(10, -3, 5, 2, ROSE)


func _radio() -> void:
	_block(-39, -15, 78, 44, INK)
	_block(-41, -13, 82, 40, INK)
	_block(-39, -13, 78, 39, ROSE)
	_block(-38, -12, 76, 35, CORAL)
	_block(-36, -10, 72, 31, INK)
	for x in range(-33, -5, 4):
		_block(x, -7, 2, 25, GOLD)
		_block(x, -7, 2, 2, PAPER)
	_block(0, -7, 33, 14, MINT if _tuned else GOLD)
	for x in range(2, 32, 3):
		_block(x, -5, 1, 2 if x % 2 else 4, INK)
	_block(25 if _tuned else 10, -6, 2, 12, CORAL)
	for x in [1, 24]:
		_block(x, 10, 8, 8, GOLD)
		_block(x + 1, 11, 6, 6, PAPER)
		_block(x + 3, 11, 1, 3, ROSE)
