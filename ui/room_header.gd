class_name RoomHeader
extends Control

const Art := preload("res://ui/header_art.gd")

var points: int = 0
var large: bool = false
var _cap := Label.new()
var _shop: ActionButton
var _gear: ActionButton
var _available := 0
@onready var _rate: Label = $"../Rate"


func _init() -> void:
	custom_minimum_size.y = 58
	size_flags_horizontal = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := floorf(size.y / 2)
	var zoom := 3 if size.x >= 142 else 2
	var left := 16 * zoom + 3
	var width := size.x - left - 6
	var well := Rect2(6 * zoom, center - 27, size.x - 6 * zoom, 54)
	draw_style_box(Palette.box(Color("#5383ab"), 10), well)
	draw_style_box(Palette.box(Art.INK, 10), well.grow_side(SIDE_BOTTOM, -2))
	draw_style_box(Palette.box(Color("#193957"), 8), well.grow_individual(-2, -4, -2, -4))
	Art.sprite(self, Art.TOKEN, Vector2(8 * zoom, center), zoom)
	Art.caption(self, tr("game.fear"), Vector2(left, center - 9), width, 16 if large else 14)
	Art.caption(self, str(points), Vector2(left, center + 19), width, 34 if large else 31)


func setup(open_shop: Callable, open_settings: Callable) -> ActionButton:
	var bar := get_parent() as HBoxContainer
	bar.add_theme_constant_override("separation", 8)
	bar.draw.connect(_draw_header)
	var rate := _rate
	var well := Palette.box(Color("#163556"), 8, 5)
	well.border_color = ShopTheme.INK
	well.set_border_width_all(2)
	rate.add_theme_stylebox_override("normal", well)
	rate.add_theme_color_override("font_color", ShopTheme.GREEN)
	rate.add_theme_font_size_override("font_size", 19)
	ShopTheme.outline(rate)
	_shop = Palette.action(bar, "Shop", "", open_shop)
	ShopTheme.icon(_shop, "shop", ShopTheme.SEA)
	_shop.draw.connect(_draw_badge)
	_gear = Palette.action(bar, "Settings", "", open_settings)
	ShopTheme.icon(_gear, "gear", ShopTheme.STEEL)
	_gear.tooltip_text = "game.options"
	_cap.name = "OfflineCap"
	_cap.add_theme_font_size_override("font_size", 12)
	_cap.add_theme_color_override("font_color", Color("#bfebff"))
	_cap.mouse_filter = MOUSE_FILTER_IGNORE
	_rate.add_child(_cap)
	_cap.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE)
	_cap.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_cap.grow_vertical = Control.GROW_DIRECTION_END
	_cap.offset_top = -1
	_cap.offset_bottom = 15
	return _shop


func _draw_badge() -> void:
	ShopTheme.badge(_shop, _available)


func _draw_header() -> void:
	var bar := get_parent() as HBoxContainer
	bar.draw_rect(Rect2(-10, -10, bar.size.x + 20, bar.size.y + 16), Color("#235885"))
	bar.draw_rect(Rect2(-10, bar.size.y + 5, bar.size.x + 20, 2), Color("#72b1d6"))


func present(state: GameState, big: bool, ready_profile: bool) -> void:
	_available = ShopForecast.available(state)
	_gear.accessibility_name = tr("game.options")
	_shop.accessibility_name = tr("shop.title")
	_shop.queue_redraw()
	points = floori(state.fear)
	large = big
	queue_redraw()
	_rate.text = GameText.rate(state.income())
	_cap.visible = state.income() > 0 and ready_profile
	_cap.text = tr("return.cap")
	if _cap.visible:
		_rate.custom_minimum_size.x = _cap.get_combined_minimum_size().x + 2
		_rate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
