class_name ReturnNotice
extends Label

var _reward := 0.0
var _remaining := 0


func _ready() -> void:
	name = "ReturnNotice"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_theme_color_override("font_color", Palette.MINT)
	add_theme_font_size_override("font_size", 16)
	add_theme_stylebox_override("normal", Palette.box(Palette.NIGHT, 9, 6))
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	hide()


func announce(earned: float) -> void:
	_reward = earned
	_remaining = 6800 if earned > 0 else 0
	present()


func tick(ms: int) -> void:
	if _remaining > 0:
		_remaining = maxi(0, _remaining - ms)
		visible = _remaining > 0 and _remaining <= 6000


func present() -> void:
	text = tr("return.earned") % GameText.number(_reward)
	visible = _remaining > 0 and _remaining <= 6000
