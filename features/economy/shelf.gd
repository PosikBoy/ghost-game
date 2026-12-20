class_name Shelf
extends ActionButton

const Art := preload("res://ui/header_art.gd")

var _fraction := 0.0
var _state: GameState


func _init() -> void:
	started.connect(_refresh_offer)
	ended.connect(_refresh_offer)
	custom_minimum_size = Vector2(48, 88)
	# Keep the native label for assistive tools. The row lays out its price separately.
	clip_text = true
	for key in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(key, StyleBoxEmpty.new())
	for key in ["", "hover_", "pressed_", "hover_pressed_", "disabled_", "focus_"]:
		add_theme_color_override("font_" + key + "color", Color.TRANSPARENT)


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
	if not _state:
		return
	var large := get_theme_default_font_size() >= 19
	var tag_width := clampf(roundf(size.x * 0.31), 96, 116)
	var tag := Rect2(size.x - tag_width - 10, 11, tag_width, size.y - 24)
	var row := Rect2(Vector2.ZERO, size)
	var edge := Color("#b4efff") if has_focus() else Color("#81b7e9")
	Art.panel(self, row, Color("#487aba"), edge, Color("#285078"))
	if is_held() and not disabled:
		_draw_preview(large)
		return
	var lamp_x := 35 if size.x < 330 else 42
	Art.sprite(self, Art.LAMP, Vector2(lamp_x, 42), 3)
	var left := lamp_x + 29
	var width := tag.position.x - left - 8
	Art.caption(self, tr("game.buy_lamp"), Vector2(left, 29), width, 22 if large else 19)
	var rate := GameText.rate(_state.balance.lamp_per_second)
	Art.caption(self, rate, Vector2(left, 56), width, 25 if large else 22, Art.GAIN)
	_progress(Rect2(left, 65, width, 11))
	_price(tag, large)


func _progress(bar: Rect2) -> void:
	draw_style_box(Palette.box(Art.INK, 4), bar)
	var fill := bar.grow(-2)
	fill.size.x = floorf(fill.size.x * _fraction)
	if fill.size.x > 0:
		draw_rect(fill, Art.GAIN)
		draw_rect(Rect2(fill.position, Vector2(fill.size.x, 2)), Color("#caffbd"))


func _price(tag: Rect2, large: bool) -> void:
	var price := _state.lamp_cost()
	var center := tag.get_center()
	if disabled:
		draw_style_box(Palette.box(Art.INK, 8), tag)
		draw_style_box(Palette.box(Color("#285078"), 6), tag.grow_individual(-2, -4, -2, -2))
		Art.sprite(self, Art.TOKEN, Vector2(center.x, tag.position.y + 15), 1)
		var total := "%d/%d" % [floori(_state.fear), price]
		Art.caption(self, total, tag.position + Vector2(4, 51), tag.size.x - 8, 26 if large else 23)
	else:
		Art.panel(self, tag, Art.GOLD, Color("#ffed7e"), Color("#f27c12"))
		Art.caption(self, tr("game.ready"), tag.position + Vector2(5, 23), tag.size.x - 10, 18)
		Art.sprite(self, Art.TOKEN, center + Vector2(-17, 10), 1)
		Art.caption(self, str(price), center + Vector2(-6, 18), 38, 24 if large else 22)


func _draw_preview(large: bool) -> void:
	var lines := text.split("\n")
	var width := size.x - 24
	Art.caption(self, lines[0], Vector2(12, 32), width, 23 if large else 20)
	Art.caption(self, lines[1], Vector2(12, 64), width, 20 if large else 17, Art.GAIN)


static func draw_lamp(target: Control, center: Vector2) -> void:
	Art.sprite(target, Art.LAMP, center, 2)
