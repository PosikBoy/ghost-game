class_name ShopOffer
extends ActionButton

const INK := Color("#14213d")
const GREEN := Color("#70f18b")
const ICE := Color("#effcff")
const GOLD := Color("#ffbd24")
const PIXELS := {
	"#": INK,
	"W": ICE,
	"+": Color("#fff394"),
	"o": GOLD,
	"r": Palette.CORAL,
	"R": Color("#bf3853"),
	"m": Color("#8effeb"),
	"t": Color("#19c9b8"),
	"T": Color("#166884"),
	"b": Color("#adc8f4"),
	"B": Color("#6170a7"),
}
const LAMP := [
	"       ###       ",
	"       #B#       ",
	"       #B#       ",
	"      #####      ",
	"      #+oo#      ",
	"    #########    ",
	"   #W+rrrrrRR#   ",
	"  #W+rrrrrrrRR#  ",
	"  #+rrrrrRRRRR#  ",
	" #rrrrRRRRRRRRR# ",
	"#################",
	"#W++++++++++++oo#",
	"#################",
	"   o  #WWW#  o   ",
	"  +   #+oo#   +  ",
	"       ###       ",
	"        +        ",
]
const SPOON := [
	"           ##### ",
	"    +     #WWWWb#",
	"    W    #WWbbbB#",
	"  +WWWo #WWbBBbB#",
	"    W   #WbBBbbB#",
	"    o   #WbbbbB# ",
	"        #WbbbB#  ",
	"       #Wb####   ",
	"      #Wb#       ",
	"     #Wb#     +  ",
	"    #Wb#     +Wo ",
	"   #Wb#       o  ",
	"  #WWB#          ",
	" #WWb#           ",
	"#Wbb#            ",
	"#bB#             ",
	" ##              ",
]
const BULB := [
	"       ###       ",
	"      #+oo#    + ",
	"    ######### +Wo",
	"   #WmmttttTT# o ",
	"   #WmtttttTT#   ",
	"  #WmmttttttTT#  ",
	"  #mttttttTTTT#  ",
	" ############### ",
	" #W+++++++++++o# ",
	" ############### ",
	"   +   #o#   #   ",
	"  +    #o#   o   ",
	"       #o#       ",
	"     #######     ",
	"    #WmttttT#    ",
	"   #mttttTTTT#   ",
	"   ###########   ",
]
const DROP := [
	"    ##    ",
	"   #++#   ",
	"   #+o#   ",
	"  #W+oo#  ",
	" #W+oooo# ",
	"#W+ooooor#",
	"#+o#oo#or#",
	"#oo#oo#or#",
	"#roooooor#",
	" #ro##or# ",
	"  #rrrr#  ",
	"   ####   ",
]

const PRODUCTS := {"radio": [], "lamp": LAMP, "spoon": SPOON, "bulb": BULB}

var _icon: Array
var _title: String
var _price: String
var _rate: String
var _owned: bool
var _large: bool
var _eta: String


func _init() -> void:
	custom_minimum_size = Vector2(48, 82)
	size_flags_horizontal = SIZE_EXPAND_FILL
	var empty := StyleBoxEmpty.new()
	for key in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		add_theme_stylebox_override(key, empty)
	started.connect(queue_redraw)
	ended.connect(queue_redraw)


func present(
	product: String,
	title: String,
	price: int,
	gain: float,
	owned: bool,
	fear: float,
	large: bool,
	eta: String
) -> void:
	_icon = PRODUCTS[product]
	_title = title
	_rate = GameText.rate(gain)
	_price = tr("shop.owned") if owned else str(price)
	_owned = owned
	_large = large
	disabled = owned or fear < price
	if disabled:
		cancel()
	_eta = eta if disabled and not owned else ""
	if product == "radio" and not owned:
		accessibility_name = "%s · %s · %s %d" % [_title, _rate, tr("game.fear"), price]
		if not _eta.is_empty():
			accessibility_name += " · " + tr("house.wait") % _eta
	else:
		accessibility_name = " ".join([_title, _rate, _price, _eta]).strip_edges()
	queue_redraw()


func _draw() -> void:
	if _title.is_empty():
		return
	var bounds := Rect2(Vector2.ZERO, size)
	var edge := ICE if has_focus() and not disabled else INK
	_box(bounds, edge, 9)
	_box(bounds.grow(-2), Color("#254c86"), 7)
	var face := Rect2(2, 2, size.x - 4, size.y - 8)
	_box(face, Color("#84baff"), 7)
	_box(face.grow(-2), Color("#487aba") if not is_held() else Color("#375f99"), 5)
	var y := floorf(size.y / 2) - 1
	var price_width := clampf(roundf(size.x * 0.28), 78, 100)
	var tag := Rect2(size.x - price_width - 10, y - 25, price_width, 50)
	var left := 66.0
	var width := tag.position.x - left - 6
	_box(Rect2(15, y + 22, 38, 6), Color("#315e9d"), 3)
	if _icon.is_empty():
		ShopIcons.draw(self, "radio", Vector2(34, y), 3)
	else:
		_pixels(_icon, Vector2(9, y - 27), 3)
	_caption(
		_title, Rect2(left, y - 32, width, 30), 22 if _large else 19, ICE, HORIZONTAL_ALIGNMENT_LEFT
	)
	var badge := Rect2(left, y + 2, minf(width, 92 if _large else 82), 28)
	_box(badge, Color("#699bd6"), 6)
	_box(Rect2(badge.position, badge.size - Vector2(0, 2)), INK, 6)
	_box(badge.grow(-2), Color("#244568"), 4)
	_caption(_rate, badge, 20 if _large else 18, GREEN)
	if _owned:
		_draw_owned(tag)
	else:
		_draw_price(tag)


func _draw_price(tag: Rect2) -> void:
	if not _eta.is_empty():
		tag.position.y -= 4
		tag.size.y = 36
		var timer := Rect2(tag.position.x, tag.end.y + 1, tag.size.x, 22)
		_caption(_eta, timer, 17 if _large else 15, ICE)
	if is_held():
		tag.position.y += 3
		tag.size.y -= 3
	_box(tag, INK, 7)
	_box(tag.grow(-2), Color("#244568") if disabled else Color("#d96a16"), 5)
	var top := tag.grow(-2)
	top.size.y -= 2 if is_held() or disabled else 5
	_box(top, Color("#9fc5e4") if disabled else Color("#ffea81"), 5)
	_box(top.grow(-2), Color("#366495") if disabled else GOLD, 3)
	var center := top.get_center().floor()
	_pixels(DROP, Vector2(tag.position.x + 9, center.y - 12), 2)
	_caption(_price, top.grow_individual(-28, 0, -2, 0), 24 if _large else 22, ICE)


func _draw_owned(tag: Rect2) -> void:
	_box(tag, INK, 7)
	_box(tag.grow(-2), Color("#285078"), 5)
	var check := tag.get_center().floor() - Vector2(2, 9)
	for i in 8:
		var y := 5 - absi(i - 2)
		draw_rect(Rect2(check + Vector2(2 * i - 7, y * 2 - 7), Vector2(4, 4)), GREEN)
	_caption(_price, Rect2(tag.position + Vector2(0, 20), Vector2(tag.size.x, 26)), 17, ICE)


func _caption(
	value: String,
	area: Rect2,
	pts: int,
	color: Color,
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
) -> void:
	var font := get_theme_font("font", "Button")
	var width := area.size.x - 4
	while pts > 13 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pts).x > width:
		pts -= 1
	if font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pts).x > width:
		push_warning("Shop offer text does not fit %s px: %s" % [width, value])
	var baseline := area.get_center().y + (font.get_ascent(pts) - font.get_descent(pts)) / 2
	var start := Vector2(area.position.x + 2, roundf(baseline))
	draw_string_outline(font, start, value, align, width, pts, 4, INK)
	draw_string(font, start, value, align, width, pts, color)


func _box(area: Rect2, color: Color, radius: int) -> void:
	draw_style_box(Palette.box(color, radius), area)


func _pixels(rows: Array, origin: Vector2, scale_px: int) -> void:
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			if row[x] != " ":
				var pos := origin + Vector2(x, y) * scale_px
				draw_rect(Rect2(pos, Vector2.ONE * scale_px), PIXELS[row[x]])
