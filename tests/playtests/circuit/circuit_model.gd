class_name CircuitModel
extends RefCounted

enum Setup { SINGLE, PAIR, UPGRADED, MAXIMUM }
const OFF := "off"
const AUTO := "auto"
const HAND := "hand"
const MODES := [OFF, AUTO, HAND]
const PERIOD := 3000
const BONUS_DELAY := 500
const UNITS := 10000
const BALANCE: EconomyBalance = preload("res://features/economy/balance.tres")

var setup := Setup.PAIR
var mode := OFF
var pending := ""
var elapsed_ms := 0
var units := 0
var bonus_ready_ms := 0
var saved_at := 0


func kitchen() -> int:
	return 67 if setup == Setup.MAXIMUM else 7


func workshop() -> int:
	return [4, 6, 10, 66][setup]


func weakest() -> int:
	return mini(kitchen(), workshop())


func paired() -> bool:
	return setup != Setup.SINGLE


func price() -> int:
	return BALANCE.reel_costs[setup] if setup < Setup.UPGRADED else 0


func buy() -> bool:
	var cost := price() * UNITS
	if cost == 0 or units < cost:
		return false
	units -= cost
	setup = Setup.PAIR if setup == Setup.SINGLE else Setup.UPGRADED
	return true


func remaining_ms() -> int:
	return PERIOD - elapsed_ms % PERIOD


func request(next: String) -> bool:
	if not paired() or next not in MODES:
		return false
	pending = "" if next == mode else next
	return true


func cancel() -> void:
	pending = ""


# One tenth of a point per second equals one ledger unit per millisecond.
func _rate_units(position: String) -> int:
	var ordinary := kitchen() * 15 + workshop() * 10
	return ordinary + (2 * weakest() if position == AUTO and paired() else 0)


func rate(position := "") -> float:
	return _rate_units(mode if position.is_empty() else position) / 10.0


func bonus() -> float:
	return weakest() * 0.15 if paired() else 0.0


func base_impulse() -> float:
	return maxi(UNITS, _rate_units(OFF) * 250) / float(UNITS)


func impulse() -> float:
	var gain := maxi(UNITS, _rate_units(OFF) * 250)
	if mode == HAND and paired() and elapsed_ms >= bonus_ready_ms:
		gain += 1500 * weakest()
		bonus_ready_ms = elapsed_ms + BONUS_DELAY
	units += gain
	return gain / float(UNITS)


func advance(ms: int) -> void:
	if ms <= 0:
		return
	var before := remaining_ms()
	if not pending.is_empty() and ms >= before:
		units += before * _rate_units(mode)
		mode = pending
		pending = ""
		ms -= before
		elapsed_ms += before
	units += ms * _rate_units(mode)
	elapsed_ms += ms


func absence(ms: int) -> float:
	var start := units
	var paid := clampi(ms, 0, GameClock.OFFLINE_LIMIT_MS)
	advance(paid)
	# The recording stops paying after eight hours, but the reel clock keeps turning.
	elapsed_ms += maxi(0, ms - paid)
	return (units - start) / float(UNITS)


func resume(now_ms: int) -> float:
	if now_ms <= saved_at:
		return 0
	var gap := now_ms - saved_at if saved_at > 0 else 0
	saved_at = now_ms
	return absence(gap)


func snapshot() -> Dictionary:
	return {
		"setup": setup,
		"mode": mode,
		"pending": pending,
		"elapsed": elapsed_ms,
		"units": units,
		"bonus": bonus_ready_ms,
		"saved": saved_at
	}


func restore(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for key in ["setup", "elapsed", "units", "bonus", "saved"]:
		var value: Variant = data.get(key)
		if (
			typeof(value) not in [TYPE_INT, TYPE_FLOAT]
			or value < 0
			or value > 9e15
			or value != int(value)
		):
			return false
	var active: Variant = data.get("mode")
	var next: Variant = data.get("pending")
	if (
		data.setup > Setup.MAXIMUM
		or active not in MODES
		or (next != "" and next not in MODES)
		or next == active
		or (data.setup == Setup.SINGLE and (active != OFF or next != ""))
		or data.bonus > data.elapsed + BONUS_DELAY
	):
		return false
	setup = int(data.setup) as Setup
	mode = active
	pending = next
	elapsed_ms = int(data.elapsed)
	units = int(data.units)
	bonus_ready_ms = int(data.bonus)
	saved_at = int(data.saved)
	return true


static func sample(position: String, taps: int) -> float:
	var demo := CircuitModel.new()
	demo.mode = position
	for i in taps:
		demo.impulse()
		demo.advance(roundi(10000.0 / taps))
	if taps == 0:
		demo.advance(10000)
	return demo.units / float(UNITS)
