class_name FlourArt
extends Control

const PAINT := {
	"#": Kitchen.INK,
	"v": Kitchen.VIOLET,
	"s": Kitchen.WINE,
	"r": Kitchen.CORAL,
	"g": Kitchen.GOLD,
	"y": Kitchen.BUTTER,
	"c": Kitchen.WOOD,
	"o": Kitchen.LIGHT,
	"b": Kitchen.ICE,
	"t": Kitchen.TEAL,
	"m": Kitchen.MINT,
}
const SIEVE := [
	"       #######",
	"       #ggogg#",
	"      ##ggogg##",
	"       ##ggg##",
	"  o     ##g##      o",
	" ooo     ###      ooo",
	"  o       #        o",
	"        oooo             ###",
	"     ###ooooo###       ##rrr#",
	"   ##booooooooob##   ##rrgg#",
	"  #brooooooooooort###rrgg##",
	" #moooooooooooooobm#ggg##",
	" #tmmmbbbbbbbbbbmmmg###",
	"  #tttmmmmmmmmtttt##",
	"  ##ttttttttttttt##",
	"   #bobobobobobob#",
	"   #vbvbvbvbvbvbv#",
	"    #obobobobobo#",
	"     #bvbvbvbvb#",
	"      #########",
	"   o   b o  b     o",
	"  sssooooboooosssss",
	"    ssssssssssss",
]
const BOWL := [
	"     ##########",
	"   ##mmmmmmmmmm##",
	"  #mbboooooooobbm#",
	"  #tmmmbbbbbbmmmt#",
	"  #tttmmmmmmmmttt#",
	" #mmtttttoottttttm#",
	" #mmttooooooootttt#",
	"#mmmtttttootttttttt#",
	"#tttttttttttttttttt#",
	" ##################",
	"  ssssssssssssssss",
]
const SAUCER := [
	"     ##########",
	"  ###bbbbbbbbbb###",
	" #bboooooooooooobb#",
	"#bboooooooooooooobb#",
	"#boooooooooooooooob#",
	"#boooooooooooooooob#",
	"#boooooooooooooooob#",
	"#bboooooooooooooobb#",
	" #bboooooooooooobb#",
	"  #bbbbbbbbbbbbbb#",
	"   ##############",
	"     ssssssssss",
]
const CRUMBS := [
	"       ## ##",
	" s     ## ##  gg",
	" gg  ##      ##s",
	" sc  ## #### ##",
	"       ######   s",
	" g    ######## gg",
	"  sg  ###  ###  c",
]
const BISCUIT := [
	"    #####",
	"  ##yyygg##",
	" #yoygggssg#",
	" #oyggggssg#",
	"#yyg##gggggc#",
	"#ggg##gggygc#",
	"#gyggggg##gc#",
	"#ggggsgg##gc#",
	" #ggggggggc#",
	" #ccgggccc#",
	"  ##ccccc##",
	"    #####",
]
const HALF_BISCUIT := [
	"  ##   ##  #",
	"##yy###yy##g#",
	"#ggggggg##gc#",
	"#gyggsgg##gc#",
	" #ggggggggc#",
	" #ccgggccc#",
	"  ##ccccc##",
	"    #####",
]
const HAND := [
	"      ##",
	"   ## #r# ##",
	" # #r##r##r#",
	"#r##r##r##r#",
	"#r##r##r##r#",
	" #rrrrrrrr#",
	" #rrgrrrrr# ##",
	" #rrggrrrr##r#",
	" #rrrrrrrrrr#",
	"  #rrrrrrrr#",
	"  #rrrrrrr#",
	"   #rrrrr#",
	"    #####",
]
const PAW := [
	"   ##",
	"   ##  ##",
	"      ###",
	"##   ####",
	"##  #####",
	"    ######",
	"##  ######",
	"##   #####",
	"      ###",
	"   ##",
	"   ##",
]
const BOOT := [
	"  ####",
	" ######",
	"########",
	"## ## ##",
	"########",
	" #######",
	" ## ###",
	"  #####",
	"     ##",
	"   #####",
	"   #####",
	"   #####",
	"    ###",
]

var _place := ""
var _prints := 0
var _biscuit := ""


func present(place: String, prints: int, biscuit: String) -> void:
	if _place == place and _prints == prints and _biscuit == biscuit:
		return
	_place = place
	_prints = clampi(prints, 0, 3)
	_biscuit = biscuit
	queue_redraw()


func sieve_rect() -> Rect2:
	return Rect2(floorf(size.x / 2) - 30, size.y - 50, 58, 48)


func _draw() -> void:
	var corner := sieve_rect().position
	draw_set_transform(corner, 0.0, Vector2(2, 2))
	if _biscuit.is_empty():
		_stamp(SIEVE, 0, 1)
	if _place == "wall":
		_wall()
	elif _place == "bowl":
		_bowl()
	else:
		_stamp(BOWL, -59, 12)


func _bowl() -> void:
	_stamp(BOWL, -59, 12 if _biscuit.is_empty() else 3)
	for i in 3:
		var x := -9 - i * 12
		var y := 16 - i % 2 * 3
		_flour(x, y)
		if i < _prints:
			_stamp(PAW, x - 5, y - 5)

	if _biscuit.is_empty():
		return
	_stamp(SAUCER, -59, 12)
	if _biscuit == "waiting":
		_stamp(BISCUIT, -55, 10)
	elif _biscuit == "answered":
		_stamp(CRUMBS, -58, 14)


func _wall() -> void:
	# Follow the kitchen's floor seam as its camera zooms in and out.
	var kitchen := get_parent() as Kitchen
	var span := Kitchen.RADIATOR.y - Kitchen.SHADE.y
	var zoom := (kitchen.radiator_center().y - kitchen.lamp_center().y) / span
	var floor_y := kitchen.radiator_center().y + (103 - Kitchen.RADIATOR.y) * zoom
	draw_set_transform(Vector2(0, floor_y), 0.0, Vector2(2, 2))

	# Keep the middle print below the echo indicator at source row 82.
	var middle := mini(-9, 9 - floori((floor_y - kitchen.radiator_center().y) / 2))
	var steps := [Vector2i(16, 9), Vector2i(7, middle), Vector2i(8, -roundi(18 * zoom) - 7)]
	# Only the floor is dusted at first. The visitor carries the flour up the wall.
	for i in maxi(1, _prints):
		var point: Vector2i = steps[i]
		_flour(point.x, point.y)
		if i < _prints:
			_stamp(BOOT, point.x - 4, point.y - 6, i == 1)

	if _biscuit.is_empty():
		return
	# Stay in the strip left of the sixth light, even in the closest view.
	var top := maxf(0, floorf(size.y / 2) - 80)
	draw_set_transform(Vector2(0, top), 0.0, Vector2(2, 2))
	if _biscuit == "waiting":
		_stamp(BISCUIT, 1, 10)
	elif _biscuit == "answered":
		_stamp(HAND, 0, 0)
		_stamp(HALF_BISCUIT, 1, 14)


func _flour(x: int, y: int) -> void:
	draw_rect(Rect2(x - 5, y - 6, 10, 14), Kitchen.PAPER)
	draw_rect(Rect2(x - 7, y - 4, 14, 9), Kitchen.PAPER)
	draw_rect(Rect2(x - 6, y - 6, 12, 12), Kitchen.LIGHT)
	draw_rect(Rect2(x - 4, y - 7, 8, 14), Kitchen.LIGHT)
	draw_rect(Rect2(x - 6, y - 7, 1, 1), Kitchen.LIGHT)
	draw_rect(Rect2(x + 6, y + 6, 1, 1), Kitchen.LIGHT)
	draw_rect(Rect2(x + 4, y - 8, 2, 1), Kitchen.LIGHT)
	draw_rect(Rect2(x - 4, y + 8, 1, 1), Kitchen.LIGHT)
	draw_rect(Rect2(x + 8, y + 2, 1, 1), Kitchen.PAPER)


func _stamp(sprite: Array, x: int, y: int, flip := false) -> void:
	for row: int in sprite.size():
		var line: String = sprite[row]
		for column in line.length():
			if line[column] != " ":
				var dx := 7 - column if flip else column
				draw_rect(Rect2(x + dx, y + row, 1, 1), PAINT[line[column]])
