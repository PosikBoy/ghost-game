class_name Shelf
extends ActionButton

var _fraction := 0.0
var _state: GameState


func _init() -> void:
	started.connect(_refresh_offer)
	ended.connect(_refresh_offer)
	custom_minimum_size = Vector2(48, 88)
	alignment = HORIZONTAL_ALIGNMENT_CENTER
	Palette.button(self, Palette.MINT, Palette.NIGHT)
	for key in ["normal", "hover", "pressed", "disabled"]:
		var style := get_theme_stylebox(key) as StyleBoxFlat
		style.content_margin_left = 48
		style.content_margin_bottom = 15


func present(state: GameState) -> void:
	_state = state
	_refresh_offer()


func _refresh_offer() -> void:
	var state := _state
	var price := state.lamp_cost()
	disabled = state.fear < price
	var balance := mini(price, floori(state.fear))
	_fraction = float(balance) / price
	var ready_text := "" if disabled else tr("game.ready") + "  ·  "
	text = (
		"%s  %s\n%s%d/%d"
		% [
			tr("game.buy_lamp"),
			GameText.rate(state.balance.lamp_per_second),
			ready_text,
			balance,
			price
		]
	)
	accessibility_name = text
	if is_held() and not disabled:
		var remaining := floori(state.fear) - price
		var preview := tr("game.buy_preview") % [remaining, state.balance.lamp_per_second]
		text = tr("game.buy_lamp") + "  ·  " + str(price) + "\n" + preview
	queue_redraw()


func _draw() -> void:
	var fill := Palette.GOLD if disabled else Palette.PLUM
	draw_rect(Rect2(12, size.y - 14, size.x - 24, 7), Palette.NIGHT)
	draw_rect(Rect2(12, size.y - 14, (size.x - 24) * _fraction, 7), fill)
	draw_lamp(self, Vector2(29, 36))
	if not disabled:
		for i in 6:
			var w := mini(i + 1, 8 - i)
			draw_rect(Rect2(size.x - 25 - w, 16 + i * 2, w * 2, 2), Palette.PLUM)
		draw_string(
			get_theme_default_font(),
			Vector2(18, 64),
			"✓",
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			18,
			Palette.PLUM
		)


static func draw_lamp(target: Control, center: Vector2) -> void:
	for i in 6:
		var w := 6 + 2 * i
		target.draw_rect(Rect2(center + Vector2(-w, -12 + 3 * i), Vector2(w * 2, 4)), Palette.NIGHT)
		target.draw_rect(
			Rect2(center + Vector2(2 - w, -11 + 3 * i), Vector2(w * 2 - 4, 3)), Palette.CORAL
		)
	target.draw_rect(Rect2(center + Vector2(-16, 4), Vector2(32, 3)), Palette.NIGHT)
	target.draw_rect(Rect2(center + Vector2(-6, 7), Vector2(12, 5)), Palette.PAPER)
	target.draw_rect(Rect2(center + Vector2(-4, -16), Vector2(8, 4)), Palette.NIGHT)
