class_name TeaTrace
extends Control

const Art := preload("res://features/tea/tea_art.gd")
const GLASS := [
	"##########  ",
	"#oooooooo#  ",
	"#rrrrrrrr###",
	"#gggggggg#o#",
	"#gggggggg# #",
	"#gggggggg#o#",
	"#gggggggg###",
	" #oooooo#   ",
	" ########   "
]
const DOILY := [
	" o o o o o o o ",
	"o#o#o#o#o#o#o#o",
	" ooooooooooooo ",
	"ooooooooooooooo",
	" ooooooooooooo ",
	"o#o#o#o#o#o#o#o",
	" o o o o o o o "
]
var _destination := ""


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


static func glass(button: Button) -> void:
	Art.sprite(button, GLASS, 6, floori(button.size.y / 2) - 9, 2)


func present(room: String, destination: String) -> void:
	visible = room == destination
	if _destination != destination:
		_destination = destination
		queue_redraw()


func _draw() -> void:
	var upstairs := _destination == "workshop"
	var center := Workshop.CENTER if upstairs else Kitchen.CENTER
	var height := 86.0 if upstairs else 116.0
	var zoom := maxf(1, floorf(minf(size.x / 150.0, size.y / height) * 4.0) / 4.0)
	draw_set_transform((size * 0.5 - center * zoom).floor(), 0, Vector2.ONE * zoom)
	if upstairs:
		Art.sprite(self, Art.NINA, 75, 38, 2)
		Art.sprite(self, DOILY, 32, 69, 2)
		draw_rect(Rect2(33, 72, 28, 4), Palette.NIGHT)
		draw_rect(Rect2(49, 72, 14, 3), Palette.CORAL)
		draw_rect(Rect2(30, 73, 17, 1), Palette.MINT)
	else:
		Art.sprite(self, Art.SEMYON, 99, 54, 2)
		Art.sprite(self, GLASS, 91, 77, 2)
	for i in 4:
		var x := 36 + i * 7 if upstairs else 143 - i * 7
		var y := 86 + i % 2 * 4 if upstairs else 108 + i % 2 * 4
		draw_rect(Rect2(x, y, 4, 3), Palette.MINT)
		draw_rect(Rect2(x + (4 if upstairs else -2), y, 2, 2), Palette.LIGHT)
