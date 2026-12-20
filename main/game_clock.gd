class_name GameClock
extends RefCounted

const OFFLINE_LIMIT_MS := 8 * 60 * 60 * 1000

var paused_at_ms: int = -1
var credited_through_ms: int = 0
var _fraction_ms: float = 0.0


func tick(delta: float) -> int:
	if paused_at_ms >= 0 or delta <= 0.0 or not is_finite(delta):
		return 0
	_fraction_ms += delta * 1000.0
	var ms := floori(_fraction_ms + 1e-9)
	_fraction_ms = maxf(0.0, _fraction_ms - ms)
	return ms


func pause(unix_ms: int) -> void:
	if paused_at_ms < 0 and unix_ms >= 0:
		paused_at_ms = maxi(unix_ms, credited_through_ms)


func resume(unix_ms: int) -> int:
	if paused_at_ms < 0:
		return 0
	var interval := clampi(unix_ms - paused_at_ms, 0, OFFLINE_LIMIT_MS)
	credited_through_ms = maxi(unix_ms, paused_at_ms)
	paused_at_ms = -1
	return interval
