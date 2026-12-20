class_name EchoShortcut
extends ActionButton

var _first_kitchen := false
var _large := false
var _icon_x := 24.0


func _init() -> void:
	name = "Shift"
	custom_minimum_size = Vector2(48, 48)
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_stretch_ratio = 1.3
	clip_text = true
	ShopTheme.button(self, ShopTheme.SEA)
	resized.connect(_fit)
	started.connect(queue_redraw)
	ended.connect(queue_redraw)


func present(state: GameState, large: bool) -> void:
	var first := state.solved and not state.radio_solved and state.room == "kitchen"
	if first != _first_kitchen:
		_first_kitchen = first
		for key in ["normal", "hover", "pressed"]:
			var style := get_theme_stylebox(key)
			style.content_margin_left = 46 if first else 3
			style.content_margin_right = 6 if first else 3
	_large = large
	if not first:
		text = tr("shift.start")
	elif state.echo == "kitchen":
		text = tr("echo.here")
	else:
		text = tr("echo.invite") % GameText.rate(state.kitchen_base() * 0.5)
	_fit()


func _fit() -> void:
	var pt := 20 if _first_kitchen and _large else 18
	if _first_kitchen:
		var font := get_theme_font("font")
		var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
		while width > size.x - 56 and pt > 14:
			pt -= 1
			width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
		_icon_x = floorf((size.x - width) / 2) - 4
	if get_theme_font_size("font_size") != pt:
		add_theme_font_size_override("font_size", pt)
	queue_redraw()


func _draw() -> void:
	if _first_kitchen:
		var center := Vector2(_icon_x, size.y / 2 + (2 if is_held() else 0))
		ShopIcons.draw(self, "echo", center)
