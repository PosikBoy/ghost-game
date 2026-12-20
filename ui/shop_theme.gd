class_name ShopTheme
extends RefCounted

const INK := Color("#121f38")
const STEEL := Color("#366495")
const SEA := Color("#058bcd")
const SUN := Color("#ffad16")
const RED := Color("#ed473d")
const GREEN := Color("#83ff96")


static func face(fill: Color, down := false) -> StyleBoxFlat:
	var style := Palette.box(fill, 8, 3)
	style.set_border_width_all(2)
	style.border_color = INK
	style.shadow_size = 1
	style.shadow_offset = Vector2(0, 1 if down else 3)
	style.shadow_color = INK
	style.content_margin_top = 4 if down else 2
	return style


static func button(item: Button, fill := STEEL, pt := 18) -> void:
	item.add_theme_stylebox_override("normal", face(fill))
	item.add_theme_stylebox_override("hover", face(fill.lightened(0.08)))
	item.add_theme_stylebox_override("pressed", face(fill.darkened(0.14), true))
	item.add_theme_stylebox_override("disabled", face(Color("#384e6f")))
	item.add_theme_font_size_override("font_size", pt)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		item.add_theme_color_override(key, Color.WHITE)
	item.add_theme_color_override("font_disabled_color", Color("#aec4dd"))
	outline(item)


static func outline(item: Control) -> void:
	item.add_theme_color_override("font_outline_color", INK)
	item.add_theme_constant_override("outline_size", 4)


static func icon(button_node: ActionButton, id: String, fill: Color) -> void:
	button_node.text = ""
	button_node.custom_minimum_size = Vector2(48, 48)
	button_node.size_flags_horizontal = Control.SIZE_SHRINK_END
	button_node.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button(button_node, fill)
	button_node.draw.connect(_symbol.bind(button_node, id))


static func _symbol(item: ActionButton, id: String) -> void:
	ShopIcons.draw(item, id, item.size / 2 + Vector2(0, 2 if item.is_held() else 0))


static func badge(item: Control, count: int) -> void:
	if count <= 0:
		return
	var center := Vector2(item.size.x - 8, 6)
	item.draw_circle(center, 12, INK)
	item.draw_circle(center, 10, Color("#ff5731"))
	var font := item.get_theme_font("font", "Title")
	item.draw_string(
		font, center + Vector2(-10, 5), str(count), HORIZONTAL_ALIGNMENT_CENTER, 20, 15, Color.WHITE
	)
