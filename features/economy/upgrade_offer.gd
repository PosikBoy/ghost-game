class_name UpgradeOffer
extends ActionButton

var _title := ""
var _price := 0
var _rate := ""
var _owned := false
var _large := false


func _ready() -> void:
	for key in ["normal", "hover", "pressed", "disabled"]:
		add_theme_stylebox_override(key, StyleBoxEmpty.new())
	started.connect(queue_redraw)
	ended.connect(queue_redraw)


func present(title: String, cost: int, gain: float, owned: bool, fear: float, large: bool) -> void:
	_title = title
	_price = cost
	_rate = tr("game.per_second") % Economy.number(gain)
	_owned = owned
	_large = large
	disabled = owned or fear < cost
	mouse_default_cursor_shape = CURSOR_ARROW if disabled else CURSOR_POINTING_HAND
	accessibility_name = "%s · %s · %s" % [title, _rate, tr("game.owned") if owned else str(cost)]
	queue_redraw()


func _draw() -> void:
	var ink := Palette.PAPER if disabled else Palette.NIGHT
	var fill := Palette.SURFACE if disabled else Palette.GOLD
	var center := floori(size.x / 2)
	draw_set_transform(Vector2(0, 3 if is_held() else 0))
	var box := Palette.box(fill, 6)
	box.set_border_width_all(3)
	box.border_color = Palette.PLUM if disabled else Palette.PAPER
	draw_style_box(box, Rect2(0, 0, size.x, size.y - 4))
	if name == &"Spoon":
		for i in range(7):
			draw_rect(Rect2(center - 12 + i * 2, 27 - i * 2, 5, 4), ink)
		draw_rect(Rect2(center + 1, 10, 11, 10), ink)
		draw_rect(Rect2(center + 3, 8, 7, 14), ink)
		draw_rect(Rect2(center + 4, 12, 4, 6), Palette.LILAC)
	else:
		draw_rect(Rect2(center - 10, 12, 20, 10), ink)
		draw_rect(Rect2(center - 7, 9, 14, 16), ink)
		draw_rect(Rect2(center - 4, 26, 8, 4), ink)
		draw_rect(Rect2(center - 5, 12, 10, 9), Palette.CORAL)
		for side in [-1, 1]:
			draw_rect(Rect2(center + side * 15 - 2, 15, 4, 3), ink)
	_caption(_title, 48, ink)
	_caption(_rate, 68, Palette.MINT if disabled else Palette.NIGHT)
	if not disabled:
		draw_style_box(Palette.box(Palette.NIGHT, 4), Rect2(5, 72, size.x - 10, 20))
	var price := str(_price) if disabled else "%s %d" % [tr("game.buy_now"), _price]
	_caption(tr("game.owned") if _owned else price, 87, Palette.MINT if _owned else Palette.GOLD)


func _caption(value: String, y: int, ink: Color) -> void:
	var font := get_theme_font("font", "Title")
	var pixels := 17 if _large else 15
	while (
		pixels > 11
		and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > size.x - 12
	):
		pixels -= 1
	draw_string(font, Vector2(4, y), value, HORIZONTAL_ALIGNMENT_CENTER, size.x - 8, pixels, ink)
