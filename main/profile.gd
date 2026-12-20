class_name Profile
extends RefCounted

signal status_changed

enum Status { READY, NEWER, LOAD_FAILED, TEMPORARY, RESTORED, WRITE_FAILED, UNSAVED }

var clock := GameClock.new()
var saves: SaveGame
var status := Status.READY:
	set(value):
		if status != value:
			status = value
			status_changed.emit()

var blocked: bool:
	get:
		return status in [Status.NEWER, Status.LOAD_FAILED]

var original: GameState
var _unsaved := 0
var _notice_ms := 0


func start(path: String, state: GameState, now: int) -> void:
	if path.is_empty():
		return
	saves = SaveGame.new(path)
	_load(state, now)


func _load(state: GameState, now: int) -> void:
	if not saves.load_into(state, now):
		status = Status.NEWER if saves.requires_update else Status.LOAD_FAILED
		return
	clock.credited_through_ms = saves.saved_at_ms
	_notice_ms = 4000 if saves.recovered else 0
	status = Status.RESTORED if saves.recovered else Status.READY


func play_without_saving() -> void:
	if blocked:
		status = Status.TEMPORARY


func retry(state: GameState, now: int) -> void:
	if blocked:
		_load(state, now)
	elif status == Status.WRITE_FAILED:
		save(state, now)


func dismiss_write_warning() -> void:
	if status == Status.WRITE_FAILED:
		status = Status.UNSAVED


func save(state: GameState, now: int) -> void:
	if saves == null or blocked or status == Status.TEMPORARY:
		return
	_unsaved = 0
	# While paused, the snapshot still represents the start of the absence.
	var timestamp := clock.paused_at_ms if clock.paused_at_ms >= 0 else now
	if not saves.save(original if original else state, timestamp):
		if status != Status.UNSAVED:
			status = Status.WRITE_FAILED
		return
	clock.credited_through_ms = maxi(clock.credited_through_ms, saves.saved_at_ms)
	if status in [Status.WRITE_FAILED, Status.UNSAVED]:
		status = Status.READY


func advance(state: GameState, ms: int, now: int) -> void:
	if original:
		original.advance(ms)
	if status == Status.RESTORED:
		_notice_ms -= ms
		if _notice_ms <= 0:
			status = Status.READY
	if saves == null or blocked or status == Status.TEMPORARY:
		return
	_unsaved += ms
	if _unsaved >= 10000:
		save(state, now)
