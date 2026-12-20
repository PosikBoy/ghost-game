class_name PurchasePanel
extends Control

const WINE := Color("#833e59")
const HONEY := Color("#ffe39a")

var _large := false
var _rate := ""
var _price := ""
var _impulse := ""
var _progress := 0.0
var _pressed := false

@onready var _flash: ActionButton = %Flash
@onready var _buy: ActionButton = %Buy


func _ready() -> void:
	for button: ActionButton in [_flash, _buy]:
		for style in ["normal", "hover", "pressed", "disabled"]:
			button.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	_flash.started.connect(_switch.bind(true))
	_flash.ended.connect(_switch.bind(false))
	_buy.started.connect(queue_redraw)
	_buy.ended.connect(queue_redraw)


func present(state: GameState, large: bool) -> void:
	_large = large
	var owned := state.stage == GameState.AUTOMATED
	var cost := state.lamp_cost()
	%Upgrades.visible = owned and not (state.spoon and state.bulb)
	if %Upgrades.visible:
		var factor := 1.5 if state.solved else 1.0
		%Spoon.present(
			tr("game.spoon"),
			state.balance.spoon_cost,
			state.balance.spoon_per_second * factor,
			state.spoon,
			state.fear,
			large
		)
		%Bulb.present(
			tr("game.bulb"),
			state.balance.bulb_cost,
			state.balance.bulb_per_second * factor,
			state.bulb,
			state.fear,
			large
		)
	_buy.visible = not owned
	_buy.disabled = owned or state.fear < cost
	_buy.mouse_default_cursor_shape = CURSOR_ARROW if _buy.disabled else CURSOR_POINTING_HAND
	_progress = minf(1.0, state.fear / cost)
	var amount := "%d/%d" % [floori(state.fear), cost] if _buy.disabled else str(cost)
	_price = "%s %s" % [amount, tr("game.fear")]
	var rate := state.income() if owned else float(state.balance.lamp_per_second)
	_rate = tr("game.per_second") % Economy.number(rate)
	_buy.accessibility_name = "%s %s · %s" % [tr("game.buy_lamp"), _rate, _price]
	_impulse = "+" + Economy.number(state.impulse())
	_flash.accessibility_name = tr("game.flash") + " " + _impulse
	queue_redraw()


func purchase_hint(state: GameState) -> String:
	if _buy.is_held():
		var remaining := floori(state.fear) - state.lamp_cost()
		return tr("game.buy_preview") % [remaining, state.balance.lamp_per_second]
	return tr("game.buy_hint") % state.balance.lamp_per_second


func _switch(down: bool) -> void:
	_pressed = down
	queue_redraw()


func _draw() -> void:
	if not is_node_ready():
		return
	_draw_switch()
	draw_set_transform(_buy.position + Vector2(0, 3 if _buy.is_held() else 0))
	if _buy.visible:
		_draw_offer(_buy.size.x)
	elif not %Upgrades.visible:
		_draw_income()
	draw_set_transform(Vector2.ZERO)


func _draw_switch() -> void:
	var y := 4 if _pressed else 0
	_plate(0, 8, 84, 92, Palette.PLUM)
	_plate(0, y, 84, 94, Palette.LILAC)
	_plate(4, y + 4, 76, 84, Palette.PAPER)
	_plate(8, y + 8, 68, 76, HONEY if _pressed else Palette.GOLD)
	for x in [14, 66]:
		draw_rect(Rect2(x, y + 14, 4, 4), WINE)
	_lamp(42, y + 14, false)
	_text(_impulse, 10, y + 76, 64, 26, Palette.NIGHT, true)


func _draw_offer(width: float) -> void:
	var available := not _buy.disabled
	var ink := Palette.NIGHT if available else Palette.PAPER
	_plate(0, 4, width, 96, WINE if available else Palette.SURFACE)
	_plate(0, 0, width, 94, HONEY if available else Palette.PLUM)
	_plate(4, 4, width - 8, 86, Palette.GOLD if available else Palette.SURFACE)
	_lamp(32, 12, true)
	_text(tr("game.buy_lamp"), 60, 29, width - 70, 16, ink)
	_text(_rate, 60, 53, width - 70, 18, Palette.NIGHT if available else Palette.MINT)
	var font := get_theme_font("font", "Title")
	var price_width := ceilf(
		font.get_string_size(_price, HORIZONTAL_ALIGNMENT_LEFT, -1, 16 if _large else 14).x
	)
	var price_x := width - 12 - price_width
	if available:
		_plate(price_x - 26, 62, 24, 24, Palette.NIGHT)
		for edge in [price_x - 24, price_x - 6]:
			draw_rect(Rect2(edge, 66, 2, 4), Palette.LIGHT)
	_drop(price_x - 20, 66)
	_text(_price, price_x, 80, price_width, 14, ink)
	if available:
		_plate(10, 59, price_x - 38, 28, Palette.NIGHT)
		_text(tr("game.buy_now"), 14, 79, price_x - 46, 16, Palette.LIGHT, true)
	else:
		var track := price_x - 40
		draw_rect(Rect2(12, 66, track, 14), Palette.NIGHT)
		draw_rect(Rect2(14, 68, floorf((track - 4) * _progress), 10), Palette.GOLD)


func _draw_income() -> void:
	_lamp(38, 26, true)
	_text(tr("game.active"), 68, 40, _buy.size.x - 72, 17, Palette.PAPER)
	_text(_rate, 68, 70, _buy.size.x - 72, 23, Palette.MINT)


func _text(
	value: String, x: float, y: float, width: float, base: int, ink: Color, centered := false
) -> void:
	var font := get_theme_font("font", "Title")
	var pixels := base + (2 if _large else 0)
	while (
		pixels > 12 and font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, pixels).x > width
	):
		pixels -= 1
	var align := HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(font, Vector2(x, y), value, align, width, pixels, ink)


func _plate(x: float, y: int, w: float, h: int, color: Color) -> void:
	draw_rect(Rect2(x + 6, y, w - 12, h), color)
	draw_rect(Rect2(x + 2, y + 2, w - 4, h - 4), color)
	draw_rect(Rect2(x, y + 6, w, h - 12), color)


func _lamp(x: int, y: int, automatic: bool) -> void:
	for i in range(4):
		draw_rect(Rect2(x - 3, y + 2 * i, 6, 2), Palette.NIGHT)
		draw_rect(Rect2(x - 2 + i % 2 * 2, y + 2 * i, 2, 2), Palette.LILAC)
	_plate(x - 8, y + 22, 16, 12, WINE)
	draw_rect(Rect2(x - 4, y + 26, 8, 6), Palette.LIGHT)
	for i in range(5):
		var radius := 8 + 2 * i
		draw_rect(Rect2(x - radius, y + 8 + 3 * i, radius * 2, 4), WINE)
		draw_rect(Rect2(x - radius + 2, y + 10 + 3 * i, radius * 2 - 4, 3), Palette.CORAL)
	draw_rect(Rect2(x - 8, y + 14, 4, 4), Palette.PAPER)
	draw_rect(Rect2(x - 18, y + 22, 36, 6), WINE)
	draw_rect(Rect2(x - 16, y + 24, 32, 2), Palette.GOLD)
	if automatic:
		for side in [-1, 1]:
			draw_rect(Rect2(x + 13 * side - 2, y + 32, 4, 4), Palette.MINT)
			draw_rect(Rect2(x + 17 * side - 2, y + 36, 4, 4), Palette.MINT)
		draw_rect(Rect2(x - 2, y + 38, 4, 6), Palette.MINT)


func _drop(x: float, y: int) -> void:
	for i in range(8):
		var radius := mini(mini(i + 1, 5), 10 - i)
		draw_rect(Rect2(x + 6 - radius - 1, y + 2 * i, 2 * radius + 2, 2), WINE)
		draw_rect(Rect2(x + 6 - radius, y + 2 * i, 2 * radius, 2), Palette.GOLD)
	draw_rect(Rect2(x + 3, y + 8, 2, 4), Palette.NIGHT)
	draw_rect(Rect2(x + 7, y + 8, 2, 4), Palette.NIGHT)
