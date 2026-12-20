class_name Main
extends MarginContainer

var state := GameState.new()
var time_source: Callable
var replay_input := false
var profile := "user://progress" if DisplayServer.get_name() != "headless" else ""
var options: Preferences
var session := Profile.new()
var _bench := HandBench.new()
var _from_bench := false
var _flour := FlourPanel.new()
var _mail := MailButton.new()
var _badge := PipeBadge.new()
var _journal := Journal.new()
var _notice := ReturnNotice.new()
var _return_house := false
var _return_shift := false
var _focused := true
var _clock := session.clock
var _intro := FirstShift.new()
var _greeting_ms := 0
var _collapsed := false
var _reading_ms := 0
var _spoken_key := ""
var _settings_panel := SettingsPanel.new()
var _debug: DebugPanel
var _read: ActionButton
var _light_until := 0
var _earnings := Earnings.new()
var _observed: GameState
var _owner: ActionButton
var _lamp := ActionButton.new()
var _upgrades := UpgradeShelf.new()
var _buy := Shelf.new()
var _reply: ActionButton
var _inspect: ActionButton
var _link := WorkshopLink.new()
var _marks := ActionButton.new()
var _pipe_invite := false
var _rail := ActionButton.new()
var _receiver := ActionButton.new()
var _pipe := ActionButton.new()
var _house_button: ActionButton
var _radio_buy: ActionButton
var _flash: ActionButton
var _shop: ActionButton
var _night := NightPanel.new()
var _shift := ShiftPanel.new()
var _shift_button := EchoShortcut.new()
var _knock := KnockPanel.new()
var _inspecting := false
var _sequence := PackedStringArray()
var _signal_start := 0
var _save_warning := SaveWarning.new()
var _settings_open := false
var _settings_error := ""
var _stored_language: String

@onready var speech: PanelContainer = $Game/Speech
@onready var workshop: Workshop = $Game/Scene/Workshop
@onready var house: House = $Game/Overview
@onready var game: VBoxContainer = $Game
@onready var kitchen: Kitchen = $Game/Scene/Kitchen
@onready var panel: VBoxContainer = $Game/Panel
@onready var line: Label = $Game/Speech/Text/Line
@onready var hint: Label = $Game/Hint
@onready var _header: RoomHeader = $Game/Header/Balance


func _ready() -> void:
	var config := "user://settings.cfg" if profile == "user://progress" else profile + ".cfg"
	options = Preferences.new(config if profile != "" else "")
	var args := OS.get_cmdline_user_args()
	if profile == "" and not args.is_empty() and args[0] in ["ru", "en"]:
		options.language = args[0]
		options.apply()
	_stored_language = options.language
	session.start(profile + ".json" if profile != "" else "", state, _now())
	if get_tree().current_scene == self:
		print("Ghost Game ready: ", state.room, " / ", tr("game.kitchen"))
	theme = preload("res://ui/theme/game_theme.tres").duplicate()
	SafeArea.apply(self)
	resized.connect(SafeArea.apply.bind(self))
	var settings := _settings_panel
	settings.debug.connect(_show_debug)
	$SettingsView.add_child(settings)
	settings.setup(options)
	settings.changed.connect(_change_options)
	settings.closed.connect(_settings.bind(false))
	_setup_mail()
	_shop = _header.setup(shift.bind(true, true), _settings.bind(true))
	$Game/Speech.add_theme_stylebox_override("panel", Palette.box(Palette.PAPER, 14, 12))
	_lamp.name = "Lamp"
	_lamp.self_modulate.a = 0.0
	_lamp.size = Vector2(94, 70)
	_lamp.focus_mode = FOCUS_NONE
	kitchen.add_child(_lamp)
	kitchen.resized.connect(_position_items)
	$Game/Scene.item_rect_changed.connect(_render, CONNECT_DEFERRED)
	_bind_hold(_lamp)
	_rail.name = "Radiator"
	_rail.self_modulate.a = 0.0
	_rail.size = Vector2(56, 48)
	kitchen.add_child(_rail)
	_bind_hold(_rail)
	_marks.name = "PipeMarks"
	_marks.self_modulate.a = 0
	kitchen.add_child(_badge)
	kitchen.add_child(_marks)
	_marks.confirmed.connect(_contact.bind("knock"))
	_setup_house()
	_bench.setup(game, kitchen, $Game/Location)
	_flour.setup(game, panel, kitchen)
	_flour.opened.connect(_choose_flour.bind(true))
	_flour.biscuit_action.connect(_change_biscuit)
	_flour.selected.connect(_place_flour)
	_flour.closed.connect(_choose_flour.bind(false))
	_bind_hold(_bench.hammer)
	_bench.changed.connect(_night_changed)
	_bench.visiting.connect(enter.bind("kitchen", true))
	add_child(_earnings)
	add_child(_save_warning)
	_save_warning.setup($Game/Header/Rate)
	_save_warning.retry.connect(_retry_save)
	_save_warning.temporary.connect(session.play_without_saving)
	_save_warning.dismissed.connect(_dismiss_warning)
	session.status_changed.connect(_present_warning)
	_knock.visible = state.answering
	_knock.rules = state.nina
	game.add_child(_knock)
	_knock.selected.connect(_choose)
	_knock.submitted.connect(send_answer)
	_knock.closed.connect(answer.bind(false))
	_knock.changed.connect(_cancel)
	_knock.changed.connect(refresh)
	_shift.visible = false
	game.add_child(_shift)
	_shift.guard_contact(_receiver)
	_shift.guard_contact(_marks)
	_shift.changed.connect(refresh)
	_shift.selected.connect(_buy_upgrade)
	_shift.reply_requested.connect(answer.bind(true))
	panel.add_child(_upgrades)
	_link.setup(panel, kitchen, _inspect_clue, _unlock)
	_upgrades.selected.connect(_buy_upgrade)
	_upgrades.preview_changed.connect(refresh)
	_shift.closed.connect(shift.bind(false))
	var actions := HBoxContainer.new()
	panel.add_child(actions)
	_flash = Palette.action(actions, "Flash", "game.flash", Callable(), Palette.GOLD)
	_bind_hold(_flash)
	_flash.draw.connect(_draw_switch)
	_read = Palette.action(actions, "Read", "…", _toggle_speech)
	_read.tooltip_text = "game.read"
	_read.size_flags_horizontal = SIZE_SHRINK_END
	actions.add_child(_shift_button)
	_shift_button.confirmed.connect(shift.bind(true))
	_buy.name = "BuyLamp"
	panel.add_child(_buy)
	for item: ActionButton in [_buy, _link]:
		item.started.connect(_begin_purchase.bind(item))
	_buy.confirmed.connect(_purchase)
	_radio_buy = Palette.action(panel, "BuyRadio", "", _buy_radio, Palette.MINT)
	_bench.entry.exclude_simultaneous_presses_with(_radio_buy)
	var row := HBoxContainer.new()
	row.name = "Conversation"
	panel.add_child(row)
	_reply = Palette.action(row, "Reply", "knock.reply", answer.bind(true), Palette.MINT)
	_inspect = Palette.action(row, "Inspect", "knock.inspect", _inspect_clue)
	ShopTheme.button(_flash, ShopTheme.SUN, 20)
	ShopTheme.button(_read)
	ShopTheme.button(_reply, ShopTheme.SEA)
	ShopTheme.button(_inspect)
	_night.setup(game, panel, $Game/Scene)
	_night.changed.connect(_night_changed)
	refresh()


func _night_changed(save: bool) -> void:
	_from_bench = _from_bench and state.room == "kitchen" and not _night.on_line()
	_cancel()
	if save:
		session.save(state, _now())
	refresh()


func _change_biscuit(action: String) -> void:
	if not _flour.biscuit.is_visible_in_tree():
		return
	var changed := false
	match action:
		"leave":
			changed = state.flour.leave_biscuit()
		"take":
			changed = state.flour.take_biscuit()
		"again":
			changed = state.flour.again()
	if changed:
		_cancel()
		session.save(state, _now())
		refresh()


func _choose_flour(open: bool) -> void:
	_cancel()
	_flour.visible = open
	if open:
		_inspecting = false
	refresh()


func _place_flour(place: String) -> void:
	if _flour.is_visible_in_tree() and state.flour.choose(place):
		session.save(state, _now())
		_choose_flour(false)


func _setup_house() -> void:
	_house_button = Palette.action($Game/Location, "House", "house.back", overview)
	_house_button.size_flags_horizontal = SIZE_SHRINK_END
	ShopTheme.button(_house_button, ShopTheme.STEEL, 17)
	house.setup(enter, _unlock, $Game/Header)
	_receiver.name = "Receiver"
	_pipe.name = "WorkshopPipe"
	for item: ActionButton in [_receiver, _pipe]:
		item.self_modulate.a = 0
		item.size = Vector2(62, 60)
		workshop.add_child(item)
	workshop.resized.connect(_position_items)
	_receiver.confirmed.connect(_contact.bind("radio"))
	_bind_hold(_pipe)


func _contact(sign_id: String) -> void:
	if _knock.visible:
		_choose(sign_id)
	else:
		_shift.hide()
		answer(true, sign_id == "knock")


func overview() -> void:
	_flour.hide()
	_cancel()
	house.visible = true
	refresh()


func _unlock() -> void:
	if _owner != null or not (house.visible or _link.is_visible_in_tree()):
		return
	if state.workshop_unlocked or state.buy("workshop"):
		enter("workshop")
		session.save(state, _now())


func _buy_radio() -> void:
	if state.buy("radio"):
		session.save(state, _now())
		_earnings.clear()
	refresh()


func enter(id: String, from_bench: bool = false) -> void:
	if not state.open_room(id):
		return
	_from_bench = from_bench
	_cancel()
	_inspecting = false
	_sequence.clear()
	_earnings.clear()
	_light_until = 0
	house.clear_reply()
	house.visible = false
	refresh()


func _position_items() -> void:
	var receiver := workshop.receiver_bounds()
	_receiver.size = receiver.size
	_receiver.position = receiver.position
	_pipe.position = workshop.radiator_center() - _pipe.size / 2
	_lamp.size = kitchen.lamp_size()
	_lamp.position = kitchen.lamp_center() - _lamp.size / 2
	_rail.position = kitchen.radiator_center() - _rail.size / 2
	_rail.position.x = maxf(_rail.position.x, _lamp.get_rect().end.x + 8)
	var marks := kitchen.mark_bounds()
	_marks.size = marks.size.max(Vector2(48, 48))
	_marks.position = marks.get_center() - _marks.size / 2
	_marks.position.x = minf(_marks.position.x, kitchen.size.x - _marks.size.x)
	_marks.position.x = maxf(_marks.position.x, _lamp.get_rect().end.x + 8)
	_rail.position.y = maxf(_rail.position.y, _marks.size.y + 8)
	_marks.position.y = clampf(_marks.position.y, 0, _rail.position.y - _marks.size.y - 8)


func _bind_hold(button: ActionButton) -> void:
	button.started.connect(_press.bind(button))
	button.ended.connect(_release.bind(button))


func _release(button: ActionButton) -> void:
	if _owner == button:
		state.release()
		_upgrades.blocked = false
		_shift.blocked = false
		_owner = null


func _press(button: ActionButton) -> void:
	var radiator := button == _rail or button == _pipe
	if _knock.visible:
		_choose("knock" if radiator else "radio" if state.room == "workshop" else "light")
		return
	if _owner or _buy.is_held() or _link.is_held() or _upgrades.busy() or _shift.busy():
		return
	_upgrades.blocked = true
	_shift.blocked = true
	_owner = button
	if button == _bench.hammer:
		if not button.is_held() or not state.press_hand(_bench.tool):
			_release(button)
	elif state.press():
		if radiator:
			_play(PackedStringArray(["knock"]))
		_intro.on_flash(state)
	refresh()


func answer(open: bool, from_pipe := false) -> void:
	_flour.hide()
	_cancel()
	_pipe_invite = from_pipe and state.nina.draft.is_empty() and state.nina.feedback.is_empty()
	_inspecting = false
	state.answering = open
	_knock.set_open(open)
	if open:
		_journal.player.listen(state.album.installed())
	panel.visible = not open
	refresh()


func shift(open: bool, goods := false) -> void:
	_cancel()
	if open:
		_shift.open(goods)
	else:
		_shift.hide()
	_inspecting = false
	panel.visible = not open
	refresh()


func _choose(id: String) -> void:
	if _knock.visible and _knock.rules.choose(id):
		_cancel()
		_knock.reset_help()
		_pipe_invite = false
		_play(PackedStringArray([id]))
	refresh()


func _play(signs: PackedStringArray) -> void:
	_sequence = signs.duplicate()
	_signal_start = state.elapsed_ms
	_render()


func send_answer() -> void:
	if not _knock.rules.can_submit():
		return
	_knock.reset_help()
	_play(_knock.rules.draft)
	if state.submit():
		answer(false)
	else:
		refresh()


func _inspect_clue() -> void:
	if _owner or _upgrades.busy() or _flour.visible or _shift.visible:
		return
	_cancel()
	_inspecting = not _inspecting
	refresh()


func _buy_upgrade(id: String) -> void:
	if id == "lamp":
		_purchase()
		return
	if _owner != null or not state.buy(id):
		return
	if id == "spoon":
		kitchen.start_spoon()
	_earnings.clear()
	session.save(state, _now())
	refresh()


func _begin_purchase(item: ActionButton) -> void:
	if _owner != null:
		item.cancel()


func _purchase() -> void:
	if _owner == null and state.buy_lamp():
		_intro.on_purchase()
		_earnings.clear()
		session.save(state, _now())
		_light_until = state.elapsed_ms + 400
	refresh()


func _settings(open: bool) -> void:
	_cancel()
	if _debug:
		_debug.hide()
	_settings_panel.visible = true
	_settings_open = open
	refresh()


func _change_options() -> void:
	_journal.set_rewire(state, options.rewire)
	if options.store():
		_stored_language = options.language
		_settings_error = ""
	else:
		_settings_error = (
			"recovery.language" if options.language != _stored_language else "recovery.settings"
		)
	refresh()


func _retry_save() -> void:
	var loading := session.blocked
	session.retry(state, _now())
	if loading and not session.blocked:
		_knock.visible = state.answering
		_notice.announce(session.saves.offline_gain)
	refresh()


func _dismiss_warning() -> void:
	if session.status == Profile.Status.WRITE_FAILED:
		session.dismiss_write_warning()
	else:
		_settings_error = ""
	refresh()


func _present_warning() -> void:
	if not is_inside_tree():
		return
	var was_visible := _save_warning.visible
	_save_warning.present(session, _settings_error)
	if _save_warning.visible != was_visible:
		_cancel()
	game.visible = not _save_warning.visible and not _settings_open
	$SettingsView.visible = not _save_warning.visible and _settings_open
	if _save_warning.visible:
		_earnings.hide()


func _cancel() -> void:
	_earnings.clear()
	state.release()
	_upgrades.blocked = false
	_shift.blocked = false
	_upgrades.dismiss()
	_owner = null
	_cancel_buttons()


func _cancel_buttons() -> void:
	for button: Node in find_children("*", "", true, false):
		if button is ActionButton:
			button.cancel()


func _now() -> int:
	if time_source.is_valid():
		return time_source.call()
	return int(Time.get_unix_time_from_system() * 1000)


func _notification(what: int) -> void:
	if not is_node_ready():
		return
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT:
			if not replay_input:
				_focused = false
				_cancel()
		NOTIFICATION_APPLICATION_FOCUS_IN:
			_focused = true
		NOTIFICATION_APPLICATION_PAUSED:
			_cancel()
			_clock.pause(_now())
			session.save(state, _now())
		NOTIFICATION_APPLICATION_RESUMED:
			if _clock.paused_at_ms < 0:
				return
			var before := state.fear
			advance(_clock.resume(_now()), false)
			_notice.announce(snappedf(state.fear - before, 0.0001))
			session.save(state, _now())
		NOTIFICATION_WM_CLOSE_REQUEST:
			session.save(state, _now())


func _exit_tree() -> void:
	session.status_changed.disconnect(_present_warning)
	if _clock.paused_at_ms < 0:
		session.save(state, _now())


func set_language(language: String) -> void:
	_cancel_buttons()
	options.language = language
	_change_options()


func cancel_input() -> void:
	_cancel()


func _process(delta: float) -> void:
	advance(_clock.tick(delta))


func advance(ms: int, active := true) -> void:
	if ms <= 0 or session.blocked:
		return
	var new_print := false
	var previous := state.fear
	var delivered := state.letter
	var upstairs_mail := state.radio_letter
	if active and $Game/Scene.is_visible_in_tree():
		_notice.tick(ms)
	var prior := _intro.dialogue(state.stage)
	var nudge := _intro.nudge
	var greeting := _greeting_ms >= 900
	var was_collapsed := _collapsed
	var playing := active and _focused and game.visible
	if playing and house.visible:
		house.advance(ms)
	elif (
		playing
		and state.room == "kitchen"
		and not _shift.visible
		and not _journal.visible
		and not _night.active()
	):
		if state.stage != GameState.AUTOMATED and _reading_ms > 0:
			_reading_ms = maxi(0, _reading_ms - ms)
			if _reading_ms == 0:
				_collapsed = true
		_greeting_ms += ms
		_upgrades.advance(ms)
		_intro.advance(ms, state, _owner != null)
		if _flour.art.is_visible_in_tree():
			# Count period boundaries before advance, including frames spanning multiple blinks.
			var blinks := floori((state.elapsed_ms % 1000 + ms) / 1000.0)
			new_print = blinks > 0 and state.flour.blink(blinks)
	state.advance(ms)
	session.advance(state, ms, _now())
	if new_print or delivered != state.letter or upstairs_mail != state.radio_letter:
		session.save(state, _now())
		refresh()
		return
	_render()
	if (
		prior != _intro.dialogue(state.stage)
		or nudge != _intro.nudge
		or greeting != (_greeting_ms >= 900)
		or was_collapsed != _collapsed
		or floori(previous) != floori(state.fear)
		or (_shift.visible and _shift.countdown_changed(ms, previous))
	):
		refresh()


func _earned(amount: float) -> void:
	var source := _owner if _owner else (_rail if state.room == "kitchen" else _pipe)
	var point := source.get_global_rect().get_center()
	if source == _flash:
		point = source.global_position + Vector2(source.size.x - 31, 12)
	elif source == _bench.hammer:
		point = _bench.global_position + Vector2(_bench.size.x - 56, 64)
	_earnings.credit(
		state.elapsed_ms,
		amount,
		point - _earnings.global_position,
		source in [_flash, _bench.hammer]
	)
	_light_until = state.elapsed_ms + 400


func _render() -> void:
	if _journal.visible:
		return
	if _bench.visible:
		_earnings.visible = game.visible
		_earnings.present(state, options.reduced, Vector2.ZERO, 0)
		return
	_night.render(state, options.reduced)
	_badge.present(state.album.installed(), _pipe if state.room == "workshop" else _rail)
	var automatic := state.stage == GameState.AUTOMATED
	var lit := state.elapsed_ms < _light_until or (automatic and state.elapsed_ms % 1000 < 350)
	var origin := _lamp if state.room == "kitchen" else _receiver
	var gain := float(state.balance.lamp_per_second) if automatic else 0.0
	if state.room == "workshop":
		gain = float(state.workshop_base())
	_earnings.visible = (
		game.visible and not house.visible and not _knock.visible and not _night.active()
	)
	_earnings.present(
		state,
		options.reduced,
		origin.get_global_rect().get_center() - _earnings.global_position,
		gain * (1.5 if state.echo == state.room else 1.0)
	)
	var index := floori((state.elapsed_ms - _signal_start) / 460.0)
	var sign_id := _sequence[index] if index >= 0 and index < _sequence.size() else ""
	if state.room == "workshop":
		workshop.knock = sign_id == "knock"
		var tuning := sign_id == "radio" or state.elapsed_ms < _light_until
		if state.radio and not options.reduced:
			tuning = tuning or state.elapsed_ms % 2000 < 500
		workshop.present(
			3 if state.radio else 0, tuning, state.radio_solved, state.radio_letter, options.reduced
		)
		return
	var level := clampf((_light_until - state.elapsed_ms) / 400.0, 0.0, 1.0)
	kitchen.feedback(
		_earnings.manual.visible, not automatic and state.fear >= state.lamp_cost(), level
	)
	kitchen.knock = sign_id == "knock"
	kitchen.animate_at(state.elapsed_ms)
	kitchen.upgrades(state.bulb, state.spoon, state.echo == "kitchen")
	kitchen.preview_product(_shift.preview if _shift.visible else "")
	if not sign_id.is_empty():
		lit = sign_id == "light"
	kitchen.present(
		state.stage,
		automatic if options.reduced and sign_id == "" else lit,
		state.solved,
		state.letter,
		options.reduced
	)
	kitchen.sugar(state.sugar_used)
	_marks.visible = kitchen.has_marks() or (automatic and not state.spoon and not state.solved)
	var rate := _earnings.passive
	if _marks.visible and rate.get_global_rect().intersects(_marks.get_global_rect()):
		rate.global_position.x = _marks.global_position.x - rate.size.x - 8
		rate.global_position.y = maxf(
			kitchen.global_position.y, _lamp.global_position.y - rate.size.y
		)


func _present_flour() -> void:
	var enabled := options.flour and state.room == "kitchen" and state.stage == GameState.AUTOMATED
	_flour.art.visible = enabled and not _knock.visible and not _shift.visible
	var trail := state.flour
	_notice.set_trail_visible(_flour.art.visible and not trail.place.is_empty())
	_flour.sieve.visible = _flour.art.visible and not _flour.visible and trail.biscuit.is_empty()
	_flour.biscuit.visible = (
		_flour.art.visible
		and not _flour.visible
		and trail.prints == FlourTrail.MAX_PRINTS
		and not _inspecting
		and _upgrades.preview().is_empty()
	)
	if not _flour.art.visible:
		_flour.hide()
		return
	_flour.art.present(trail.place, trail.prints, trail.biscuit)
	if _flour.biscuit.visible:
		var can_save := session.status in [Profile.Status.READY, Profile.Status.RESTORED]
		_flour.biscuit.present(trail, can_save and not session.original)
		speech.hide()
	_flour.sieve.accessibility_name = tr("flour.sieve")
	if _flour.visible:
		_flour.present(state.flour.place)
		panel.hide()
		hint.hide()
		line.text = tr("flour.prompt")


func refresh() -> void:
	if _observed != state:
		_night.close()
		if _observed:
			_observed.manual_earned.disconnect(_earned)
		_observed = state
		state.manual_earned.connect(_earned)
		_earnings.clear()
	_earnings.visible = false
	theme.default_font_size = 19 if options.large else 16
	_present_warning()
	line.custom_minimum_size.y = 75 if options.large else 64
	_header.present(state, options.large, session.status == Profile.Status.READY)
	_mail.visible = state.solved and not _journal.visible
	_shop.visible = (
		not house.visible
		and not _knock.visible
		and not _shift.visible
		and not _journal.visible
		and not _night.active()
		and not _flour.visible
	)
	var store_parent := $Game/Location if state.solved else $Game/Header
	if _shop.get_parent() != store_parent:
		_shop.reparent(store_parent, false)
		store_parent.move_child(_shop, -2)
	_mail.present(state, options.large)
	_notice.present()
	if _journal.visible:
		_journal.present(state, options.reduced)
		return
	_bench.present(state, options, house.visible)
	if _bench.visible:
		_show_page(_bench)
		_render()
		return
	var upstairs := state.room == "workshop"
	var solved := state.radio_solved if upstairs else state.solved
	var automatic := state.stage == GameState.AUTOMATED
	_knock.rules = state.semyon if upstairs else state.nina
	kitchen.visible = not upstairs
	workshop.visible = upstairs
	$Game/Scene.custom_minimum_size.y = 145 if upstairs else (156 if _inspecting else 170)
	if _shift.visible:
		$Game/Scene.custom_minimum_size.y = 110
	$Game/Location.visible = not _knock.visible and not _shift.visible
	$Game/Location/Title.text = tr("house.title" if house.visible else "game." + state.room)
	$Game/Location/Street.visible = not state.solved or house.visible
	_house_button.visible = state.solved and not house.visible
	$Game/Scene.visible = not house.visible
	speech.visible = not house.visible
	hint.visible = not house.visible
	panel.visible = not house.visible and not _shift.visible and not _knock.visible
	if _night.present(state, _inspecting):
		$Game/Scene.visible = not _night.on_line()
		$Game/Location.hide()
		panel.hide()
		speech.hide()
		hint.hide()
		_flour.biscuit.hide()
		_flour.sieve.hide()
		_render()
		return
	if house.visible:
		_flour.biscuit.hide()
		house.present(state)
		return
	speech.get_node("Text/Name").text = tr("game.semyon" if upstairs else "game.nina")
	_rail.visible = automatic
	_buy.visible = not automatic
	_link.present(state, _inspecting, _shift.visible)
	_upgrades.visible = automatic and not upstairs and not _inspecting
	if _upgrades.visible and panel.visible:
		_upgrades.present(state, options.large)
		if not solved:
			hint.hide()
			$Game/Location.hide()
	_flash.text = tr("radio.tap" if upstairs else "game.flash")
	_receiver.accessibility_name = tr("knock.radio" if _knock.visible else "knock.reply")
	_radio_buy.visible = upstairs and not state.radio
	_radio_buy.disabled = state.fear < state.balance.radio_cost
	if _radio_buy.visible:
		var gain := state.balance.radio_per_second * (1.5 if state.echo == "workshop" else 1.0)
		var offer := GameText.offer(state, "radio.buy", false, state.balance.radio_cost, gain)
		_radio_buy.text = offer.replace("  ·  ", " · ")
		_radio_buy.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	$Game/Panel/Conversation.visible = automatic
	_reply.text = tr("knock.repeat" if solved else "knock.reply")
	_inspect.visible = solved
	_inspect.text = tr("knock.leave" if _inspecting else "knock.inspect")
	_shift_button.visible = solved
	if solved:
		_shift_button.present(state, options.large)
	_present_dialogue(upstairs, solved)
	if _shift.visible:
		speech.hide()
		hint.hide()
	else:
		_present_first(automatic)
	if _night.entry.visible and panel.visible:
		$Game/Scene.custom_minimum_size.y = 112 if upstairs else 126
		hint.hide()
		line.custom_minimum_size.y = 0
	_present_flour()
	if session.original:
		hint.show()
		hint.text = tr("game.debug_mode")
	_render()


func _present_first(automatic: bool) -> void:
	_read.visible = not automatic
	_flash.custom_minimum_size.y = 48 if automatic else 64
	if automatic:
		if panel.visible and state.room == "kitchen" and state.solved:
			speech.get_node("Text/Name").text = tr("game.nina") + "   ·   " + tr("knock.stamp")
			hint.hide()
			line.custom_minimum_size.y = 0
		_flash.remove_theme_font_size_override("font_size")
		if speech.get_parent() != game:
			speech.reparent(game, false)
			game.move_child(speech, $Game/Scene.get_index() + 1)
		return
	$Game/Location.hide()
	hint.hide()
	_flash.text = tr("game.flash") + "   +1"
	_flash.add_theme_font_size_override("font_size", 22)
	var key := _intro.nudge if not _intro.nudge.is_empty() else _intro.dialogue(state.stage)
	if key != _spoken_key:
		_spoken_key = key
		_collapsed = false
		_reading_ms = 6500
	var folded := _collapsed or (state.stage == 0 and _greeting_ms < 900)
	_read.text = "…" if folded else "×"
	_read.accessibility_name = tr("game.read" if folded else "game.fold")
	_buy.present(state)
	if speech.get_parent() == game:
		speech.reparent($Game/Scene, false)
	speech.visible = not folded
	line.custom_minimum_size.y = 0
	speech.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE)
	speech.grow_vertical = Control.GROW_DIRECTION_BEGIN
	speech.offset_left = 6
	speech.offset_right = -6
	speech.offset_bottom = -6
	speech.offset_top = -6


func _draw_switch() -> void:
	if state.stage < 3:
		Shelf.draw_lamp(_flash, Vector2(29, 34))


func _toggle_speech() -> void:
	_reading_ms = 0
	_collapsed = speech.visible
	_greeting_ms = maxi(900, _greeting_ms)
	refresh()


func _present_dialogue(upstairs: bool, solved: bool) -> void:
	var rules := _knock.rules
	var preview := _upgrades.preview() if _upgrades.visible else ""
	var reaction := not upstairs and _bench.show_reaction()
	if _knock.visible:
		line.text = tr(rules.request.prompt if rules.feedback.is_empty() else rules.feedback)
		if _pipe_invite and rules.draft.is_empty():
			line.text = tr("pipe.invite") + " " + line.text
		hint.text = _knock.describe()
	elif _shift.visible:
		_shift.present(state)
	elif not preview.is_empty():
		line.text = preview
	elif not _inspecting and state.tea.destination == state.room and not (_from_bench and reaction):
		speech.get_node("Text/Name").text = tr("game.nina")
		line.text = tr("tea.meeting." + state.room)
	elif solved:
		var message := "radio.found" if upstairs else "game.solved_line"
		if reaction:
			message = "hand.nina"
		line.text = tr(rules.request.clue if _inspecting else message)
		hint.text = tr("radio.stamp" if upstairs else "knock.stamp")
	elif upstairs:
		line.text = tr("radio.request")
		hint.text = tr("radio.diagram")
	else:
		line.text = tr(
			_intro.nudge if not _intro.nudge.is_empty() else _intro.dialogue(state.stage)
		)
		hint.text = tr("game.auto_hint" if state.stage == 3 else "game.hold_hint")


func _show_debug() -> void:
	if not OS.is_debug_build():
		return
	_settings(true)
	_settings_panel.hide()
	if not _debug:
		_debug = DebugPanel.new()
		$SettingsView.add_child(_debug)
		_debug.command.connect(debug_command)
	_debug.custom_minimum_size = size - Vector2(32, 56)
	_debug.show()
	_debug.refresh(state, session.original != null)


func _unhandled_key_input(event: InputEvent) -> void:
	if _save_warning.visible:
		return
	if event.is_action_pressed("ui_cancel") and $SettingsView.visible:
		_settings(false)
	elif event.is_action_pressed("ui_cancel") and _shift.visible:
		shift(false)
	elif event.is_action_pressed("ui_cancel") and _journal.visible:
		_close_journal()
	elif event.is_action_pressed("ui_cancel") and _bench.active:
		_bench.close()
	elif event.is_action_pressed("ui_cancel") and _night.active():
		_night.close()
		refresh()
	elif event.is_action_pressed("ui_cancel") and _flour.visible:
		_choose_flour(false)
	elif event is InputEventKey and event.keycode == KEY_F3 and event.pressed and not event.echo:
		if _debug and _debug.is_visible_in_tree():
			_settings(false)
		else:
			_show_debug()


func debug_command(action: String, value: String) -> void:
	if _save_warning.visible or not OS.is_debug_build():
		return
	_cancel()
	if action == "close":
		_settings(false)
		return
	if action == "exit":
		if session.original:
			state = session.original
			session.original = null
		_settings(false)
	else:
		if not session.original:
			session.original = state
			state = GameState.new()
			state.restore(session.original.snapshot())
		state = DebugPanel.apply_command(state, action, value)
	_bench.active = false
	_night.close()
	_flour.hide()
	_light_until = 0
	_intro = FirstShift.new()
	_inspecting = false
	_greeting_ms = 0
	_spoken_key = ""
	_journal.hide()
	_knock.visible = state.answering
	_shift.hide()
	house.clear_reply()
	house.hide()
	refresh()
	if _debug:
		_debug.refresh(state, session.original != null)


func _setup_mail() -> void:
	$Game/Header.add_child(_mail)
	_mail.confirmed.connect(_open_journal)
	_journal.set_rewire(state, options.rewire)
	game.add_child(_journal)
	_journal.closed.connect(_close_journal)
	_journal.read_letter.connect(_read_letter)
	_journal.case_changed.connect(_night_changed.bind(true))
	$Game/Scene.add_child(_notice)
	if session.saves and not session.blocked:
		_notice.announce(session.saves.offline_gain)


func _show_page(page: Control) -> void:
	for item: Node in game.get_children():
		if item != $Game/Header and item is Control:
			item.visible = item == page


func _open_journal() -> void:
	_cancel()
	_return_house = house.visible
	_return_shift = _shift.visible
	_show_page(_journal)
	_journal.open_book(state, _mail.target, options.reduced)
	refresh()


func _close_journal() -> void:
	_journal.hide()
	house.visible = _return_house
	_shift.visible = _return_shift
	_knock.visible = state.answering
	refresh()


func _read_letter(room: String) -> void:
	if room == "kitchen" and state.letter:
		state.letter_read = true
	elif room == "workshop" and state.radio_letter:
		state.radio_letter_read = true
	else:
		return
	session.save(state, _now())
