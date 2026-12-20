class_name CircuitTrial
extends MarginContainer

const PROFILE := "user://r13-circuit.json"
const REPEAT_MS := 500
@export var large := true
@export var reduced := false
var manual := false
var profile := PROFILE
var wall_clock := Callable()
var model := CircuitModel.new()
var _box := VBoxContainer.new()
var _deck := VBoxContainer.new()
var _report := VBoxContainer.new()
var _meter := Label.new()
var _language: ActionButton
var _art := CircuitArt.new()
var _lamp: ActionButton
var _radio: ActionButton
var _bases := Label.new()
var _state := Label.new()
var _options: Dictionary[String, ActionButton] = {}
var _lock := Label.new()
var _apply: ActionButton
var _cancel: ActionButton
var _buy: ActionButton
var _cells: Array[Label] = []
var _draft := ""
var _feedback := ""
var _until := 0
var _held: ActionButton
var _repeat_at := 0
var _last_tick := 0
var _paused := false
var _original := ""
var _last_style: Array = []


func _ready() -> void:
	_original = TranslationServer.get_locale()
	theme = theme.duplicate()
	theme.default_font_size = 19 if large else 16
	SafeArea.apply(self)
	resized.connect(SafeArea.apply.bind(self))
	if not profile.is_empty():
		_load()
		_save()
	add_child(_box)
	_box.add_theme_constant_override("separation", 8)
	var header := _row(_box)
	_label(header, _meter, "Wallet")
	_meter.add_theme_color_override("font_color", Palette.MINT)
	_language = _button(header, "Language", "", _switch_language)
	_language.size_flags_horizontal = SIZE_SHRINK_END
	var reload := _button(header, "Reload", "circuit.reload", _reload)
	reload.size_flags_horizontal = SIZE_SHRINK_END
	for page in [_deck, _report]:
		_box.add_child(page)
		page.size_flags_vertical = SIZE_EXPAND_FILL
		page.add_theme_constant_override("separation", 8)
	_build_deck()
	_build_report()
	_report.hide()
	_last_tick = Time.get_ticks_msec()
	set_process(not manual)
	present()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Palette.NIGHT)


func _build_deck() -> void:
	_deck.add_child(_art)
	_art.size_flags_vertical = SIZE_EXPAND_FILL
	var targets := _row(_deck)
	_lamp = _target(targets, "Lamp")
	_radio = _target(targets, "Radio")
	_label(_deck, _bases, "Bases")
	_label(_deck, _state, "Position")
	_state.add_theme_color_override("font_color", Palette.GOLD)
	_label(_deck, _lock, "NoContact")
	_lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lock.text = "circuit.contact"
	for id: String in ["auto", "hand", "off"]:
		_options[id] = _button(_deck, id.capitalize(), "", _select.bind(id))
	var actions := _row(_deck)
	_apply = _button(actions, "Confirm", "circuit.confirm", _confirm)
	_cancel = _button(actions, "Cancel", "circuit.cancel", _cancel_change)
	_apply.exclude_simultaneous_presses_with(_cancel)
	var nav := _row(_deck)
	_buy = _button(nav, "Buy", "", _upgrade)
	_button(nav, "Compare", "circuit.compare", _show_report.bind(true))


func _build_report() -> void:
	var title := Label.new()
	_label(_report, title, "Example")
	title.text = "circuit.title"
	title.theme_type_variation = "Title"
	var example := Label.new()
	_label(_report, example, "Initial")
	example.text = "circuit.example"
	for i in 4:
		var row := _row(_report)
		row.size_flags_vertical = SIZE_EXPAND_FILL
		for j in 3:
			var cell := Label.new()
			_label(row, cell, "Cell%d%d" % [i, j])
			cell.add_theme_stylebox_override("normal", Palette.box(Palette.SURFACE, 7, 3))
			if i == 0:
				cell.text = ["circuit.count", "circuit.auto", "circuit.hand"][j]
				cell.add_theme_color_override("font_color", Palette.GOLD)
			else:
				_cells.append(cell)
	var tip := Label.new()
	_label(_report, tip, "Tip")
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.text = "circuit.tip"
	var time := _row(_report)
	_button(time, "Boost", "circuit.boost", _skip.bind(false))
	_button(time, "Leave", "circuit.leave", _skip.bind(true))
	var reset := Label.new()
	_label(_report, reset, "Reset")
	reset.text = "circuit.reset"
	var setups := _row(_report)
	_button(setups, "Single", "circuit.single", _reset.bind(CircuitModel.Setup.SINGLE))
	_button(setups, "Pair", "circuit.pair", _reset.bind(CircuitModel.Setup.PAIR))
	_button(setups, "Maximum", "circuit.peak", _reset.bind(CircuitModel.Setup.MAXIMUM))
	_button(_report, "Back", "circuit.back", _show_report.bind(false))


func _label(parent: Container, node: Label, id: String) -> void:
	node.name = id
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.size_flags_horizontal = SIZE_EXPAND_FILL
	parent.add_child(node)


func _row(parent: Container) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	return row


func _button(parent: Container, id: String, key: String, action: Callable) -> ActionButton:
	var item := Palette.action(parent, id, key, action)
	ShopTheme.button(item, ShopTheme.STEEL, 18 if large else 16)
	return item


func _target(parent: Container, id: String) -> ActionButton:
	var item := _button(parent, id, "", Callable())
	item.started.connect(_start.bind(item))
	item.ended.connect(_end.bind(item))
	return item


func _start(item: ActionButton) -> void:
	if _held or _paused:
		item.cancel()
		return
	_sync()
	_held = item
	_repeat_at = model.elapsed_ms + REPEAT_MS
	_impulse()
	present()


func _end(item: ActionButton) -> void:
	if _held == item:
		_sync()
		_held = null


func _impulse() -> void:
	var gain := model.impulse()
	_feedback = tr("circuit.tap") % GameText.number(gain)
	_until = model.elapsed_ms + 400


func advance(ms: int) -> void:
	var target := model.elapsed_ms + ms
	while _held and _repeat_at < target:
		model.advance(_repeat_at - model.elapsed_ms)
		_impulse()
		_repeat_at += REPEAT_MS
	model.advance(target - model.elapsed_ms)
	present()


func _sync() -> void:
	if manual or _paused:
		return
	var now := Time.get_ticks_msec()
	var delta_ms := now - _last_tick
	_last_tick = now
	if delta_ms > 0:
		advance(delta_ms)


func _process(_delta: float) -> void:
	_sync()


func _switch_language() -> void:
	_sync()
	TranslationServer.set_locale("en" if TranslationServer.get_locale() == "ru" else "ru")
	_until = 0
	_save()
	present()


func _select(id: String) -> void:
	_sync()
	_draft = id
	present()


func _confirm() -> void:
	_sync()
	if model.request(_draft):
		_draft = ""
		_save()
		present()


func _cancel_change() -> void:
	_sync()
	_draft = ""
	model.cancel()
	_save()
	present()


func _upgrade() -> void:
	_sync()
	if model.buy():
		_save()
		present()


func _show_report(show_table: bool) -> void:
	_sync()
	if _held:
		_held.cancel()
	_report.visible = show_table
	_deck.visible = not show_table
	present()


func _reset(preset: CircuitModel.Setup) -> void:
	model = CircuitModel.new()
	model.setup = preset
	if preset == CircuitModel.Setup.MAXIMUM:
		model.mode = CircuitModel.AUTO
	_draft = ""
	_until = 0
	_last_tick = Time.get_ticks_msec()
	_show_report(false)
	_save()


func _skip(away: bool) -> void:
	_sync()
	if away:
		var paid := model.absence(10 * 3600000)
		_feedback = tr("circuit.credit") % GameText.number(paid)
		_until = model.elapsed_ms + 5000
	else:
		model.advance(90000)
	_show_report(false)
	_save()


func present() -> void:
	_meter.text = "%d\n%s" % [floori(model.units / 10000.0), GameText.rate(model.rate())]
	_language.text = tr("circuit.lang")
	var view := [
		TranslationServer.get_locale(),
		model.setup,
		_draft,
		model.pending,
		model.mode,
		_report.visible
	]
	if view != _last_style:
		_last_style = view
		_style()
	if not _deck.visible:
		return
	var recent := model.elapsed_ms < _until
	_art.present(model, recent, reduced)
	_buy.disabled = model.price() == 0 or model.units < model.price() * CircuitModel.UNITS
	var active := tr("circuit.none" if model.mode == CircuitModel.OFF else "circuit." + model.mode)
	var remaining := GameText.number(ceilf(model.remaining_ms() / 100.0) / 10.0)
	if not model.pending.is_empty():
		var next := tr(
			"circuit.none" if model.pending == CircuitModel.OFF else "circuit." + model.pending
		)
		_state.text = "%s → %s · %s" % [active, next, tr("circuit.wait") % remaining]
	elif recent:
		_state.text = _feedback
	elif model.paired():
		_state.text = active + " · " + tr("circuit.roll") % remaining
	else:
		_state.text = tr("circuit.open")


func _style() -> void:
	if _report.visible:
		for i in 3:
			var count: int = [0, 10, 20][i]
			_cells[3 * i].text = str(count)
			_cells[3 * i + 1].text = GameText.number(CircuitModel.sample(CircuitModel.AUTO, count))
			_cells[3 * i + 2].text = GameText.number(CircuitModel.sample(CircuitModel.HAND, count))
		return
	_lamp.text = tr("circuit.lamp") + " · " + str(model.kitchen())
	_radio.text = tr("circuit.radio") + " · " + str(model.workshop())
	var lower := tr("circuit.nina" if model.kitchen() < model.workshop() else "circuit.semyon")
	_bases.text = (
		tr("circuit.echo") % GameText.number(model.kitchen() * 0.5)
		+ " · "
		+ tr("circuit.weak") % lower
	)
	_buy.text = tr("circuit.buy") % model.price() if model.price() else tr("circuit.limit")
	_lock.visible = not model.paired()
	_apply.get_parent().visible = model.paired()
	_apply.disabled = _draft.is_empty() or _draft == model.mode or _draft == model.pending
	_cancel.disabled = _draft.is_empty() and model.pending.is_empty()
	for id in _options:
		var item := _options[id]
		item.visible = model.paired()
		var gain := GameText.rate(model.rate(id))
		if id == CircuitModel.HAND:
			gain = tr("circuit.tap") % GameText.number(model.bonus()) + "\n" + tr("circuit.delay")
		var selected := _draft == id or (_draft.is_empty() and model.pending == id)
		item.text = ("→ " if selected else "") + tr("circuit." + id) + " · " + gain
		ShopTheme.button(item, ShopTheme.SEA if selected else ShopTheme.STEEL, 18 if large else 16)


func _reload() -> void:
	_sync()
	if _held:
		_held.cancel()
	_save()
	if profile.is_empty():
		var copy := CircuitModel.new()
		if copy.restore(JSON.parse_string(JSON.stringify(model.snapshot()))):
			model = copy
	else:
		_load()
		_save()
	_draft = ""
	_until = 0
	_last_tick = Time.get_ticks_msec()
	present()


func _save() -> void:
	if profile.is_empty():
		return
	if not _paused:
		model.saved_at = maxi(model.saved_at, _now())
	var file := FileAccess.open(profile, FileAccess.WRITE)
	if file:
		var data := model.snapshot()
		data.language = TranslationServer.get_locale()
		file.store_string(JSON.stringify(data))


func _load() -> void:
	if not FileAccess.file_exists(profile):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(profile))
	if model.restore(data):
		model.resume(_now())
		if data.get("language") in ["ru", "en"]:
			TranslationServer.set_locale(data.language)


func _now() -> int:
	if wall_clock.is_valid():
		return wall_clock.call()
	return floori(Time.get_unix_time_from_system() * 1000)


func _notification(what: int) -> void:
	if manual or not is_node_ready():
		return
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			_sync()
			for item in find_children("*", "ActionButton", true, false):
				item.cancel()
			_save()
			_paused = true
		NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_APPLICATION_FOCUS_IN:
			if _paused:
				_paused = false
				_last_tick = Time.get_ticks_msec()
				model.resume(_now())
				_save()
				present()
		NOTIFICATION_WM_CLOSE_REQUEST:
			_sync()
			_save()


func _exit_tree() -> void:
	_save()
	TranslationServer.set_locale(_original)
