class_name Profile
extends RefCounted

var clock := GameClock.new()
var saves: SaveGame
var warning := ""
var original: GameState
var _unsaved := 0
var _writable := false


func start(path: String, state: GameState, now: int) -> void:
	if path.is_empty():
		return
	saves = SaveGame.new(path)
	_writable = saves.load_into(state, now)
	clock.credited_through_ms = saves.saved_at_ms
	if not _writable:
		warning = "game.save_problem"
	elif saves.recovered:
		warning = "game.restored"


func save(state: GameState, now: int) -> void:
	_unsaved = 0
	if _writable:
		if not saves.save(original if original else state, now):
			warning = "game.save_problem"
		clock.credited_through_ms = maxi(clock.credited_through_ms, saves.saved_at_ms)


func advance(state: GameState, ms: int, now: int) -> void:
	if original:
		original.advance(ms)
	_unsaved += ms
	if _unsaved >= 10000:
		save(state, now)
