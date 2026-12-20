class_name GainLabel
extends Label

const LIFETIME_MS := 460
var amount := 0.0
var _remaining := 0
var _origin := Vector2.ZERO
var _automatic := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("normal", Palette.box(Palette.NIGHT, 6, 4))
	add_theme_font_size_override("font_size", 18)
	theme_type_variation = "Title"
	horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hide()


func show_gain(value: float, point: Vector2, automatic: bool) -> void:
	amount = value if automatic or _remaining <= 0 else amount + value
	_remaining = LIFETIME_MS
	_automatic = automatic
	var color := Palette.MINT if automatic else Palette.GOLD
	add_theme_color_override("font_color", color)
	text = "+" + Economy.number(amount)
	var font := get_theme_font("font")
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	size = Vector2(width + 28, 32)
	var x := clampf(point.x - size.x / 2, 4, get_parent_control().size.x - size.x - 4)
	_origin = Vector2(x, maxf(10, point.y - size.y)).floor()
	position = _origin
	show()
	queue_redraw()


func advance(ms: int, reduced: bool) -> void:
	if not visible:
		return
	_remaining -= ms
	if _remaining <= 0:
		hide()
	elif not reduced:
		position.y = _origin.y - floorf(10.0 * (1.0 - float(_remaining) / LIFETIME_MS))


func clear() -> void:
	_remaining = 0
	amount = 0
	hide()


func _draw() -> void:
	if _automatic:
		draw_circle(Vector2(12, 16), 8, Palette.MINT)
		draw_line(Vector2(12, 10), Vector2(12, 16), Palette.NIGHT, 2)
		draw_line(Vector2(12, 16), Vector2(16, 16), Palette.NIGHT, 2)
		return
	for y in range(8):
		var radius := mini(mini(y + 1, 6), 10 - y)
		draw_rect(Rect2(12 - radius, 8 + 2 * y, 2 * radius, 2), get_theme_color("font_color"))
	for x in [9, 14]:
		draw_rect(Rect2(x, 17, 2, 4), Palette.NIGHT)
