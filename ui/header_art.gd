extends RefCounted

const INK := Color("#14213d")
const WHITE := Color("#fffdf4")
const GAIN := Color("#70f18b")
const GOLD := Color("#ffbd24")
const PIXELS := {
	"#": INK,
	"w": WHITE,
	"g": GOLD,
	"y": Color("#fff17c"),
	"o": Color("#ff8624"),
	"p": Color("#ffac82"),
	"r": Color("#ff5641"),
	"d": Color("#bc3047"),
	"b": Color("#648bc0"),
}
const TOKEN := [
	"         ##     ",
	"       ##g#     ",
	"      #wyog#    ",
	"     #wyyog#    ",
	"    #wyygggo#   ",
	"  ##wyygggggo#  ",
	" #wyygggggggoo# ",
	" #wyggggggggoo# ",
	"#wyggggggggggoo#",
	"#yggg##gggg##oo#",
	"#yggg##gggg##oo#",
	"#yggg##gggg##oo#",
	"#ggrrggg##gggro#",
	"#ggggggggggggoo#",
	"#ggoogggooggooo#",
	"#oo##ooo##ooooo#",
	"#o#  #oo# #oo## ",
	"##    ##   ##   ",
]
const LAMP := [
	"        ##        ",
	"        ##        ",
	"       ####       ",
	"       #bb#       ",
	"      ######      ",
	"     #pprrrd#     ",
	"     #pprrrd#     ",
	"    #pprrrrrd#    ",
	"    #wwrrrrrd#    ",
	"   #pprrrrrrdd#   ",
	"   #prrrrrrddd#   ",
	"  #rrrddddddddd#  ",
	" ################ ",
	" #ggyyyywwyyyygg# ",
	" ######wwww###### ",
	"   #  #yywy#   g  ",
	"  g#g  #gg#  g  g ",
	"  #g#   ##    g   ",
	"  ###   gg        ",
	"                  ",
]


static func sprite(target: Control, pixels: Array, center: Vector2, zoom: int) -> void:
	var extent := Vector2(pixels[0].length(), pixels.size()) * zoom
	var origin := (center - extent / 2).floor()
	for y in pixels.size():
		var row: String = pixels[y]
		var x := 0
		while x < row.length():
			var end := x + 1
			while end < row.length() and row[x] == row[end]:
				end += 1
			if row[x] != " ":
				var pos := origin + Vector2(x, y) * zoom
				target.draw_rect(Rect2(pos, Vector2(end - x, 1) * zoom), PIXELS[row[x]])
			x = end


static func panel(target: Control, rect: Rect2, face: Color, light: Color, shade: Color) -> void:
	target.draw_style_box(Palette.box(INK, 9), rect)
	target.draw_style_box(Palette.box(shade, 7), rect.grow(-2))
	target.draw_style_box(Palette.box(light, 7), rect.grow_individual(-2, -2, -2, -6))
	target.draw_style_box(Palette.box(face, 5), rect.grow_individual(-4, -5, -4, -7))


static func caption(
	target: Control, value: String, origin: Vector2, width: float, pt: int, color := WHITE
) -> void:
	var font := target.get_theme_font("font", "Title")
	var align := HORIZONTAL_ALIGNMENT_CENTER
	while pt > 10 and font.get_string_size(value, align, -1, pt).x > width:
		pt -= 1
	target.draw_string_outline(font, origin, value, align, width, pt, 4, INK)
	target.draw_string(font, origin, value, align, width, pt, color)
