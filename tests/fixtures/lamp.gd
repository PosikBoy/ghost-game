extends Control

const HIT_SIZE := Vector2(96, 72)
const NIGHT := Color("#17182d")
const WALL := Color("#343956")
const BLUE := Color("#687da1")
const COPPER := Color("#ae6652")
const GOLD := Color("#ffc574")
const CREAM := Color("#fff0d0")

var lit: bool = false:
	set(value):
		lit = value
		queue_redraw()


func _has_point(point: Vector2) -> bool:
	return Rect2((size - HIT_SIZE) * 0.5, HIT_SIZE).has_point(point)


func _gui_input(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	var touch: bool = event is InputEventScreenTouch and event.pressed and not event.canceled
	var click: bool = (
		event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	)
	if touch or click:
		lit = not lit
		accept_event()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), WALL)
	# Align all strokes to the same four-pixel grid around the lamp.
	draw_set_transform((size * 0.5).floor(), 0, Vector2(4, 4))
	var half_width := ceilf(size.x / 8)
	var half_height := ceilf(size.y / 8)
	for x in range(-24, 25, 8):
		draw_rect(Rect2(x, -half_height, 1, half_height + 34), Color("#30344e"))
	draw_rect(Rect2(-half_width, 34, half_width * 2, half_height), NIGHT)
	draw_rect(Rect2(-half_width, 34, half_width * 2, 1), COPPER)
	if lit:
		for i in range(10):
			draw_rect(Rect2(-10 - i * 2, 4 + i * 3, 20 + i * 4, 3), Color("#504355"))
		draw_rect(Rect2(-28, 34, 56, 1), GOLD)
		draw_rect(Rect2(-24, 35, 48, 1), COPPER)
	_draw_cup(-15)
	_draw_cup(5)
	draw_rect(Rect2(-1, -half_height, 2, half_height - 6), NIGHT)
	draw_rect(Rect2(-3, -8, 6, 4), NIGHT)
	draw_rect(Rect2(-2, 3, 4, 3), CREAM if lit else BLUE)
	for i in range(5):
		draw_rect(Rect2(-4 - i * 2, -6 + i * 2, 8 + i * 4, 2), COPPER)
		draw_rect(Rect2(-3 - i * 2, -6 + i * 2, 3, 2), GOLD if lit else BLUE)
	draw_rect(Rect2(-12, 3, 24, 1), CREAM if lit else NIGHT)


func _draw_cup(x: int) -> void:
	var color := CREAM if lit else BLUE
	draw_rect(Rect2(x, 27, 8, 6), color)
	draw_rect(Rect2(x + 8, 28, 3, 4), color, false, 1)
	draw_rect(Rect2(x - 2, 33, 12, 1), color)
	draw_rect(Rect2(x + 1, 27, 6, 1), COPPER)
