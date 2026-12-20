extends RefCounted

var state := GameState.new()
var pending := false
var language := ""
var clock := GameClock.new()
var _can_schedule: bool


func _init(variant_b: bool) -> void:
	_can_schedule = variant_b
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.spoon = true
	state.bulb = true
	state.workshop_unlocked = true
	state.radio_solved = true
	state.radio = true
	state.echo_ms = 870000
	state.radio_ms = 880000
	state.elapsed_ms = state.echo_ms + state.radio_ms
	state.assign_echo("workshop")


func can_schedule() -> bool:
	return (
		_can_schedule and state.echo == "workshop" and not state.radio_letter and not state.letter
	)


func toggle() -> void:
	if can_schedule():
		pending = not pending


func sent_now() -> void:
	pending = false


func resume(now: int) -> void:
	var interval := clock.resume(now)
	if pending:
		# The delivery millisecond belongs to Semyon's shift.
		var spent := mini(interval, state.balance.letter_delay_ms - state.radio_ms)
		state.advance(spent)
		interval -= spent
		if state.radio_letter:
			state.assign_echo("kitchen")
			pending = false
	state.advance(interval)


func snapshot(now: int) -> Dictionary:
	return {
		"version": 1,
		"variant_b": _can_schedule,
		"pending": pending,
		"state": state.snapshot(),
		"language": language,
		"left_at":
		clock.paused_at_ms if clock.paused_at_ms >= 0 else maxi(now, clock.credited_through_ms),
	}


func restore(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != 1:
		return false
	var stamp: Variant = data.get("left_at")
	if (
		data.get("variant_b") != _can_schedule
		or data.get("language") not in ["ru", "en"]
		or not data.get("pending") is bool
		or not data.get("state") is Dictionary
		or typeof(stamp) not in [TYPE_FLOAT, TYPE_INT]
		or not is_finite(stamp)
		or stamp < 0
		or stamp > 1e14
		or int(stamp) != stamp
	):
		return false
	var restored := GameState.new()
	if (
		not restored.restore(data.state)
		or restored.room != "kitchen"
		or restored.kitchen_base() != 5
		or restored.workshop_base() != 4
		or restored.echo not in ["workshop", "kitchen"]
		or restored.echo_ms < 870000
		or restored.radio_ms < 880000
		or (
			data.pending
			and (
				not _can_schedule
				or restored.echo != "workshop"
				or restored.radio_letter
				or restored.letter
			)
		)
	):
		return false
	state = restored
	pending = data.pending
	language = data.language
	clock = GameClock.new()
	clock.pause(int(stamp))
	return true
