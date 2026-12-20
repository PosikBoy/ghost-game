extends RefCounted

const PRICES := [360, 1440, 4800, 14400, 36000]
const BONUSES := [0, 2, 6, 14, 30, 62]
const KITCHEN := "kitchen"
const WORKSHOP := "workshop"
const ALTERNATING := "KMKMKMKMKM"
const KITCHEN_FIRST := "KKKKKMMMMM"


func _demo(automatic := true) -> GameState:
	var state := GameState.new()
	state.add_fear(228)
	state.buy_lamp()
	state.buy("spoon")
	state.buy("bulb")
	state.nina.reveal()
	state.submit()
	state.assign_echo(KITCHEN)
	state.buy(WORKSHOP)
	state.open_room(WORKSHOP)
	state.semyon.reveal()
	state.submit()
	if automatic:
		state.add_fear(160)
		state.buy("radio")
	return state


func test_both_channels_need_the_second_clue_and_radio_is_separate(_tree: SceneTree) -> bool:
	var state := _demo(false)
	state.radio_solved = false
	state.open_room(KITCHEN)
	state.add_fear(520)
	var before := state.snapshot()
	if state.buy_reel(KITCHEN, 0) or state.buy_reel(WORKSHOP, 0) or state.buy("radio"):
		return false
	if state.snapshot() != before or state.reel_forecast(KITCHEN) != 7.5:
		return false
	state.radio_solved = true
	if state.reel_forecast(WORKSHOP) != 11.5 or state.reels.price(KITCHEN) != 360:
		return false
	if state.buy_reel(WORKSHOP, 0) or not state.buy_reel(KITCHEN, 0):
		return false
	state.fear = 159
	if state.buy("radio") or state.fear != 159:
		return false
	state.fear = 160.5
	return (
		state.buy("radio")
		and not state.buy("radio")
		and state.fear == 0.5
		and state.income() == 14.5
		and state.reels.level(WORKSHOP) == 0
	)


func test_forecast_at_the_same_start_for_both_echo_addresses(_tree: SceneTree) -> bool:
	for address: String in [KITCHEN, WORKSHOP]:
		for channel: String in [KITCHEN, WORKSHOP]:
			var state := _demo()
			state.assign_echo(address)
			state.add_fear(360)
			var before := state.snapshot()
			var expected := 14.5 if channel == KITCHEN else 13.5
			if address == WORKSHOP:
				expected = 13.0 if channel == KITCHEN else 14.0
			if state.income() != (11.5 if address == KITCHEN else 11.0):
				return false
			if state.reel_forecast(channel) != expected or state.snapshot() != before:
				return false
			if not state.buy_reel(channel, 0) or state.fear != 0 or state.income() != expected:
				return false
	return true


func test_all_prices_short_exact_excess_and_stale_tap(_tree: SceneTree) -> bool:
	for channel: String in [KITCHEN, WORKSHOP]:
		for extra: float in [0.0, 0.5, 40000.0]:
			var state := _demo()
			for i in PRICES.size():
				if not _boundary(state, channel, i, extra):
					printerr("Incorrect reel purchase ", channel, " level=", i, " extra=", extra)
					return false
			if state.reels.price(channel) != 0 or state.reel_forecast(channel) != state.income():
				return false
			if state.buy_reel(channel, 5) or state.buy_reel("third", 0) or state.fear != extra:
				return false
	return true


func _boundary(state: GameState, channel: String, index: int, extra: float) -> bool:
	var price: int = PRICES[index]
	if state.reels.price(channel) != price or state.reels.level(channel) != index:
		return false
	state.fear = price - 1
	var before := state.snapshot()
	if state.buy_reel(channel, index) or state.snapshot() != before:
		return false
	state.fear = price + extra
	if state.buy_reel(channel, index + 1) or not state.buy_reel(channel, index):
		return false
	var after := state.snapshot()
	var expected: int = BONUSES[index + 1]
	var base := state.kitchen_base() if channel == KITCHEN else state.workshop_base()
	return (
		state.fear == extra
		and state.reels.level(channel) == index + 1
		and base == expected + (5 if channel == KITCHEN else 4)
		and not state.buy_reel(channel, index)
		and state.snapshot() == after
	)


func test_echo_transfer_at_ten_minutes_keeps_old_ticks_and_mail(_tree: SceneTree) -> bool:
	for move: bool in [false, true]:
		var state := _demo()
		state.assign_echo(WORKSHOP)
		state.advance(600000)
		if state.fear != 6600 or state.radio_ms != 600000:
			return false
		state.fear = 360
		if not state.buy_reel(WORKSHOP, 0) or state.fear != 0 or state.income() != 14:
			return false
		if move:
			state.assign_echo(KITCHEN)
		state.advance(300000)
		print(
			"R02 transfer t=900000ms echo=",
			state.echo,
			" rate=",
			state.income(),
			" fear=",
			state.fear,
			" workshop_ms=",
			state.radio_ms,
			" letter=",
			state.radio_letter
		)
		if state.fear != (4050 if move else 4200) or state.radio_letter == move:
			return false
		if state.radio_ms != (600000 if move else 900000):
			return false
		if move:
			state.assign_echo(WORKSHOP)
			state.advance(300000)
			if not state.radio_letter or state.echo_ms != 300000 or state.fear != 8250:
				return false
	return true


func test_ten_purchases_keep_fractional_change_and_old_rate(_tree: SceneTree) -> bool:
	var alternating := _route(ALTERNATING, false, true)
	var kitchen_first := _route(KITCHEN_FIRST, false, true)
	return alternating == 1710989 and kitchen_first == 1894589


func test_fastest_of_all_252_orders_with_free_echo_transfer(_tree: SceneTree) -> bool:
	var fastest := ""
	var best := 10000000
	var count := 0
	for mask in 1024:
		var order := ""
		for i in 10:
			order += "K" if mask & (1 << i) else "M"
		if order.count("K") != 5:
			continue
		count += 1
		var elapsed := _route(order, true, false)
		if elapsed < best:
			fastest = order
			best = elapsed
	print("R02 best of ", count, ": ", fastest, " ", best, "ms")
	return count == 252 and fastest == ALTERNATING and best == 1710989


func _route(order: String, move_echo: bool, log_steps: bool) -> int:
	var state := _demo()
	var paid := 0
	for step in order:
		if move_echo:
			state.assign_echo(
				KITCHEN if state.kitchen_base() >= state.workshop_base() else WORKSHOP
			)
		var room := KITCHEN if step == "K" else WORKSHOP
		var level := state.reels.level(room)
		var price: int = PRICES[level]
		var rate := state.income()
		var wait := ceili((price - state.fear) * 1000 / rate)
		state.advance(wait - 1)
		if state.fear >= price:
			return -1
		state.advance(1)
		var before := state.fear
		if not state.buy_reel(room, level) or not is_equal_approx(before - price, state.fear):
			return -1
		paid += price
		if log_steps:
			_log_purchase(state, order, step, level + 1, price, before, rate)
	if paid != 114000 or state.kitchen_base() != 67 or state.workshop_base() != 66:
		return -1
	return state.elapsed_ms


func _log_purchase(
	state: GameState,
	order: String,
	step: String,
	level: int,
	price: int,
	before: float,
	rate: float
) -> void:
	var prefix := "R02 %s t=%dms %s%d price=%d" % [order, state.elapsed_ms, step, level, price]
	var money := " fear=%s -> %s rate=%s -> %s" % [before, state.fear, rate, state.income()]
	var bases := " bases=%d/%d echo=%s" % [state.kitchen_base(), state.workshop_base(), state.echo]
	var next := " next=%d/%d" % [state.reels.price(KITCHEN), state.reels.price(WORKSHOP)]
	print(prefix, money, bases, next)


func _complete() -> GameState:
	var state := _demo()
	state.add_fear(114000)
	for channel: String in [KITCHEN, WORKSHOP]:
		for i in 5:
			state.buy_reel(channel, i)
	return state


func test_listening_and_manual_series_keep_fractions_after_maximum(_tree: SceneTree) -> bool:
	var state := _complete()
	if state.fear != 0 or state.income() != 166.5 or not state.reels.selected.is_empty():
		return false
	state.reels.selected = WORKSHOP
	if not state.press() or state.fear != 41.625:
		return false
	state.release()
	for i in 4:
		state.press()
		state.release()
	if state.fear != 208.125:
		return false
	state.advance(1000)
	return state.fear == 374.625 and state.reels.selected == WORKSHOP and state.income() == 166.5


func test_inconsistent_channels_cannot_partially_replace_state(_tree: SceneTree) -> bool:
	var state := _complete()
	state.reels.selected = KITCHEN
	var original := state.snapshot()
	for invalid in [
		{"reels": null},
		{"reels": {}},
		{"reels": {"kitchen": 6, "workshop": 0}},
		{"reels": {"kitchen": 1.5, "workshop": 0}},
		{"reels": {"kitchen": -1, "workshop": 0}},
		{"reels": {"kitchen": 0, "workshop": "4"}},
		{"reels": {"kitchen": 0, "workshop": 0, "selected": KITCHEN}},
		{"reels": {"kitchen": 1, "workshop": 2, "selected": "third"}},
		{"reels": {"kitchen": 1, "workshop": 2, "selected": 0}},
		{"radio_solved": false},
		{"radio": false}
	]:
		if state.restore(original.merged(invalid, true)) or state.snapshot() != original:
			printerr("Incorrect channel validation ", invalid)
			return false
	return true


func test_demo_copy_and_ten_hour_pause_credit_once(_tree: SceneTree) -> bool:
	var slot := "user://reels_%s_%s.json" % [OS.get_process_id(), Time.get_ticks_usec()]
	var demo := _demo()
	demo.advance(1000)
	var legacy := demo.snapshot()
	legacy.erase("reels")
	legacy["saved_at_ms"] = 1000
	var file := FileAccess.open(slot, FileAccess.WRITE)
	if not file:
		return false
	var written := file.store_string(JSON.stringify(legacy))
	file.close()
	var result := written and _migrate_and_return(SaveGame.new(slot), demo)
	for suffix in ["", ".bak", ".tmp", ".bak.tmp"]:
		if FileAccess.file_exists(slot + suffix):
			DirAccess.remove_absolute(slot + suffix)
	return result


func _migrate_and_return(save: SaveGame, demo: GameState) -> bool:
	var state := _complete()
	if not save.load_into(state, 1000) or state.snapshot() != demo.snapshot():
		return false
	# A long absence fully funds both channels but never orders them.
	if not save.load_into(state, 10001000) or state.fear != 115011.5:
		return false
	if state.reels.level(KITCHEN) != 0 or state.reels.level(WORKSHOP) != 0:
		return false
	for channel: String in [KITCHEN, WORKSHOP]:
		for i in 5:
			if not state.buy_reel(channel, i):
				return false
	return _return_at_maximum(save, state)


func _return_at_maximum(save: SaveGame, state: GameState) -> bool:
	state.reels.selected = WORKSHOP
	var before := state.snapshot()
	if not save.save(state, 10001000):
		return false
	var restored := GameState.new()
	if not save.load_into(restored, 10001000) or restored.snapshot() != before:
		return false
	if not save.load_into(restored, 46001000) or save.offline_gain != 4795200:
		return false
	var after := restored.snapshot()
	print(
		"R02 absence 10h rate=",
		restored.income(),
		" credited=",
		save.offline_gain,
		" fear=",
		restored.fear
	)
	return (
		restored.letter
		and not restored.radio_letter
		and restored.fear == 4796211.5
		and restored.reels.selected == WORKSHOP
		and restored.echo == KITCHEN
		and not restored.open_room("third")
		and not restored.buy("third")
		and save.load_into(restored, 46001000)
		and save.offline_gain == 0
		and restored.snapshot() == after
	)
