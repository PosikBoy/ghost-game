class_name DoorArt
extends Control

const Art := preload("res://features/tea/tea_art.gd")
const SLIPPER := [
	"    #######  ",
	"   #oooooog# ",
	"   #grrrrgg# ",
	"  #grrorrgg# ",
	"###grrorrrg# ",
	"#ggggggggggg#",
	"#ooooooooooo#",
	" ############",
]
const CAT := [
	"  ##      ##     ",
	"  #g#    #g#   ##",
	"  #gg####gg#  #g#",
	"  #gggggggg# #gg#",
	" #g#oggg#ogg##g# ",
	" #g##ggg##gg##g# ",
	" #ggooroogg##gg# ",
	"  #ggggggg#ggg#  ",
	"  #mmoommm#ggg#  ",
	"  #ggmmggg#ggg#  ",
	"  #ogggogg#gg#   ",
	"  #oo#oo##ggg#   ",
	"  ############   ",
]
var _scene := ""
var _order := ""


func _init() -> void:
	clip_contents = true
	custom_minimum_size.y = 74
	mouse_filter = MOUSE_FILTER_IGNORE


func present(scene: String, order: String) -> void:
	if _scene != scene or _order != order:
		_scene = scene
		_order = order
		queue_redraw()


func _draw() -> void:
	if not _scene.is_empty():
		_landing()
		return
	var y := floori(size.y / 2)
	var w := floori(size.x)
	var mid := floori(w / 2.0)
	var order := _order
	var first := 0 if order == "lawyer" else 1
	draw_rect(Rect2(0, y - 36, w, 70), ShopTheme.INK)
	for i in 4:
		draw_rect(Rect2(0, y - 34 + 16 * i, w, 2), Palette.SURFACE)
	for side in 2:
		var x := 10 if side == 0 else w - 80
		var frame := Color("#b64f58") if side == 0 else ShopTheme.STEEL
		draw_rect(Rect2(x, y - 32, 70, 64), frame)
		draw_rect(Rect2(x + 5, y - 25, 60, 55), Palette.PAPER)
		Art.sprite(self, Art.NINA if side == 0 else Art.SEMYON, x + 12, y - 19, 3)
		draw_rect(Rect2(x, y + 26, 70, 6), Palette.GOLD)
		if order != "":
			var number := "1" if first == side else "2"
			var badge := Vector2(x + 61, y - 23)
			draw_rect(Rect2(badge - Vector2(11, 11), Vector2(22, 22)), Palette.GOLD)
			draw_string(
				get_theme_default_font(),
				badge + Vector2(-5, 6),
				number,
				HORIZONTAL_ALIGNMENT_LEFT,
				-1,
				17,
				Palette.NIGHT
			)
	var direction := -1 if first == 1 else 1
	var wire := Palette.MINT if order != "" else Palette.LILAC
	draw_rect(Rect2(80, y - 2, w - 160, 4), wire)
	if order == "":
		for offset: int in [-18, 18]:
			draw_circle(Vector2(mid + offset, y), 9, Palette.GOLD)
			draw_circle(Vector2(mid + offset, y), 5, Palette.NIGHT)
	else:
		for i in 5:
			draw_rect(Rect2(mid - i * 4 * direction, y - 2 - i * 3, 5, 5), wire)
			draw_rect(Rect2(mid - i * 4 * direction, y - 2 + i * 3, 5, 5), wire)


func _landing() -> void:
	var zoom := maxf(1, floorf(minf(size.x / 148, size.y / 134) * 4) / 4)
	var origin := (size * 0.5 - Vector2(74, 67) * zoom).floor()
	draw_set_transform(origin, 0, Vector2.ONE * zoom)
	var x := ceili(origin.x / zoom) + 1
	var y := ceili(origin.y / zoom) + 1
	_box(-x, -y, 148 + 2 * x, 134 + 2 * y, ShopTheme.INK)
	_box(-x, 14, 148 + 2 * x, 120 + y, Palette.SURFACE)
	_box(-x, 65, 148 + 2 * x, 69 + y, Palette.PLUM)
	for j in range(3, 132, 22):
		for i in range(-x + 5, 148 + x, 21):
			_box(i, j, 2, 2, Color("#665080"))
	_window()
	var lawyer := _scene == "lawyer"
	_door(98, 9, false, 2 if lawyer else 1)
	_door(5, 72, true, 1 if lawyer else 2)
	_box(86, 57, 62 + x, 6, Palette.NIGHT)
	_box(86, 57, 62 + x, 2, Palette.GOLD)
	for i in 6:
		var step := 54 + 10 * i
		var top := 111 - 9 * i
		_box(step, top, 44, 10, Palette.NIGHT)
		_box(step, top, 44, 3, Palette.LILAC)
		_box(step, top + 3, 43, 2, Color("#9371c9"))
	_box(-x, 120, 148 + 2 * x, 14 + y, Palette.NIGHT)
	_box(-x, 120, 148 + 2 * x, 3, Palette.GOLD)
	_radio()
	if lawyer:
		Art.sprite(self, CAT, 55, 30, 2)
		_box(67, 14, 16, 13, Palette.PAPER)
		_box(69, 26, 4, 4, Palette.PAPER)
		_box(74, 16, 2, 5, Palette.CORAL)
		_box(74, 23, 2, 2, Palette.CORAL)
	else:
		Art.sprite(self, SLIPPER, 84, 68, 2)
		Art.sprite(self, SLIPPER, 62, 86, 2)
		for i in 3:
			_box(114 + i * 5, 75 - i * 4, 5, 2, Palette.MINT)
			_box(91 + i * 5, 94 - i * 4, 5, 2, Palette.MINT)


func _door(x: int, y: int, nina: bool, number: int) -> void:
	var wall := Color("#ab4d6c") if nina else ShopTheme.STEEL
	_box(x, y, 45, 48, Palette.NIGHT)
	_box(x + 2, y + 2, 41, 46, wall)
	_box(x + 5, y + 5, 35, 43, Palette.GOLD)
	_box(x + 5, y + 7, 35, 34, Palette.PAPER)
	Art.sprite(self, Art.NINA if nina else Art.SEMYON, x + 7, y + 11, 2)
	_box(x + 4, y + 41, 37, 5, Palette.NIGHT)
	_box(x + 4, y + 41, 37, 2, Palette.GOLD)
	_box(x + 16, y - 4, 14, 10, Palette.NIGHT)
	_box(x + 17, y - 3, 12, 8, Palette.GOLD)
	var digit := (
		["  #  ", " ##  ", "  #  ", "  #  ", "  #  ", "#####"]
		if number == 1
		else ["#####", "    #", "    #", "#####", "#    ", "#####"]
	)
	Art.sprite(self, digit, x + 20, y - 2, 1)


func _window() -> void:
	_box(7, 8, 43, 51, Palette.NIGHT)
	_box(10, 11, 37, 45, Color("#596aaf"))
	_box(10, 34, 37, 22, Color("#8885d2"))
	draw_circle(Vector2(22, 22), 7, Palette.PAPER)
	draw_circle(Vector2(25, 20), 6, Color("#596aaf"))
	for i in 4:
		var top := 37 + (i * 5) % 9
		_box(10 + 9 * i, top, 8, 56 - top, Palette.PLUM)
		_box(13 + 9 * i, top + 3, 2, 4, Palette.GOLD)
	_box(28, 11, 2, 45, Palette.NIGHT)
	_box(10, 30, 37, 2, Palette.NIGHT)
	_box(5, 58, 47, 3, Palette.LILAC)


func _radio() -> void:
	_box(84, 39, 2, 8, Palette.MINT)
	_box(80, 44, 26, 13, Palette.NIGHT)
	_box(82, 46, 22, 9, Palette.CORAL)
	_box(90, 47, 12, 3, Palette.PAPER)
	_box(97, 47, 1, 3, Palette.NIGHT)
	for i in 3:
		_box(83 + i * 2, 47, 1, 7, Palette.NIGHT)
	_box(99, 51, 3, 3, Palette.GOLD)


func _box(x: int, y: int, w: int, h: int, ink: Color) -> void:
	draw_rect(Rect2(x, y, w, h), ink)
