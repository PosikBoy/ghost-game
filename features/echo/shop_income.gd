class_name ShopIncome
extends Control

const Art := preload("res://ui/header_art.gd")
const ROW_HEIGHT := 44
var _labels: Array[String] = []
var _rates: Array[float] = []
var _total := 0.0


func present(state: GameState) -> void:
	_total = state.income()
	_labels.clear()
	_rates.clear()
	var balance := state.balance
	var factor := 1.5 if state.echo == "kitchen" else 1.0
	if state.reels.bonus("kitchen") + state.reels.bonus("workshop") > 0:
		_add(tr("game.kitchen"), state.kitchen_base() * factor)
		_add(
			tr("game.workshop"), state.workshop_base() * (1.5 if state.echo == "workshop" else 1.0)
		)
		custom_minimum_size.y = ROW_HEIGHT * 3 + 10
		queue_redraw()
		return
	_add(
		tr("shop.lamp"),
		balance.lamp_per_second * factor if state.stage == GameState.AUTOMATED else 0
	)
	if state.spoon:
		_add(tr("shift.spoon"), balance.spoon_per_second * factor)
	if state.bulb:
		_add(tr("upgrade.bulb"), balance.bulb_per_second * factor)
	if state.radio:
		_add(
			tr("shop.radio"), balance.radio_per_second * (1.5 if state.echo == "workshop" else 1.0)
		)
	custom_minimum_size.y = ROW_HEIGHT * (_labels.size() + 1) + 10
	queue_redraw()


func _add(title: String, rate: float) -> void:
	_labels.append(title)
	_rates.append(rate)


func _draw() -> void:
	draw_style_box(Palette.box(ShopTheme.INK, 8), Rect2(Vector2.ZERO, size))
	var pt := 19 if get_theme_default_font_size() >= 19 else 17
	for i in _labels.size():
		var y := 4 + ROW_HEIGHT * i
		var share := _rates[i] / _total if _total > 0 else 0.0
		var track := Rect2(14, y + 32, size.x - 28, 6)
		draw_style_box(
			Palette.box(ShopTheme.STEEL, 5), Rect2(5, y + 2, size.x - 10, ROW_HEIGHT - 3)
		)
		draw_rect(track, ShopTheme.INK)
		track.size.x = floorf(track.size.x * share)
		draw_rect(track, ShopTheme.GREEN)
		Art.caption(self, _labels[i], Vector2(12, y + 23), size.x - 112, pt)
		Art.caption(
			self, GameText.rate(_rates[i]), Vector2(size.x - 98, y + 23), 86, pt, ShopTheme.GREEN
		)
	var center := Vector2(26, size.y - 25)
	ShopIcons.draw(self, "income", center)
	Art.caption(
		self,
		tr("shop.production") % GameText.rate(_total),
		Vector2(42, size.y - 17),
		size.x - 52,
		pt + 2,
		Art.GOLD
	)
