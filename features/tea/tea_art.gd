extends RefCounted

const COLORS := {
	"#": Palette.NIGHT,
	"o": Palette.LIGHT,
	"v": Palette.LILAC,
	"b": Color("#507dc6"),
	"g": Palette.GOLD,
	"r": Palette.CORAL,
	"p": Color("#ffb980"),
	"m": Palette.MINT,
	"s": Color("#8b76b7"),
}
const NINA := [
	"   #####       ",
	"  #ooovv#      ",
	"  #ovvvv#      ",
	"  ##rrr#####   ",
	"  #ooovvvvvv#  ",
	" #oovvvvvoov#  ",
	" #ovvppppppp#  ",
	" #ovpp##p###p# ",
	" #vpp#oo#oo#p# ",
	" #spp#######p# ",
	"  #pprrppppp#  ",
	"   ##ppp#pp#   ",
	"   #vo####ov#  ",
	"  #vvoorroovv# ",
	" #vvvvooovvvv# ",
]
const SEMYON := [
	"               ",
	"    #######    ",
	"   #oooovvv#   ",
	"  #oovvvvvvv#  ",
	"  ##gg##gg###  ",
	" #g#mm##mm#gv# ",
	" #g#bb##bb#gv# ",
	"  ##pppppppv#  ",
	"  #p#ppp#ppp#  ",
	" #ppprrppppp#  ",
	"  #poooooopp#  ",
	"   #oo##ooo#   ",
	"  #booooooob#  ",
	" #bbbooooobbb# ",
	" #bbgbooobgbb# ",
]
const ITEMS := {
	"relay": ["  oo    ", "   oo   ", "    oo  ", "gg   ogg", "rr    rr", "gg    gg", "oooooooo"],
	"photo":
	[
		"  g  g  ",
		"g  gg  g",
		"   gg   ",
		"mmmmmmmm",
		"mbbmbbmb",
		"mmmmmmmm",
		"mbbmbbmb",
		"mmmmmmmm"
	],
	"spoon": ["     ooo", "    oooo", "    ooov", "   oovv ", "  oo    ", " oo     ", "oo      "],
	"mic":
	[
		"  ooo   ",
		" ommmo  ",
		" obbbo  ",
		"g omoo g",
		"g      g",
		" gggggg ",
		"   gg   ",
		"  gggg  "
	],
}


static func sprite(canvas: Control, pixels: Array, x: int, y: int, scale: int) -> void:
	for row in pixels.size():
		var line: String = pixels[row]
		for col in line.length():
			if line[col] != " ":
				canvas.draw_rect(
					Rect2(x + col * scale, y + row * scale, scale, scale), COLORS[line[col]]
				)


static func item(button: Button, id: String) -> void:
	sprite(button, ITEMS[id], 10, floori(button.size.y / 2) - 12, 3)


static func board(canvas: Control, route: TeaRoute) -> void:
	var y := floori(canvas.size.y / 2)
	var w := floori(canvas.size.x)
	var active := route.preview() if route.destination.is_empty() else route.destination
	for side in 2:
		var x := 0 if side == 0 else w - 61
		var place := "kitchen" if side == 0 else "workshop"
		var wall := Color("#994864") if side == 0 else Color("#375985")
		canvas.draw_rect(Rect2(x, y - 28, 61, 58), wall)
		canvas.draw_rect(
			Rect2(x + 5, y - 23, 51, 46), Palette.GOLD if active == place else Palette.PAPER
		)
		canvas.draw_rect(Rect2(x, y - 33, 61, 5), Palette.CORAL if side == 0 else Palette.MINT)
		sprite(canvas, NINA if side == 0 else SEMYON, x + 7, y - 21, 3)
		canvas.draw_rect(Rect2(x, y + 23, 61, 5), Palette.GOLD)
	canvas.draw_rect(Rect2(61, y + 26, w - 122, 7), Color("#cb6b56"))
	canvas.draw_rect(Rect2(61, y + 26, w - 122, 3), Palette.GOLD)
	for x in [65, w - 71]:
		canvas.draw_rect(Rect2(x, y + 24, 6, 11), Palette.GOLD)
	if route.stage == TeaRoute.Stage.QUIET:
		sprite(
			canvas,
			["#   #", "#####", "#o#o#" if route.noisy() else "#####", " ### "],
			36,
			y + 12,
			4
		)
	if route.stage == TeaRoute.Stage.VISIT:
		_trail(canvas, floori(w / 2.0), y, active == "workshop")


static func _trail(canvas: Control, x: int, y: int, upstairs: bool) -> void:
	var direction := 1 if upstairs else -1
	for step in range(-3, 4):
		var left := x + step * 25
		var top := y + 65 + (step % 2) * 7 - step * 3
		canvas.draw_rect(Rect2(left - 2, top, 7, 9), Palette.MINT)
		canvas.draw_rect(Rect2(left - 10 * direction, top + 1, 4, 7), Palette.MINT)
	for side: int in [-1, 1]:
		var origin := x + side * 22
		canvas.draw_rect(Rect2(origin - 10, y - 53, 20, 17), Palette.PAPER)
		canvas.draw_rect(Rect2(origin - 8, y - 51, 16, 5), Color("#cd8053"))
		canvas.draw_rect(Rect2(origin + side * 12 - 2, y - 50, 5, 9), Palette.GOLD)
		canvas.draw_rect(Rect2(origin - 14, y - 36, 28, 4), Palette.CORAL)
		for dy in 5:
			canvas.draw_rect(
				Rect2(origin + (dy % 3) * side * 2, y - 58 - dy * 3, 4, 3), Palette.MINT
			)
