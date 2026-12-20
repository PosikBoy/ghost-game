class_name RoomHeader
extends Control

const Art := preload("res://ui/header_art.gd")

var points: int = 0
var large: bool = false


func _init() -> void:
	custom_minimum_size.y = 58
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := floorf(size.y / 2)
	var zoom := 3 if size.x >= 142 else 2
	var left := 16 * zoom + 3
	var width := size.x - left - 6
	var well := Rect2(6 * zoom, center - 27, size.x - 6 * zoom, 54)
	draw_style_box(Palette.box(Color("#5383ab"), 10), well)
	draw_style_box(Palette.box(Art.INK, 10), well.grow_side(SIDE_BOTTOM, -2))
	draw_style_box(Palette.box(Color("#193957"), 8), well.grow_individual(-2, -4, -2, -4))
	Art.sprite(self, Art.TOKEN, Vector2(8 * zoom, center), zoom)
	Art.caption(self, tr("game.fear"), Vector2(left, center - 9), width, 16 if large else 14)
	Art.caption(self, str(points), Vector2(left, center + 19), width, 34 if large else 31)
