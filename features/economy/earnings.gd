class_name Earnings
extends Control

var manual := Label.new()
var passive := Label.new()
var _last := -1000
var _amount := 0.0
var _on_switch := false
var _point := Vector2.ZERO


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for label: Label in [manual, passive]:
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.name = "Manual" if label == manual else "Passive"
		label.theme_type_variation = "Title"
		label.add_theme_font_size_override("font_size", 19 if label == manual else 15)
		label.add_theme_color_override(
			"font_color", Palette.GOLD if label == manual else Palette.MINT
		)
		label.add_theme_stylebox_override("normal", Palette.box(Palette.NIGHT, 9, 4))
		label.hide()
		add_child(label)


func credit(now: int, amount: float, point: Vector2, on_switch: bool) -> void:
	_on_switch = on_switch
	_amount = amount + (_amount if now - _last < 400 else 0.0)
	_point = point
	_last = now


func clear() -> void:
	_last = -1000
	manual.hide()


func present(state: GameState, reduced: bool, source: Vector2, gain: float) -> void:
	var age := state.elapsed_ms - _last
	manual.visible = age >= 0 and age < 500
	if manual.visible:
		manual.text = "+" + GameText.number(_amount)
		manual.reset_size()
		var offset := 0.0 if reduced else age * 0.045
		manual.position = Vector2(
			clampf(_point.x - manual.size.x / 2, 0, size.x - manual.size.x),
			maxf(0, _point.y - (18 if _on_switch else 62 + offset))
		)
	passive.visible = gain > 0
	if passive.visible:
		passive.text = GameText.rate(gain)
		passive.reset_size()
		passive.position = Vector2(
			clampf(source.x + 38, 0, size.x - passive.size.x), maxf(0, source.y - 26)
		)
	queue_redraw()


func _draw() -> void:
	if manual.visible:
		var start := manual.position + Vector2(-14, 7)
		for y in 7:
			var width := mini(y + 1, 7 - y + 2)
			draw_rect(Rect2(start + Vector2(6 - width, 2 * y), Vector2(width * 2, 2)), Palette.GOLD)
