extends HBoxContainer

const Art := preload("res://ui/header_art.gd")
const STAIRS := [
	"    ##          ",
	"   #yy#         ",
	"  #ywwy#        ",
	" #ywwwwy#       ",
	"#yyyyyyyy#      ",
	"####yy####      ",
	"   #gg#   ######",
	"   #gg#   #wwww#",
	"   ####   #bbbb#",
	"     ######bb###",
	"     #wwwwwbb#  ",
	"     #bbbbbbb#  ",
	"######bb######  ",
	"#wwwwwbb#       ",
	"#bbbbbbb#       ",
	"#########       ",
]

var enabled := true
var _panel: ShiftPanel
var _button := ActionButton.new()
var _price := Label.new()


func setup(game: Main) -> void:
	var panel := game._shift
	name = "FloorLink"
	_panel = panel
	panel._goal.add_sibling(self)
	panel.presented.connect(_present)
	add_theme_constant_override("separation", 8)
	_button.name = "ViewFloor"
	_button.custom_minimum_size = Vector2(48, 48)
	_button.size_flags_horizontal = SIZE_EXPAND_FILL
	ShopTheme.button(_button, Color("#087f96"), 18)
	for key in ["normal", "hover", "pressed"]:
		_button.get_theme_stylebox(key).content_margin_left = 40
	_button.draw.connect(_stairs)
	_button.started.connect(_begin)
	_button.ended.connect(_button.queue_redraw)
	_button.confirmed.connect(_open.bind(game.overview))
	add_child(_button)
	panel.register_goal_action(_button)
	for contact: ActionButton in [
		game._marks, game._mail, game.find_child("Settings", true, false)
	]:
		_button.exclude_simultaneous_presses_with(contact)
	_price.theme_type_variation = "Title"
	_price.add_theme_font_size_override("font_size", 17)
	_price.add_theme_color_override("font_color", Color("#fff9d8"))
	_price.add_theme_stylebox_override("normal", Palette.box(Color("#213e64"), 6, 8))
	_price.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_price)


func _present(state: GameState, page: ShiftPanel.Page) -> void:
	var eligible := (
		enabled and page == ShiftPanel.Page.ECHO and state.solved and not state.workshop_unlocked
	)
	if eligible:
		_panel._goal.custom_minimum_size.y = 48
	visible = eligible and state.fear >= state.balance.workshop_cost
	if not visible:
		_button.cancel()
		return
	_panel._goal.hide()
	_button.text = tr("shop.view_floor")
	_price.text = tr("shop.door_price") % state.balance.workshop_cost


func _begin() -> void:
	if _panel.blocked:
		_button.cancel()
	_button.queue_redraw()


func _open(visit: Callable) -> void:
	if is_visible_in_tree() and not _panel.blocked:
		_panel.hide()
		visit.call()


func _stairs() -> void:
	var center := Vector2(23, _button.size.y / 2 + (2 if _button.is_held() else 0))
	Art.sprite(_button, STAIRS, center, 2)
