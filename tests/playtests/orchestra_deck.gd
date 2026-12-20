extends ReelDeck

signal marked

const Plan := preload("res://tests/playtests/orchestra_model.gd")
const Preview := preload("res://features/reels/reel_preview.gd")

var goal := false
var variant_b := false
var _select: ActionButton
var _stamp := Label.new()
var _cards: Dictionary[String, ActionButton] = {}
var _images: Dictionary[String, Preview] = {}
var _forecast := VBoxContainer.new()
var _times := Label.new()
var _heading := Label.new()


func _init() -> void:
	art.free()
	art = preload("res://tests/playtests/orchestra_band.gd").new()


func _ready() -> void:
	add_theme_constant_override("separation", 8)
	add_child(_sound)
	_title.name = "ReelTitle"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.theme_type_variation = "Title"
	add_child(_title)
	for room: String in ROOMS:
		_row(room)
	_build_forecast()
	ActionButton.limit_panel_to_one_press(self)


func _row(room: String) -> void:
	var row := HBoxContainer.new()
	add_child(row)
	row.add_theme_constant_override("separation", 8)
	var picture: Control
	if room == "kitchen":
		_select = Palette.action(row, "Goal", "", _mark)
		picture = _select
		_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_stamp.mouse_filter = MOUSE_FILTER_IGNORE
		_stamp.add_theme_font_size_override("font_size", 16)
		_stamp.theme_type_variation = "Title"
		_select.add_child(_stamp)
		_stamp.position = Vector2(0, 54)
		_stamp.size = Vector2(62, 23)
	else:
		picture = Panel.new()
		picture.add_theme_stylebox_override("panel", Palette.box(ShopTheme.INK, 8))
		row.add_child(picture)
	picture.custom_minimum_size = Vector2(62, 84)
	picture.size_flags_horizontal = SIZE_SHRINK_BEGIN
	var preview := Preview.new()
	picture.add_child(preview)
	preview.position = Vector2(7, 5 if room == "kitchen" else 18)
	_images[room] = preview
	var card := Palette.action(row, "Reel" + room.capitalize(), "", _confirm.bind(room))
	card.started.connect(_begin.bind(room))
	card.ended.connect(_end.bind(room))
	card.custom_minimum_size.y = 84
	_cards[room] = card
	var play := Palette.action(row, "Hear" + room.capitalize(), "", _play.bind(room))
	play.size_flags_horizontal = SIZE_SHRINK_END
	play.draw.connect(_triangle.bind(play))
	ShopTheme.button(play, ShopTheme.SEA)
	_listen[room] = play


func _build_forecast() -> void:
	_forecast.name = "Prediction"
	_forecast.mouse_filter = MOUSE_FILTER_IGNORE
	_forecast.custom_minimum_size.y = 85
	_forecast.add_theme_constant_override("separation", 2)
	add_child(_forecast)
	for label in [_heading, _times]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.mouse_filter = MOUSE_FILTER_IGNORE
		_forecast.add_child(label)
	_heading.add_theme_color_override("font_color", Palette.GOLD)
	_heading.add_theme_font_size_override("font_size", 17)
	_times.theme_type_variation = "Title"
	_times.add_theme_font_size_override("font_size", 19)
	_times.add_theme_constant_override("line_spacing", 2)


func _mark() -> void:
	goal = not goal
	marked.emit()


func _begin(room: String) -> void:
	if not _held.is_empty() or _state.elapsed_ms < _lock_until:
		_cards[room].cancel()
		return
	_held = room
	_expected = _state.reels.level(room)


func present(state: GameState) -> void:
	super.present(state)
	if state.reels.level("kitchen") == 5:
		goal = false
	_select.visible = state.reels.level("kitchen") < 5
	_select.accessibility_name = tr("orchestra.unmark" if goal else "orchestra.mark")
	ShopTheme.button(_select, ShopTheme.SEA if goal else ShopTheme.STEEL)
	_stamp.text = tr("orchestra.clear" if goal else "orchestra.goal")
	ShopTheme.outline(_stamp)
	_forecast.visible = Plan.remaining(state) > 0
	_heading.visible = variant_b and goal
	_times.visible = _heading.visible
	if not _heading.visible:
		return
	_heading.text = tr("orchestra.time")
	var font := _heading.get_theme_font("font")
	var pt := 18
	while (
		pt > 14
		and (
			font.get_string_size(_heading.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
			> get_viewport_rect().size.x - 26
		)
	):
		pt -= 1
	_heading.add_theme_font_size_override("font_size", pt)
	var left := Plan.duration(Plan.remaining(state))
	var dial := Plan.with_dial(state)
	_times.text = tr("orchestra.save") + "   " + left
	if dial >= 0:
		_times.text += "\n" + tr("orchestra.buy") + "   " + Plan.duration(dial)
	elif state.reels.level("workshop") > 0:
		_times.text = tr("orchestra.current") + "   " + left


func _present_room(room: String) -> void:
	var level := _state.reels.level(room)
	var cost := _state.reels.price(room)
	var card := _cards[room]
	_images[room].show_item(room, level + 1)
	var listen := _listen[room]
	listen.visible = level > 0 and cost > 0
	listen.accessibility_name = tr("reel.listen") + " " + tr("game." + room)
	card.disabled = cost > _state.fear
	var title := tr("reel.%s.%d" % [room, mini(level + 1, 5)])
	var price_text := "%s  ·  %s" % [tr("game.fear"), GameText.balance(cost)]
	var rates := GameText.rate(_state.income()) + " → " + GameText.rate(_state.reel_forecast(room))
	card.text = (
		"%s\n%s\n%s" % [title, price_text, rates] if cost else title + "\n" + tr("reel.listen")
	)
	card.accessibility_name = card.text.replace("\n", " · ")
	var font := card.get_theme_font("font")
	var width := get_viewport_rect().size.x - 20 - 70 - (56 if listen.visible else 0)
	var pt := 19
	while (
		pt > 14
		and (
			font.get_multiline_string_size(card.text, HORIZONTAL_ALIGNMENT_LEFT, -1, pt).x
			> width - 12
		)
	):
		pt -= 1
	ShopTheme.button(card, Color("#336eb3") if room == "kitchen" else Color("#176f88"), pt)
