class_name ShopIcons
extends RefCounted

const Art := preload("res://ui/header_art.gd")
const ACCENTS := {
	"a": Color("#b9dcf9"),
	"m": Color("#9ffff1"),
	"t": Color("#34deca"),
	"s": Color("#12879a"),
	"l": Color("#b4ff71"),
	"e": Color("#44e745"),
	"f": Color("#12a84f"),
}
const ICONS := {
	"shop":
	[
		"   ##########   ",
		"  #rrwwrrwwrr#  ",
		"  #ppwwppwwpp#  ",
		" #rrrwwrrwwrrr# ",
		" #rrwwwrrwwwrr# ",
		"#rrrwwwrrwwwrrr#",
		"#rrrwwwrrwwwrrr#",
		"#dd#aabddbaa#dd#",
		" ##b########b## ",
		"  #g#baba#ba#g# ",
		"  #g#aba#bba#g# ",
		" ############## ",
		" #wyyyyyyyyyyg# ",
		"  #gggggggggo#  ",
		"  #oooooooooo#  ",
		"   ##########   ",
	],
	"gear":
	[
		"      ####      ",
		"  ##  #ww#  ##  ",
		" #ww##wwww##ww# ",
		" #wwwwwwwwwwwa# ",
		"  #wwwwwwwwwa#  ",
		"  #www####wwa#  ",
		"##www#bbba#waa##",
		"#wwww#b  a#wwwa#",
		"#awww#b  a#wwaa#",
		"##aww#aaaa#waa##",
		"  #aww####waab# ",
		"  #awwwwwwwab#  ",
		" #wwwawwwwaawa# ",
		" #aa##aaaa##ab# ",
		"  ##  #ab#  ##  ",
		"      ####      ",
	],
	"income":
	[
		"        ########",
		"       #lllllle#",
		"        #eeeeef#",
		"     ##  #eeeef#",
		"    #ll##ee#lef#",
		"   #leeffe# #ef#",
		"  #lef#ef#   #f#",
		" #lef# ##  ## # ",
		"#lef#     #yy#  ",
		"#ef#      #wg#  ",
		" ##   ### #gg#  ",
		"     #yy# #gg#  ",
		" ### #wg# #gg#  ",
		"#yy# #gg# #gg#  ",
		"#go# #go# #go#  ",
		"#### #### ####  ",
	],
	"echo":
	[
		" ##     ##      ",
		" #m#   #m#      ",
		" #wm###mt#   w  ",
		" #wmmmmmt#    m ",
		"#wmmmmmmtt#w  m ",
		"#mm#mmm#mt# m  m",
		"#mm#mmm#mt# t  m",
		"#mpmm#mmpt# m  t",
		"#mmtttttts# t  m",
		"#mttttttts#w  m ",
		" #tttttts#    m ",
		" #ttttttss#  w  ",
		"#tt##ts##s#     ",
		"#s#  #s# #      ",
		" #    #         ",
		"                ",
	],
	"close":
	[
		"                ",
		"  ###      ###  ",
		" #www#    #www# ",
		" #wwww#  #wwww# ",
		" #awwww##wwwwa# ",
		"  #awwwwwwwwa#  ",
		"   #awwwwwwa#   ",
		"    #awwwwa#    ",
		"    #awwwwa#    ",
		"   #wwwwwwww#   ",
		"  #wwwwwwwwww#  ",
		" #wwwwwaawwwww# ",
		" #awwwa##awwwa# ",
		" #baaa#  #aaab# ",
		"  ####    ####  ",
		"                ",
	],
	"radio":
	[
		"           ##   ",
		"          #w#   ",
		"         #a#    ",
		"   ###  #a#     ",
		"  #bbb##a# ###  ",
		" ############## ",
		"#pppppppppppppr#",
		"#prrrrrrrrrrrrd#",
		"#pr#r#r######rd#",
		"#pr#r#r#myyg#rd#",
		"#pr#r#r######rd#",
		"#pr#r#rrr##rrrd#",
		"#pr#r#rr#wa#rrd#",
		"#rrrrrrrr##rrrd#",
		"#dddddddddddddd#",
		" ############## ",
	],
}


static func draw(target: Control, id: String, center: Vector2, zoom: int = 2) -> void:
	var rows: Array = ICONS[id]
	var origin := center.floor() - Vector2(8, 8) * zoom
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var pixel: String = row[x]
			if pixel == " ":
				continue
			var color: Color = ACCENTS[pixel] if pixel in ACCENTS else Art.PIXELS[pixel]
			target.draw_rect(Rect2(origin + Vector2(x, y) * zoom, Vector2.ONE * zoom), color)
