extends RefCounted

const PIXELS := {
	"#": ShopTheme.INK,
	"o": Palette.LIGHT,
	"m": Palette.MINT,
	"r": Palette.CORAL,
	"*": Palette.GOLD,
}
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


static func rule(canvas: Control) -> void:
	canvas.draw_rect(Rect2(0, 0, canvas.size.x, 1), Color("#25496f"))
	canvas.draw_rect(Rect2(0, 1, canvas.size.x, 1), Color("#6589b5"))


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


static func slider(canvas: Button, enabled: bool) -> void:
	var pos := Vector2(canvas.size.x - 60, floorf(canvas.size.y / 2) - 14)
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
