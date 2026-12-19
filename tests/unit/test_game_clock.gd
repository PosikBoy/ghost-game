extends RefCounted


func test_fixed_framerate_does_not_lose_milliseconds(_tree: SceneTree) -> bool:
	for fps in [30, 60, 120]:
		var clock := GameClock.new()
		var state := GameState.new()
		state.press()
		for frame in range(6 * fps):
			state.advance(clock.tick(1.0 / fps))
		state.release()
		if state.elapsed_ms != 6000 or state.fear != 12.0:
			return false
	return true


func test_offline_credit_is_claimed_only_once(_tree: SceneTree) -> bool:
	var clock := GameClock.new()
	var state := GameState.new()
	state.add_fear(12)
	state.buy_lamp()
	clock.pause(1000)
	clock.pause(1500)
	state.advance(clock.tick(4.0))
	state.advance(clock.resume(901000))
	state.advance(clock.resume(901000))
	return state.fear == 900.0 and clock.tick(0.5) == 500


func test_negative_time_and_offline_limit(_tree: SceneTree) -> bool:
	var clock := GameClock.new()
	for interval in [-1000, 0, 120000, 900000, 28800000, 36000000]:
		clock = GameClock.new()
		clock.pause(10000)
		if clock.resume(10000 + interval) != clampi(interval, 0, 28800000):
			return false
	return clock.tick(-1.0) == 0


func test_pause_is_explicit_and_never_credits_manual_income(_tree: SceneTree) -> bool:
	var clock := GameClock.new()
	var state := GameState.new()
	state.press()
	state.release()
	clock.pause(0)
	state.advance(clock.resume(36000000))
	return state.elapsed_ms == 28800000 and state.fear == 1.0


func test_repeat_interval_after_clock_rollback(_tree: SceneTree) -> bool:
	var clock := GameClock.new()
	clock.pause(1000)
	if clock.resume(2000) != 1000:
		return false
	clock.pause(1000)
	if clock.resume(2000) != 0:
		return false
	clock.pause(3000)
	if clock.resume(1500) != 0:
		return false
	clock.pause(1500)
	return clock.resume(3500) == 500
