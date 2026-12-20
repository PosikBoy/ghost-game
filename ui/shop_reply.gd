class_name ShopReply
extends ActionButton

const Art := preload("res://ui/header_art.gd")
const PIPE := [
	" #######        ",
	" #wprrd#  y   y ",
	" #wprrd#  yy yy ",
	" #wprrd#     y  ",
	"#########       ",
	"#yygggoo#   yyyy",
	"#########       ",
	" #wprrd#  y  yy ",
	" #wprrd#  y   y ",
	" #wprrr#####    ",
	" #wpppppppp#### ",
	" #prrrrrrrr#yy# ",
	" #drrrrrrrr#go# ",
	"  #dddddddd#go# ",
	"   ############ ",
	"                ",
]

var _upstairs := false
var _large := false
var _icon_x := 26.0


func _init() -> void:
	name = "ShopReply"
	clip_text = true
	custom_minimum_size = Vector2(48, 48)
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_SHRINK_CENTER
	ShopTheme.button(self, Color("#087f96"))
	for key in ["normal", "hover", "pressed"]:
		var style := get_theme_stylebox(key)
		style.content_margin_left = 50
		style.content_margin_right = 10
	resized.connect(_fit)
	started.connect(queue_redraw)
	ended.connect(queue_redraw)


func present(upstairs: bool, large: bool, resume: bool) -> void:
	_upstairs = upstairs
	_large = large
	var invitation := "radio.reply_free" if upstairs else "shop.knock"
	text = tr("shop.resume" if resume else invitation)
	accessibility_name = tr("shop.tune") % text if upstairs else text
	_fit()


func _fit() -> void:
	var font := get_theme_font("font")
	var pt := 20 if _large else 18
	var room := (size.x if size.x > 0 else 280.0) - 64
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
	while width > room and pt > 14:
		pt -= 1
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
	if get_theme_font_size("font_size") != pt:
		add_theme_font_size_override("font_size", pt)
	_icon_x = floorf((size.x - width) / 2) - 4
	queue_redraw()


func _draw() -> void:
	var rim := Palette.box(Color.TRANSPARENT, 6)
	rim.border_color = Color.WHITE if is_held() else Color("#55e6e3")
	rim.set_border_width_all(3 if is_held() else 1)
	draw_style_box(rim, Rect2(Vector2.ZERO, size).grow(-2))
	var center := Vector2(_icon_x, size.y / 2 + (2 if is_held() else 0))
	if _upstairs:
		ShopIcons.draw(self, "radio", center)
		for i in 2:
			var corner := center + Vector2(-14 - i * 4, -11 - i * 4)
			draw_rect(Rect2(corner, Vector2(6 + 2 * i, 2)), Palette.MINT)
			draw_rect(Rect2(corner, Vector2(2, 6 + 2 * i)), Palette.MINT)
	else:
		Art.sprite(self, PIPE, center, 2)
