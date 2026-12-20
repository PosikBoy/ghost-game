class_name GameState
extends Resource

const SAVE_VERSION := 1
const AUTOMATED := 3

@export var balance: EconomyBalance = preload("res://features/economy/balance.tres")
@export var fear: float:
	get:
		return float(_units) / Economy.UNITS_PER_POINT
	set(value):
		_units = roundi(maxf(value, 0.0) * Economy.UNITS_PER_POINT)

@export_range(0, 3) var stage: int = 0
@export_enum("kitchen", "workshop") var room: String = "kitchen"
@export var solved: bool = false
@export var workshop_unlocked: bool = false
@export var letter: bool = false
@export var elapsed_ms: int = 0
@export var echo_ms: int = 0

var _units: int = 0
var _held: bool = false
var _cooldown_ms: int = 0


func press() -> bool:
	if room != "kitchen" or _held:
		return false
	_held = true
	_credit_impulses(1)
	_cooldown_ms = balance.impulse_interval_ms
	return true


func release() -> void:
	_held = false


## Returns the number of manual pulses credited during this interval.
func advance(ms: int) -> int:
	if ms <= 0:
		return 0
	elapsed_ms += ms
	_units += _rate() * ms
	if solved and not letter:
		echo_ms = mini(echo_ms + ms, balance.letter_delay_ms)
		letter = echo_ms == balance.letter_delay_ms
	# Pay for [start, end). At exactly six seconds release still leaves 12 impulses.
	var count := 0
	_cooldown_ms -= ms
	if _held and _cooldown_ms < 0:
		count = ceili(float(-_cooldown_ms) / balance.impulse_interval_ms)
		_credit_impulses(count)
		_cooldown_ms += count * balance.impulse_interval_ms
	_cooldown_ms = maxi(0, _cooldown_ms)
	return count


func buy_lamp() -> bool:
	var price := lamp_cost() * Economy.UNITS_PER_POINT
	if stage == AUTOMATED or _units < price or room != "kitchen":
		return false
	_units -= price
	stage = AUTOMATED
	return true


func lamp_cost() -> int:
	return balance.lamp_cost


func impulse() -> float:
	return float(Economy.impulse_units(_rate())) / Economy.UNITS_PER_POINT


func income() -> float:
	return _rate() * 1000.0 / Economy.UNITS_PER_POINT


func add_fear(amount: int) -> void:
	if amount > 0:
		_units += amount * Economy.UNITS_PER_POINT


func open_room(id: String) -> bool:
	if id != "kitchen" and not (id == "workshop" and workshop_unlocked):
		return false
	release()
	room = id
	return true


func snapshot() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"fear": fear,
		"stage": stage,
		"room": room,
		"solved": solved,
		"workshop_unlocked": workshop_unlocked,
		"letter": letter,
		"elapsed_ms": elapsed_ms,
		"echo_ms": echo_ms,
		"cooldown_ms": _cooldown_ms,
	}


func restore(data: Dictionary) -> bool:
	if not _valid_snapshot(data):
		return false
	release()
	fear = data["fear"]
	stage = int(data["stage"])
	room = data["room"]
	solved = data["solved"]
	workshop_unlocked = data["workshop_unlocked"]
	letter = data["letter"]
	elapsed_ms = int(data["elapsed_ms"])
	echo_ms = mini(int(data["echo_ms"]), balance.letter_delay_ms)
	_cooldown_ms = mini(int(data["cooldown_ms"]), balance.impulse_interval_ms)
	return true


func _valid_snapshot(data: Dictionary) -> bool:
	for key in ["version", "stage", "elapsed_ms", "echo_ms", "cooldown_ms", "fear"]:
		var value: Variant = data.get(key)
		if typeof(value) not in [TYPE_FLOAT, TYPE_INT]:
			return false
		if not is_finite(value) or value < 0 or value > 1e14:
			return false
		if key != "fear" and int(value) != value:
			return false
	for key in ["solved", "letter", "workshop_unlocked"]:
		if typeof(data.get(key)) != TYPE_BOOL:
			return false
	return (
		data["version"] == SAVE_VERSION
		and data["stage"] <= AUTOMATED
		and data.get("room") in ["kitchen", "workshop"]
		and (data["room"] == "kitchen" or data["workshop_unlocked"])
		and (not data["workshop_unlocked"] or data["solved"])
		and (not data["solved"] or data["stage"] == AUTOMATED)
		and (data["solved"] or (not data["letter"] and data["echo_ms"] == 0))
	)


func _rate() -> int:
	return Economy.income_units_per_ms(balance, stage == AUTOMATED, solved)


func _credit_impulses(count: int) -> void:
	_units += count * Economy.impulse_units(_rate())
	if stage < 2:
		stage = mini(stage + count, 2)
