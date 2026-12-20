extends RefCounted

const People := preload("res://features/tea/tea_art.gd")
const PIXELS := {
	"#": ShopTheme.INK,
	"o": Palette.LIGHT,
	"m": Palette.MINT,
	"r": Palette.CORAL,
	"*": Palette.GOLD,
}
const PAW := [
	"                ",
	"     oo   oo    ",
	"    oooo oooo   ",
	"    oooo oooo   ",
	" oo voov voovoo ",
	"oooo vv   vv ooo",
	"oooo         ooo",
	"voov  ooooo  oov",
	" vv  ooooooo vv ",
	"    ooopppooo   ",
	"   ooopppppooo  ",
	"  oooopppppoooo ",
	"  ooooooooooooo ",
	"  voooov voooov ",
	"   vvvv   vvvv  ",
	"                ",
]
const WHISK := [
	"         ooooo   ",
	"       oo  oo oo ",
	"      o   o  o o ",
	"     o   o   o o ",
	"     o  o   o  o ",
	"     o o   o  o  ",
	"     oo  oo oo   ",
	"     mooovoo     ",
	"    mmomvv       ",
	"   rrgmm         ",
	"  rgrrv          ",
	" rgrrv           ",
	"rgrrv            ",
	"rrrv             ",
	" vr              ",
	"                 ",
]
const GHOST := [
	"      ##          ##      ",
	"      #o#        #o#   *  ",
	"      #ro########or#  *** ",
	"      #rooooooooorm#   *  ",
	"     #oooooooooooomm#     ",
	"  *  #oooo#oooo#ooom#     ",
	" *** #oooo#oooo#ooom#     ",
	"  *  #oorroooooorrmm#     ",
	"     #ooooo####ooomm#     ",
	"    #ooooooo##oooomm#     ",
	"   #oooooomoooooommmm#    ",
	"   #moo#mmoooooom#oom#    ",
	"    ###moooooooomm###     ",
	"     #ooooooooooommm#  *  ",
	"    #oooooooooooommm# *** ",
	"   #oooooooooooommmm#  *  ",
	"  #ommmmooommmomm##m#     ",
	"  #mm##mmomm#mmm#  ##     ",
	"   ##  #mmm# ###          ",
	"        ###               ",
]


static func mascot(canvas: Control) -> void:
	for y in range(GHOST.size()):
		for x in range(GHOST[y].length()):
			var pixel: String = GHOST[y][x]
			if pixel != " ":
				canvas.draw_rect(Rect2(2 * x, 2 * y, 2, 2), PIXELS[pixel])


static func tab(canvas: Button) -> void:
	var bar := Rect2(14, canvas.size.y - 8, canvas.size.x - 28, 4)
	canvas.draw_style_box(Palette.box(Palette.PAPER, 2), bar)


static func sample(canvas: Control) -> void:
	People.sprite(canvas, People.NINA, 10, floori(canvas.size.y / 2) - 22, 3)


static func prop(canvas: Button, id: String) -> void:
	var area := Rect2(8, 52, 42, 44)
	canvas.draw_style_box(Palette.box(ShopTheme.INK, 7), area)
	match id:
		"Rewire":
			People.sprite(canvas, People.SEMYON, 14, 58, 2)
		"Hand":
			People.sprite(canvas, WHISK, 12, 57, 2)
		"Flour":
			People.sprite(canvas, PAW, 13, 58, 2)


static func mark(canvas: Button, selected: bool) -> void:
	var pos := Vector2(10, floorf(canvas.size.y / 2) - 10)
	canvas.draw_rect(Rect2(pos, Vector2(20, 20)), ShopTheme.INK)
	if selected:
		var rim := Palette.box(Color.TRANSPARENT, 6)
		rim.set_border_width_all(2)
		rim.border_color = Color("#82ecff")
		canvas.draw_style_box(rim, Rect2(Vector2.ZERO, canvas.size).grow(-2))
		_check(canvas, pos, Color.WHITE)
	else:
		canvas.draw_rect(Rect2(pos + Vector2(2, 2), Vector2(16, 16)), Color("#648bb5"))


static func slider(canvas: Button, enabled: bool, card: bool) -> void:
	var pos := Vector2(canvas.size.x - 60, 10 if card else floorf(canvas.size.y / 2) - 14)
	var fill := ShopTheme.GREEN if enabled else Color("#adcae6")
	canvas.draw_style_box(Palette.box(ShopTheme.INK, 6), Rect2(pos, Vector2(52, 28)))
	canvas.draw_style_box(Palette.box(fill, 4), Rect2(pos + Vector2(2, 2), Vector2(48, 24)))
	var thumb := pos + Vector2(27 if enabled else 3, 3)
	canvas.draw_style_box(Palette.box(ShopTheme.INK, 3), Rect2(thumb, Vector2(22, 22)))
	if enabled:
		_check(canvas, thumb + Vector2.ONE, Palette.LIGHT)
	else:
		canvas.draw_rect(Rect2(thumb + Vector2(6, 10), Vector2(10, 3)), Palette.LIGHT)


static func _check(canvas: Button, pos: Vector2, ink: Color) -> void:
	for x in range(6):
		var y := 11 - 2 * absi(x - 2)
		canvas.draw_rect(Rect2(pos + Vector2(3 + 2 * x, y), Vector2(4, 4)), ink)
