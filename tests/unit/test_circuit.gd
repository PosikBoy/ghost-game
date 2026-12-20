extends RefCounted


func test_table_uses_the_same_impulses_and_unmodified_base(_tree: SceneTree) -> bool:
	var expected := {0: [177, 165], 10: [218.25, 215.25], 20: [259.5, 265.5]}
	for count: int in expected:
		var auto := CircuitModel.sample(CircuitModel.AUTO, count)
		var hand := CircuitModel.sample(CircuitModel.HAND, count)
		print("R13 10s taps=", count, " Auto=", auto, " Hands-on=", hand)
		if auto != expected[count][0] or hand != expected[count][1]:
			return false
	return true


func test_bonus_lockout_and_second_reel_do_not_reprice_previous_time(_tree: SceneTree) -> bool:
	var demo := CircuitModel.new()
	demo.mode = CircuitModel.HAND
	for time in [0, 150, 300, 450]:
		demo.advance(time - demo.elapsed_ms)
		var gain := demo.impulse()
		print("R13 t=", time, "ms impulse=", gain, " total=", demo.units / 10000.0)
		if gain != (5.025 if time == 0 else 4.125):
			return false
	if demo.units != 248250 or demo.bonus_ready_ms != 500:
		return false
	demo.advance(50)
	if demo.impulse() != 5.025:
		return false
	demo.units = 1439 * CircuitModel.UNITS
	if demo.buy():
		return false
	demo.advance(1000)
	if not demo.buy() or demo.units != 155000 or demo.buy():
		return false
	demo.advance(1000)
	return (
		demo.kitchen() == 7
		and demo.workshop() == 10
		and demo.weakest() == 7
		and demo.rate() == 20.5
		and demo.rate(CircuitModel.AUTO) == 21.9
		and demo.units == 360000
		and demo.impulse() == 6.175
	)


func test_contact_is_absent_until_both_reels_are_present(_tree: SceneTree) -> bool:
	var demo := CircuitModel.new()
	demo.setup = CircuitModel.Setup.SINGLE
	demo.units = 360 * CircuitModel.UNITS
	return (
		not demo.paired()
		and not demo.request("hand")
		and demo.bonus() == 0
		and demo.rate(CircuitModel.AUTO) == 14.5
		and demo.buy()
		and demo.units == 0
		and demo.paired()
		and demo.rate() == 16.5
		and demo.request("auto")
	)


func test_cancel_replace_restore_and_input_on_the_boundary(_tree: SceneTree) -> bool:
	var demo := CircuitModel.new()
	demo.mode = CircuitModel.AUTO
	demo.advance(2900)
	demo.request(CircuitModel.HAND)
	demo.cancel()
	if not demo.pending.is_empty() or demo.mode != CircuitModel.AUTO:
		return false
	demo.request(CircuitModel.OFF)
	demo.request(CircuitModel.HAND)
	var copy := CircuitModel.new()
	if not copy.restore(JSON.parse_string(JSON.stringify(demo.snapshot()))):
		return false
	copy.advance(99)
	if copy.mode != CircuitModel.AUTO or copy.remaining_ms() != 1 or copy.impulse() != 4.125:
		return false
	copy.advance(1)
	print("R13 t=3000ms mode=", copy.mode, " pre-tap=", copy.units / 10000.0)
	if copy.mode != CircuitModel.HAND or copy.units != 572250 or copy.impulse() != 5.025:
		return false
	copy.request(CircuitModel.OFF)
	copy.advance(3300)
	return copy.mode == CircuitModel.OFF and copy.rate() == 16.5 and copy.units == 1167000


func test_absence_crosses_one_switch_and_caps_only_once(_tree: SceneTree) -> bool:
	var demo := CircuitModel.new()
	demo.setup = CircuitModel.Setup.MAXIMUM
	demo.mode = CircuitModel.AUTO
	demo.saved_at = 100
	var now := 100 + 10 * 3600000
	var credit := demo.resume(now)
	print("R13 away=10h rate=", demo.rate(), " paid=", credit)
	if demo.rate() != 179.7 or credit != 5175360 or demo.resume(now) != 0:
		return false
	var copy := CircuitModel.new()
	if not copy.restore(demo.snapshot()) or copy.resume(now) != 0:
		return false
	copy.advance(2900)
	copy.request(CircuitModel.HAND)
	return copy.resume(now + 1100) == 184.47 and copy.mode == CircuitModel.HAND


func test_bad_snapshot_leaves_progress_intact(_tree: SceneTree) -> bool:
	var demo := CircuitModel.new()
	demo.request(CircuitModel.AUTO)
	demo.advance(2900)
	var original := demo.snapshot()
	for bad in [{"mode": "bad"}, {"elapsed": -1}, {"setup": 0}, {"units": 1.5}, {"bonus": 3401}]:
		var data := original.merged(bad, true)
		if demo.restore(data) or demo.snapshot() != original:
			return false
	return not demo.restore(null) and not demo.restore({})
