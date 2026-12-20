extends ActionButton

const Art := preload("res://ui/header_art.gd")
const CHIP := 94

var _price := Label.new()
var _time := Label.new()
var _progress := 0.0


func _init() -> void:
	name = "Unlock"
	custom_minimum_size = Vector2(48, 62)
	clip_text = true
	ShopTheme.button(self, ShopTheme.SUN)
	for key in ["normal", "hover", "pressed", "disabled"]:
		var style := get_theme_stylebox(key) as StyleBoxFlat
		style.content_margin_right = CHIP + 6
		style.content_margin_left = 6
		if key == "disabled":
			style.bg_color = ShopTheme.STEEL
			style.content_margin_bottom = 24
	_price.name = "DoorPrice"
	_time.name = "DoorTime"
	for label in [_price, _time]:
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.theme_type_variation = "Title"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 23 if label == _price else 16)
		ShopTheme.outline(label)
		add_child(label)
	_time.add_theme_color_override("font_color", ShopTheme.GREEN)
	resized.connect(_layout)
	started.connect(_layout)
	ended.connect(_layout)


func present(state: GameState) -> void:
	visible = not state.workshop_unlocked
	if not visible:
		cancel()
		return
	var cost := state.balance.workshop_cost
	disabled = state.fear < cost
	text = tr("house.open_workshop")
	_price.text = str(cost)
	_time.visible = disabled
	_time.text = tr("house.wait") % GameText.eta(state, cost) if disabled else ""
	_progress = clampf(state.fear / cost, 0, 1)
	accessibility_name = "%s · %s %d" % [text, tr("game.fear"), cost]
	if disabled:
		accessibility_name += " · " + _time.text
	_layout()


func _layout() -> void:
	var width := size.x - CHIP - 24
	var font := get_theme_font("font")
	var pt := 20 if get_theme_default_font_size() >= 19 else 18
	while pt > 14 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, pt).x > width:
		pt -= 1
	if get_theme_font_size("font_size") != pt:
		add_theme_font_size_override("font_size", pt)
	_price.position = Vector2(size.x - 59, 2 if is_held() else 1)
	_price.size = Vector2(52, size.y - 4)
	_time.position = Vector2(12, size.y - 32)
	_time.size = Vector2(width, 22)
	queue_redraw()


func _draw() -> void:
	var top := 7 if is_held() else 6
	var chip := Rect2(size.x - CHIP - 1, top, CHIP - 5, size.y - 13)
	draw_style_box(Palette.box(Color("#213e64") if disabled else Color("#924022"), 6), chip)
	Art.sprite(self, Art.TOKEN, chip.position + Vector2(20, 24), 2)
	if disabled:
		var track := Rect2(12, size.y - 9, size.x - CHIP - 24, 4)
		draw_style_box(Palette.box(ShopTheme.INK, 2), track)
		track.size.x = floorf(track.size.x * _progress)
		if track.size.x > 0:
			draw_style_box(Palette.box(ShopTheme.GREEN, 2), track)
