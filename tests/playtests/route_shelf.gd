extends ShiftPanel

const Model := preload("res://tests/playtests/route_model.gd")
var after: ActionButton


func _ready() -> void:
	super._ready()
	open(false)
	_tabs[0].get_parent().hide()
	after = Palette.action(_info, "AfterDelivery", "", selected.emit.bind("after"))
	after.custom_minimum_size.y = 52
	_detail.add_theme_constant_override("line_spacing", 3)
	_detail.add_theme_font_size_override("font_size", 19)


func show_route(model: Model) -> void:
	var state := model.state
	present(state)
	_heading.text = tr("route.title")
	_goal.text = tr("route.now." + state.echo)
	_goal.custom_minimum_size.y = 34
	_detail.custom_minimum_size.y = 60
	_detail.text = (
		"%s · %s\n%s · %s"
		% [
			tr("shift.nina"),
			_remaining(state.echo_ms),
			tr("shift.semyon"),
			_remaining(state.radio_ms)
		]
	)
	_compare.add_theme_font_size_override("font_size", 17)
	after.visible = model.can_schedule()
	after.text = tr("route.cancel" if model.pending else "route.after")
	ShopTheme.button(after, ShopTheme.SUN if model.pending else ShopTheme.STEEL, 18)
	_choice(_echo, "kitchen")
	_choice(_other, "workshop")


func _remaining(ms: int) -> String:
	var left := _state.balance.letter_delay_ms - ms
	return tr("route.ready") if left == 0 else tr("route.left") % ceili(left / 1000.0)


func _choice(item: ActionButton, room: String) -> void:
	item.disabled = _state.echo == room
	var name_key := "route.nina" if room == "kitchen" else "game.semyon"
	item.text = (
		"%s\n%s\n%s"
		% [
			tr(name_key),
			GameText.rate(_total(room)),
			tr("route.here" if item.disabled else "route.send")
		]
	)
