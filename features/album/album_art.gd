class_name AlbumArt
extends RefCounted

const Art := preload("res://features/tea/tea_art.gd")
const ICONS := {
	"cord":
	[
		"      ###",
		"      #g#",
		"    #######",
		"   #ogggggr#",
		"   #ogggggr#",
		"  #oggggggrr#",
		"  #oggggggrr#",
		" #ogggggggrrr#",
		"###############",
		" #g# #ooo#",
		" #g#  #o#   g",
		" #g#   #     g",
		" #g#       g",
		"#rrr#  g",
		"#ror#  g",
		" ###",
	],
	"tea":
	[
		"    o   m",
		"   o   m",
		"    o   m",
		"  #########",
		" #oorggggoo#",
		" #ogggggggo###",
		" #oooooooo#oo#",
		" #oommmmmmo##o#",
		" #oomrmmrmo##o#",
		" #oommrrmmo#oo#",
		" #oommmmmmo###",
		"  #oooooov#",
		"   #######",
		"##############",
		" #mmmmmmmmmm#",
		"  ##########",
	],
	"slippers":
	[
		"         #####",
		"        #ogggg#",
		"        #ogrrg#",
		"        #grorg#",
		"  ####  #grrrg#",
		" #ogggr# #ggggg#",
		" #ogrrg# #mmmm#",
		" #grorg# #mmmm#",
		" #grrrg#  #mm#",
		"  #gggg#  #mm#",
		"  #mmmm#   ##",
		"  #mmmm#",
		"   #mm#",
		"   #mm#",
		"    ##",
	],
	"lawyer":
	[
		"  ##        ##",
		"  #g#      #g#",
		"  #gr######rg#",
		"  #grggggggrg#",
		"  #gggrggrggg#",
		" #gggggggggggg#",
		" #gooooggoooog#",
		" #go##oggo##og#",
		" #go##oggo##og#",
		"##gggoo##ooggg#",
		" #ggoooooooogg#",
		"##ggoo#oo#oogg##",
		"  #ggo####ogg#",
		"   #gggooggg#",
		"    ########",
	],
	"weekend":
	[
		"  ###      ###",
		" #ogr# ## #ogr#",
		"#ogrr######rrog#",
		"#rr##rrrrrr##rr#",
		"###rroooooorr###",
		" #rrooo##ooorr#",
		" #rooo#oo##oor#",
		" #roooo##oooor#",
		" #roooooooooor#",
		" #rooooooooor#",
		" #rrooooooorr#",
		"  #rrooooorr#",
		"   #rrrrrrr#",
		"   #########",
		"  #gg#    #gg#",
		"  ####    ####",
	],
}


static func icon(canvas: CanvasItem, id: String, center: Vector2, pixel: int = 1) -> void:
	if not ICONS.has(id):
		return
	var pixels: Array = ICONS[id]
	var corner := center.floor() - Vector2(8, 8) * pixel
	for y in pixels.size():
		var line: String = pixels[y]
		for x in line.length():
			var code := line[x]
			if code != " ":
				var pos := corner + Vector2(x, y) * pixel
				canvas.draw_rect(Rect2(pos, Vector2.ONE * pixel), Art.COLORS[code])
