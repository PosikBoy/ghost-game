class_name SwitchArt
extends Control

const RewireArt := preload("res://features/switchboard/rewire_art.gd")
const Art := preload("res://features/tea/tea_art.gd")
const INDICATOR := ["   mm   ", "  moom  ", "  moom  ", "   mm   ", " gggggg ", " g####g "]
const NIGHT := ["   gg   ", "  goog  ", " goooog ", "gggggggg", "   rr   ", "  rrrr  "]
const BOWL := [
	"    gg gg    ",
	"   gppgppg   ",
	"  #ooooooo#  ",
	"  #rrrrrrr#  ",
	"   #rrgrr#   ",
	"   #ooooo#   ",
	"    #####    "
]
const LAMP := [
	"       #######       ",
	"      #ggggggg#      ",
	"     #gooooooog#     ",
	"    #goooooooooog#   ",
	"   #gooooooooooog#   ",
	"  #gooooooooooooog#  ",
	" #ggggggggggggggggg# ",
	" ################### ",
	"         #r#         ",
	"         #r#         ",
	"       ##rrr##       ",
	"      #ggggggg#      ",
	"      #########      "
]
const MOUSTACHE := [
	"     ###   ###     ",
	" #  ##### #####  # ",
	"## ############# ##",
	" ################# ",
	"  ######   ######  "
]

var _scene := -1


func _init() -> void:
	size_flags_vertical = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true


static func item(button: Button, id: String) -> void:
	var icon: Array = INDICATOR if id == "indicator" else NIGHT
	if id in Art.ITEMS:
		icon = Art.ITEMS[id]
	Art.sprite(button, icon, 8, floori(button.size.y / 2) + 4, 2)


func present(scene: int) -> void:
	_scene = scene
	queue_redraw()


func _draw() -> void:
	if _scene == Switchboard.REWIRE:
		RewireArt.draw(self, LAMP)
		return
	var zoom := maxf(1, floorf(minf(size.x / 148, size.y / 120) * 4) / 4)
	var origin := (size * 0.5 - Vector2(74, 60) * zoom).floor()
	draw_set_transform(origin, 0, Vector2.ONE * zoom)
	var x := ceili(origin.x / zoom) + 1
	var y := ceili(origin.y / zoom) + 1
	_box(-x, -y, 148 + 2 * x, 120 + 2 * y, ShopTheme.INK)
	_box(-x, 7, 148 + 2 * x, 67, Palette.SURFACE)
	for j in range(10, 74, 12):
		for i in range(-x, 148 + x, 12):
			_box(i, j, 2, 2, Color("#695080"))
	_box(-x, 60, 148 + 2 * x, 24, Palette.PLUM)
	_box(-x, 60, 148 + 2 * x, 2, Palette.LILAC)
	for i in 4:
		_box(-x, 83 + i * 10, 148 + 2 * x, 8, Color("#65426a"))
		_box(-x, 83 + i * 10, 148 + 2 * x, 2, Color("#a56d76"))
	_window(8, Art.NINA, Color("#a44261"))
	_window(97, Art.SEMYON, ShopTheme.STEEL)
	_box(69, 0, 3, 25, Palette.GOLD)
	Art.sprite(self, NIGHT, 59, 20, 3)
	_box(26, 93, 96, 17, Palette.NIGHT)
	_box(28, 91, 92, 17, Color("#ae4254"))
	_box(32, 94, 84, 11, Palette.GOLD)
	_box(34, 96, 80, 7, Color("#ae4254"))
	match _scene:
		0:
			Art.sprite(self, DoorArt.CAT, 38, 55, 3)
			Art.sprite(self, BOWL, 75, 78, 3)
		1:
			for left in [12, 96]:
				Art.sprite(self, DoorArt.SLIPPER, left, 75, 3)
				_spark(left + 18, 68)
		2:
			Art.sprite(self, LAMP, 42, 57, 3)
			Art.sprite(self, MOUSTACHE, 45, 70, 3)
			_spark(34, 65)
			_spark(113, 81)
		_:
			_radio()


func _window(x: int, sprite: Array, wall: Color) -> void:
	_box(x, 15, 43, 48, Palette.NIGHT)
	_box(x + 2, 17, 39, 44, wall)
	_box(x + 5, 23, 33, 32, Palette.PAPER)
	Art.sprite(self, sprite, x + 7, 25, 2)
	_box(x + 1, 55, 41, 5, Palette.GOLD)
	_box(x + 1, 58, 41, 2, Color("#d46d52"))


func _radio() -> void:
	_box(44, 58, 3, 19, Palette.LILAC)
	_box(40, 69, 68, 30, Palette.NIGHT)
	_box(42, 71, 64, 25, Palette.CORAL)
	_box(66, 75, 36, 10, Palette.PAPER)
	_box(89, 75, 2, 10, Palette.NIGHT)
	for i in 4:
		_box(46 + i * 5, 75, 3, 17, Palette.NIGHT)
	for i in 3:
		_box(70 + 12 * i, 88, 7, 5, Palette.MINT)
	_spark(37, 74)
	_spark(111, 64)


func _spark(x: int, y: int) -> void:
	_box(x - 1, y - 5, 3, 11, Palette.MINT)
	_box(x - 5, y - 1, 11, 3, Palette.MINT)
	_box(x - 1, y - 1, 3, 3, Palette.LIGHT)


func _box(x: int, y: int, w: int, h: int, ink: Color) -> void:
	draw_rect(Rect2(x, y, w, h), ink)
