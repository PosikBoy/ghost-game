class_name GameState
extends Resource

signal manual_earned(amount: float)

const SAVE_VERSION := 3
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
@export var echo: String = ""
@export var spoon: bool = false
@export var bulb: bool = false
@export var workshop_unlocked: bool = false
@export var radio_solved: bool = false
@export var radio: bool = false
@export var radio_ms: int = 0
@export var radio_letter: bool = false
@export var letter: bool = false
@export var elapsed_ms: int = 0
@export var echo_ms: int = 0

var nina := KnockRules.new(preload("res://rooms/kitchen/connection_check.tres"))
var semyon := KnockRules.new(preload("res://rooms/workshop/wake_radio.tres"))
var _extra_fields: Dictionary = {}
var _units: int = 0
var _held: bool = false
var _cooldown_ms: int = 0


func press() -> bool:
	if _held or (room != "kitchen" and not (room == "workshop" and workshop_unlocked)):
		return false
	_held = true
	_cooldown_ms = balance.impulse_interval_ms
	_credit_impulses(1)
	return true


func release() -> void:
	_held = false
	_cooldown_ms = 0


func advance(ms: int) -> void:
	if ms <= 0:
		return
	elapsed_ms += ms
	_units += _rate() * ms
	if echo == "kitchen" and not letter:
		echo_ms = mini(echo_ms + ms, balance.letter_delay_ms)
		letter = echo_ms == balance.letter_delay_ms
	elif echo == "workshop" and not radio_letter:
		radio_ms = mini(radio_ms + ms, balance.letter_delay_ms)
		radio_letter = radio_ms == balance.letter_delay_ms
	# Pay for [start, end). At exactly six seconds release still leaves 12 impulses.
	if not _held:
		return
	_cooldown_ms -= ms
	if _cooldown_ms < 0:
		var count := ceili(float(-_cooldown_ms) / balance.impulse_interval_ms)
		_cooldown_ms += count * balance.impulse_interval_ms
		_credit_impulses(count)


func submit() -> bool:
	if room == "workshop" and workshop_unlocked and semyon.submit():
		radio_solved = true
		return true
	if room == "kitchen" and stage == AUTOMATED and nina.submit():
		solved = true
		return true
	return false


func assign_echo(id: String) -> bool:
	if id == echo or id not in ["", "kitchen", "workshop"]:
		return false
	if (id == "kitchen" and not solved) or (id == "workshop" and not radio_solved):
		return false
	echo = id
	return true


func kitchen_base() -> int:
	if stage != AUTOMATED:
		return 0
	var base := balance.lamp_per_second
	if spoon:
		base += balance.spoon_per_second
	if bulb:
		base += balance.bulb_per_second
	return base


func wait_seconds(cost: int) -> int:
	var missing := cost * Economy.UNITS_PER_POINT - _units
	if missing <= 0:
		return 0
	var rate := _rate()
	return ceili(float(missing) / (rate * 1000)) if rate > 0 else -1


func buy(id: String) -> bool:
	if stage != AUTOMATED or (id in ["workshop", "radio"] and not solved):
		return false
	match id:
		"spoon":
			if room == "kitchen" and not spoon and _spend(balance.spoon_cost):
				spoon = true
				return true
		"bulb":
			if room == "kitchen" and not bulb and _spend(balance.bulb_cost):
				bulb = true
				return true
		"workshop":
			if not workshop_unlocked and _spend(balance.workshop_cost):
				workshop_unlocked = true
				return true
		"radio":
			if (
				room == "workshop"
				and workshop_unlocked
				and not radio
				and _spend(balance.radio_cost)
			):
				radio = true
				return true
	return false


func buy_lamp() -> bool:
	if stage == AUTOMATED or room != "kitchen" or not _spend(lamp_cost()):
		return false
	stage = AUTOMATED
	return true


func lamp_cost() -> int:
	return balance.lamp_cost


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
	return _known_fields().merged(_extra_fields.duplicate(true))


func _known_fields() -> Dictionary:
	return {
		"version": SAVE_VERSION,
		"fear": fear,
		"stage": stage,
		"room": room,
		"solved": solved,
		"echo": echo,
		"spoon": spoon,
		"bulb": bulb,
		"workshop_unlocked": workshop_unlocked,
		"radio_solved": radio_solved,
		"radio": radio,
		"radio_ms": radio_ms,
		"radio_letter": radio_letter,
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
	echo = data.get("echo", "kitchen" if solved else "")
	spoon = data.get("spoon", false)
	bulb = data.get("bulb", false)
	workshop_unlocked = data["workshop_unlocked"]
	radio_solved = data.get("radio_solved", false)
	radio = data.get("radio", false)
	radio_ms = int(data.get("radio_ms", 0))
	radio_letter = data.get("radio_letter", false)
	letter = data["letter"]
	elapsed_ms = int(data["elapsed_ms"])
	echo_ms = mini(int(data["echo_ms"]), balance.letter_delay_ms)
	_cooldown_ms = mini(int(data["cooldown_ms"]), balance.impulse_interval_ms)
	# Retain optional fields from other builds. SaveGame owns the timestamp.
	_extra_fields = data.duplicate(true)
	_extra_fields.erase("saved_at_ms")
	for key in _known_fields():
		_extra_fields.erase(key)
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
	for key in ["spoon", "bulb"]:
		# Only the earliest kitchen saves predate both upgrades.
		if (
			(data["version"] != 1 and not data.has(key))
			or typeof(data.get(key, false)) != TYPE_BOOL
			or (data.get(key, false) and data["stage"] != AUTOMATED)
		):
			return false
	return (
		int(data["version"]) in [1, 2, SAVE_VERSION]
		and data["stage"] <= AUTOMATED
		and _valid_workshop(data)
		and data.get("echo", "") in ["", "kitchen", "workshop"]
		and (data.get("echo", "") == "" or data["solved"])
		and data.get("room") in ["kitchen", "workshop"]
		and (data["room"] == "kitchen" or data["workshop_unlocked"])
		and (not data["workshop_unlocked"] or data["solved"])
		and (not data["solved"] or data["stage"] == AUTOMATED)
		and (data["solved"] or (not data["letter"] and data["echo_ms"] == 0))
	)


func _valid_workshop(data: Dictionary) -> bool:
	for key in ["radio_solved", "radio", "radio_letter"]:
		if typeof(data.get(key, false)) != TYPE_BOOL:
			return false
	var progress: Variant = data.get("radio_ms", 0)
	if typeof(progress) not in [TYPE_FLOAT, TYPE_INT] or not is_finite(progress):
		return false
	if progress < 0 or progress > balance.letter_delay_ms or int(progress) != progress:
		return false
	var connected: bool = data.get("radio_solved", false)
	return (
		(data["workshop_unlocked"] or not (connected or data.get("radio", false)))
		and (connected or (data.get("echo", "") != "workshop" and progress == 0))
		and data.get("radio_letter", false) == (progress == balance.letter_delay_ms)
	)


func _spend(cost: int) -> bool:
	var price := cost * Economy.UNITS_PER_POINT
	if price <= 0 or _units < price:
		return false
	_units -= price
	return true


func _rate() -> int:
	var kitchen := Economy.income_units_per_ms(kitchen_base(), echo == "kitchen")
	var workshop := Economy.income_units_per_ms(
		balance.radio_per_second if radio else 0, echo == "workshop"
	)
	return kitchen + workshop


func _credit_impulses(count: int) -> void:
	var earned := count * Economy.impulse_units(_rate())
	_units += earned
	if stage < 2:
		stage = mini(stage + count, 2)
	manual_earned.emit(float(earned) / Economy.UNITS_PER_POINT)
