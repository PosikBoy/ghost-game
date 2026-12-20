class_name PipeBadge
extends Control

var pair := PackedStringArray()


func _init() -> void:
	name = "PipeBadge"
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(86, 38)
	hide()


func present(signs: PackedStringArray, pipe: Control) -> void:
	visible = signs.size() == 2
	if not visible:
		return
	var room := pipe.get_parent() as Control
	if get_parent() != room:
		if get_parent():
			reparent(room, false)
		else:
			room.add_child(self)
	var center := pipe.get_rect().get_center()
	position = (center - Vector2(43, 61)).clamp(Vector2.ZERO, room.size - size).floor()
	if signs != pair:
		pair = signs
		queue_redraw()


func _draw() -> void:
	if pair.size() != 2:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Palette.NIGHT)
	draw_rect(Rect2(1, 1, 84, 36), Palette.MINT, false, 2)
	AlbumArt.icon(self, pair[0], Vector2(19, 19), 2)
	AlbumArt.icon(self, pair[1], Vector2(67, 19), 2)
	draw_rect(Rect2(37, 18, 11, 3), Palette.GOLD)
	for i in 5:
		draw_rect(Rect2(43 + i, 14 + i, 3, 11 - 2 * i), Palette.GOLD)
