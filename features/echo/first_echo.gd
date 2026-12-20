class_name FirstEcho
extends PanelContainer

var _voice := Label.new()
var _rate := Label.new()


func _init() -> void:
	add_theme_stylebox_override("panel", Palette.box(ShopTheme.INK, 8, 8))
	var row := HBoxContainer.new()
	add_child(row)
	var cat := Control.new()
	cat.custom_minimum_size = Vector2(56, 52)
	cat.draw.connect(func(): ShopIcons.draw(cat, "echo", cat.size / 2, 3))
	row.add_child(cat)
	var data := VBoxContainer.new()
	data.size_flags_horizontal = SIZE_EXPAND_FILL
	data.add_theme_constant_override("separation", 2)
	row.add_child(data)
	_rate.name = "EchoRate"
	_rate.add_theme_color_override("font_color", ShopTheme.GREEN)
	for label in [_voice, _rate]:
		label.theme_type_variation = "Title"
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		data.add_child(label)


func present(state: GameState, total: float, large: bool) -> void:
	var active := state.echo == "kitchen"
	_voice.text = tr("echo.active" if active else "echo.pitch")
	_voice.add_theme_font_size_override("font_size", 18 if large else 16)
	_rate.add_theme_font_size_override("font_size", 22 if large else 19)
	_rate.text = (
		GameText.rate(total)
		if active
		else tr("echo.change") % [GameText.rate(state.income()), GameText.rate(total)]
	)


static func forecast(state: GameState, total: float) -> String:
	var cost := state.balance.workshop_cost
	if state.workshop_unlocked or state.fear >= cost or not state.echo.is_empty():
		return ShopForecast.goal(state, "")
	var seconds := ceili((cost - state.fear) / total)
	if seconds == state.wait_seconds(cost):
		return ShopForecast.goal(state, "")
	var after := TranslationServer.translate("shift.wait") % seconds
	return TranslationServer.translate("shop.forecast") % [GameText.eta(state, cost), after]


static func note(state: GameState) -> String:
	var title := TranslationServer.translate("shift.nina")
	if state.letter:
		return title + "\n" + TranslationServer.translate("shift.ready")
	var minutes := ceili((state.balance.letter_delay_ms - state.echo_ms) / 60000.0)
	if state.echo == "kitchen":
		title = TranslationServer.translate("echo.writing")
	elif state.echo_ms > 0:
		title = TranslationServer.translate("echo.paused")
	else:
		var timing := TranslationServer.translate_plural("echo.minute", "echo.minutes", minutes)
		return title + "\n" + timing % minutes
	return title + "\n" + GameText.minutes(minutes)
