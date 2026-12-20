class_name MailButton
extends ActionButton

const Art := preload("res://ui/header_art.gd")
const ENVELOPE := [
	" ############## ",
	"#wwwwwwwwwwwwww#",
	"#b#wwwwwwwwww#b#",
	"#wb#wwwwwwww#bw#",
	"#wwb#wwwwww#bww#",
	"#wwwb#rrrr#bwww#",
	"#www#rdrrdr#www#",
	"#ww#b#dddd#b#ww#",
	"#w#bww####wwb#w#",
	"##bwwwwwwwwwwb##",
	"#bbbbbbbbbbbbbb#",
	" ############## ",
]

var target := ""
var _unread := false
var _compact_icon := false


func _init() -> void:
	name = "Journal"
	custom_minimum_size = Vector2(48, 48)
	size_flags_horizontal = SIZE_SHRINK_END
	size_flags_vertical = SIZE_SHRINK_CENTER
	_style()


func present(state: GameState, large: bool) -> void:
	var nina := state.letter and not state.letter_read
	var semyon := state.radio_letter and not state.radio_letter_read
	var previous_target := target
	target = ""
	if nina and semyon:
		text = tr("return.both")
	elif nina or semyon:
		target = "kitchen" if nina else "workshop"
		text = tr("journal.nina" if nina else "journal.semyon").replace(" ", "\n")
	else:
		text = tr("journal.title")
	if target != previous_target:
		cancel()
	accessibility_name = text.replace("\n", " ")
	var unread := nina or semyon
	var compact_icon := unread and get_viewport_rect().size.x >= 360
	if _unread != unread or _compact_icon != compact_icon:
		_unread = unread
		_compact_icon = compact_icon
		_style()
	add_theme_font_size_override("font_size", 15 if large else 14)


func _style() -> void:
	ShopTheme.button(self, ShopTheme.SUN if _unread else ShopTheme.STEEL)
	clip_text = not _unread
	add_theme_constant_override("outline_size", 0)
	var ink := ShopTheme.INK if _unread else Color.TRANSPARENT
	for key in ["", "hover_", "pressed_", "hover_pressed_", "disabled_", "focus_"]:
		add_theme_color_override("font_" + key + "color", ink)
	if _compact_icon:
		for key in ["normal", "hover", "pressed"]:
			get_theme_stylebox(key).content_margin_left = 25


func _draw() -> void:
	if _unread and not _compact_icon:
		return
	var center := Vector2(13 if _compact_icon else size.x / 2, size.y / 2)
	if is_held():
		center.y += 2
	Art.sprite(self, ENVELOPE, center, 1 if _compact_icon else 2)
