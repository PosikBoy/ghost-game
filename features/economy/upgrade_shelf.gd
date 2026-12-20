class_name UpgradeShelf
extends HBoxContainer

signal selected(id: String)

var _spoon: ActionButton
var _bulb: ActionButton


func _ready() -> void:
	_spoon = _item("QuickSpoon", "spoon")
	_bulb = _item("QuickBulb", "bulb")


func _item(id: String, product: String) -> ActionButton:
	var item := Palette.action(self, id, "", selected.emit.bind(product), Palette.MINT)
	item.custom_minimum_size.y = 62
	item.draw.connect(_icon.bind(item))
	return item


func present(state: GameState, large: bool) -> void:
	var factor := 1.5 if state.echo == "kitchen" else 1.0
	_offer(
		_spoon,
		state,
		state.spoon,
		state.balance.spoon_cost,
		state.balance.spoon_per_second * factor,
		large
	)
	_offer(
		_bulb,
		state,
		state.bulb,
		state.balance.bulb_cost,
		state.balance.bulb_per_second * factor,
		large
	)


func _offer(
	item: ActionButton, state: GameState, owned: bool, price: int, gain: float, large: bool
) -> void:
	var title := tr("upgrade.spoon" if item == _spoon else "upgrade.bulb")
	var cost := "✓" if owned else str(price)
	item.disabled = owned or state.fear < price
	item.text = "%s\n     %s  ·  %s" % [title, cost, GameText.rate(gain)]
	var font := item.get_theme_font("font")
	var pt := 19 if large else 16
	while (
		pt > 14
		and (
			font.get_multiline_string_size(item.text, HORIZONTAL_ALIGNMENT_CENTER, -1, pt).x
			> (maxf(size.x, 300) - 10) / 2 - 12
		)
	):
		pt -= 1
	item.add_theme_font_size_override("font_size", pt)
	item.queue_redraw()


func _icon(item: ActionButton) -> void:
	var p := Vector2(23, item.size.y / 2 + 11)
	var ink := Palette.GOLD if item.disabled else Palette.NIGHT
	if item == _spoon:
		for i in 6:
			item.draw_rect(Rect2(p + Vector2(1 - 2 * i, 2 * i), Vector2(4, 4)), ink)
		item.draw_rect(Rect2(p + Vector2(-1, -8), Vector2(11, 10)), ink)
		item.draw_rect(Rect2(p + Vector2(2, -10), Vector2(6, 14)), ink)
	else:
		item.draw_rect(Rect2(p + Vector2(-7, -8), Vector2(14, 11)), ink)
		item.draw_rect(Rect2(p + Vector2(-4, -11), Vector2(8, 18)), ink)
		item.draw_rect(Rect2(p + Vector2(-3, 9), Vector2(6, 3)), ink)
