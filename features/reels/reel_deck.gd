class_name ReelDeck
extends VBoxContainer

signal closed
signal changed

const Offer := preload("res://features/reels/reel_offer.gd")
const ROOMS := ["kitchen", "workshop"]
const LOCK_MS := 500
var art := ReelArt.new()
var show_wait := true
var _sound := ReelSound.new()
var _state: GameState
var _title := Label.new()
var _offers: Dictionary[String, Offer] = {}
var _listen: Dictionary[String, ActionButton] = {}
var _last_purchase := ""
var _held := ""
var _expected := -1
var _lock_until := 0
var _highlight_until := 0


func _ready() -> void:
	add_child(_sound)
	_title.name = "ReelTitle"
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.theme_type_variation = "Title"
	add_child(_title)
	for room: String in ROOMS:
		var row := HBoxContainer.new()
		add_child(row)
		var item := Offer.new(room)
		row.add_child(item)
		item.confirmed.connect(_confirm.bind(room))
		item.started.connect(_begin.bind(room))
		item.ended.connect(_end.bind(room))
		_offers[room] = item
		var listen := Palette.action(row, "Hear" + room.capitalize(), "", _play.bind(room))
		listen.size_flags_horizontal = SIZE_SHRINK_END
		listen.draw.connect(_triangle.bind(listen))
		ShopTheme.button(listen)
		_listen[room] = listen
	var done := Palette.action(self, "CloseReels", "game.close", closed.emit)
	ShopTheme.button(done, ShopTheme.STEEL)
	ActionButton.limit_panel_to_one_press(self)
	add_child(PanelTouchGuard.new())


static func affordable(state: GameState) -> bool:
	if not state.radio_solved:
		return false
	for room: String in ROOMS:
		var cost := price(state, room)
		if cost > 0 and state.fear >= cost:
			return true
	return false


static func price(state: GameState, room: String) -> int:
	if room == "workshop" and not state.radio:
		return state.balance.radio_cost
	return state.reels.price(room)


func render(state: GameState, reduced: bool) -> void:
	# A fractional gain can change the countdown before the wallet shows another point.
	if show_wait and state == _state and is_visible_in_tree():
		for room: String in ROOMS:
			if _offers[room].countdown_changed(state, price(state, room)):
				_present_room(room)
	var level := state.reels.level(state.room)
	art.visible = level > 0
	if art.visible:
		var active := state.elapsed_ms < _highlight_until and state.room == state.reels.selected
		art.present(state.room, level, state.elapsed_ms, reduced, active)


func clear_confirmation() -> void:
	_last_purchase = ""


func present(state: GameState) -> void:
	if state != _state:
		_lock_until = 0
		_highlight_until = 0
		_state = state
		clear_confirmation()
	var purchased := not _last_purchase.is_empty()
	var title := "✓ " + tr(_last_purchase) if purchased else tr("reel.title")
	_title.text = title + "   " + GameText.rate(state.income())
	_title.add_theme_color_override("font_color", ShopTheme.GREEN if purchased else Palette.LIGHT)
	_title.add_theme_font_size_override("font_size", 19 if purchased else 21)
	for room: String in ROOMS:
		_present_room(room)


func _present_room(room: String) -> void:
	var item := _offers[room]
	var listen := _listen[room]
	var level := _state.reels.level(room)
	var cost := price(_state, room)
	listen.visible = level > 0 and cost > 0
	listen.accessibility_name = tr("reel.listen") + " " + tr("game." + room)
	ShopTheme.button(listen, ShopTheme.SEA if _state.reels.selected == room else ShopTheme.STEEL)
	item.present(_state, room, cost, _item_key(room), show_wait)


func _item_key(room: String) -> String:
	if room == "workshop" and not _state.radio:
		return "radio.buy"
	if price(_state, room) == 0:
		return "reel.listen"
	return "reel.%s.%d" % [room, _state.reels.level(room) + 1]


func _begin(room: String) -> void:
	if not _held.is_empty() or _state.elapsed_ms < _lock_until:
		_offers[room].cancel()
		return
	_held = room
	_expected = -1 if room == "workshop" and not _state.radio else _state.reels.level(room)


func _end(room: String) -> void:
	if _held == room:
		_held = ""


func _confirm(room: String) -> void:
	if not is_visible_in_tree() or _state.elapsed_ms < _lock_until:
		return
	if _expected == 5:
		_play(room)
		return
	var key := _item_key(room)
	var bought := _state.buy("radio") if _expected == -1 else _state.buy_reel(room, _expected)
	if not bought:
		return
	_last_purchase = key
	_lock_until = _state.elapsed_ms + LOCK_MS
	if _expected >= 0:
		_play(room, true)
	else:
		changed.emit()


func _play(room: String, purchased := false) -> void:
	if not is_visible_in_tree() or _state.reels.level(room) == 0:
		return
	if not purchased:
		clear_confirmation()
	_state.open_room(room)
	_state.reels.selected = room
	_highlight_until = _state.elapsed_ms + 1800
	_sound.play_channel(room, _state.reels.level(room))
	changed.emit()


func _triangle(item: Button) -> void:
	var center := (item.size / 2).floor()
	for i in 8:
		item.draw_rect(Rect2(center.x - 6 + 2 * i, center.y - 10 + i, 2, 20 - 2 * i), Palette.LIGHT)
