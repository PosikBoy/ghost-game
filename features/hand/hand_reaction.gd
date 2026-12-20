class_name HandReaction
extends Control

const Art := preload("res://features/tea/tea_art.gd")
const CUP := [
	"       ##       ",
	"   ## #m## ##   ",
	"  #mm#moo##mm#  ",
	"  #ommmmmmmmo#  ",
	"   ####gg####   ",
	"      #g#       ",
	" #  ##gg#  #    ",
	"  #  #g#  #     ",
	" ###########    ",
	" #ggggggggg#### ",
	" #vooooooov#  # ",
	" #orrorrroo#  # ",
	" #vorrrroov###  ",
	"  #vorrrov#     ",
	"   #######      ",
	"  vvvvvvvvv     ",
]
const CAT := [
	"       #      # ",
	"       ##    ## ",
	"       #r####r# ",
	"       ######## ",
	"   g   #og##og# ",
	"  gog  ######## ",
	"   g    ###rr#  ",
	"        ###r### ",
	" ####  #oo##ooo#",
	" #oov#  ##  ### ",
	" #ovv####       ",
	" ####oov#       ",
	" #oov#ovv####   ",
	" #ovv#oov#oov#  ",
	" #############  ",
	"  vvvvvvvvvvv   ",
]

var _tool := ""
var _margin := StyleBoxEmpty.new()


func setup(line: Label) -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	hide()
	line.add_child(self)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_margin.content_margin_right = 54


func present(tool: String) -> void:
	if _tool == tool:
		return
	_tool = tool
	visible = not tool.is_empty()
	var line := get_parent_control()
	if visible:
		line.add_theme_stylebox_override("normal", _margin)
	else:
		line.remove_theme_stylebox_override("normal")
	queue_redraw()


func _draw() -> void:
	var scale_px := mini(3, floori(size.y / 16))
	var side := 16 * scale_px
	Art.sprite(
		self,
		CUP if _tool == "whisk" else CAT,
		int(size.x) - side,
		floori((size.y - side) / 2),
		scale_px
	)
