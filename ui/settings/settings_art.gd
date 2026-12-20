extends RefCounted

const RULE := Color("#d4af96")
const PIXELS := {
	"#": Palette.PLUM,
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
				canvas.draw_rect(Rect2(3 * x, 3 * y, 3, 3), PIXELS[pixel])


static func perforation(canvas: Control) -> void:
	for x in range(0, int(canvas.size.x) - 5, 10):
		canvas.draw_rect(Rect2(x, 0, 6, 2), RULE)


static func mark(canvas: Button, selected: bool) -> void:
	var pos := Vector2(10, floorf(canvas.size.y / 2) - 10)
	canvas.draw_rect(Rect2(pos, Vector2(20, 20)), Palette.PLUM)
	if selected:
		_check(canvas, pos, Palette.LIGHT)
	else:
		canvas.draw_rect(Rect2(pos + Vector2(2, 2), Vector2(16, 16)), Palette.LIGHT)


static func slider(canvas: Button, enabled: bool) -> void:
	var pos := Vector2(canvas.size.x - 54, floorf(canvas.size.y / 2) - 14)
	var fill := Palette.MINT if enabled else RULE
	canvas.draw_style_box(Palette.box(Palette.PLUM, 6), Rect2(pos, Vector2(52, 28)))
	canvas.draw_style_box(Palette.box(fill, 4), Rect2(pos + Vector2(2, 2), Vector2(48, 24)))
	var thumb := pos + Vector2(27 if enabled else 3, 3)
	canvas.draw_style_box(Palette.box(Palette.PLUM, 3), Rect2(thumb, Vector2(22, 22)))
	if enabled:
		_check(canvas, thumb + Vector2.ONE, Palette.LIGHT)
	else:
		canvas.draw_rect(Rect2(thumb + Vector2(6, 10), Vector2(10, 3)), Palette.LIGHT)


static func _check(canvas: Button, pos: Vector2, ink: Color) -> void:
	for x in range(6):
		var y := 11 - 2 * absi(x - 2)
		canvas.draw_rect(Rect2(pos + Vector2(3 + 2 * x, y), Vector2(4, 4)), ink)
