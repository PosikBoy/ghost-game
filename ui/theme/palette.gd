class_name Palette
extends RefCounted

const NIGHT := Color("#231a3c")
const PLUM := Color("#483464")
const SURFACE := Color("#392959")
const PAPER := Color("#fff0d0")
const LIGHT := Color("#fff9e9")
const MINT := Color("#99e5d2")
const GOLD := Color("#ffc574")
const LILAC := Color("#bc98ff")
const CORAL := Color("#ff7166")


static func box(color: Color, radius: int = 12, margin: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(margin)
	return style


static func button(node: Button, color: Color, ink: Color) -> void:
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		node.add_theme_color_override(key, ink)
	node.add_theme_color_override("font_disabled_color", LIGHT)
	for key in ["normal", "hover", "pressed", "disabled"]:
		var fill := color
		if key == "hover":
			fill = color.lightened(0.08)
		if key == "disabled":
			fill = PLUM
		var style := box(fill, 14, 5)
		style.shadow_color = fill.darkened(0.35)
		style.shadow_offset = Vector2(0, 1 if key == "pressed" else 4)
		style.shadow_size = 1
		node.add_theme_stylebox_override(key, style)


static func action(
	parent: Container, id: String, title: String, callback: Callable, color: Color = PLUM
) -> ActionButton:
	var item := ActionButton.new()
	item.name = id
	item.text = title
	item.custom_minimum_size = Vector2(48, 48)
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if callback.is_valid():
		item.confirmed.connect(callback)
	button(item, color, LIGHT if color == PLUM else NIGHT)
	parent.add_child(item)
	return item
