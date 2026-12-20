extends Node

const MAIN := preload("res://main/main.tscn")

@export var use_word := false
var _was_muted := false
var _locale := ""


func _ready() -> void:
	_locale = TranslationServer.get_locale()
	_was_muted = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var game := MAIN.instantiate() as Main
	game.profile = ""
	add_child(game)
	start(game, use_word, Preferences.resolve(game.options.language, OS.get_locale_language()))


func _exit_tree() -> void:
	AudioServer.set_bus_mute(0, _was_muted)
	TranslationServer.set_locale(_locale)


static func start(game: Main, variant_b: bool, language: String) -> void:
	assert(game.profile.is_empty())
	game.cancel_input()
	if game._journal.visible:
		game._close_journal()
	var draft := GameState.new()
	draft.stage = GameState.AUTOMATED
	draft.solved = true
	draft.workshop_unlocked = true
	draft.radio_solved = true
	for i in 3:
		draft.tea.reveal()
		draft.tea.submit()
	draft.open_room(draft.tea.destination)
	draft.doors.add(0, "photo")
	var state := GameState.new()
	if not state.restore(draft.snapshot()):
		push_error("Cannot restore the two-call draft")
		return
	game.state = state
	game.options.large = true
	game.options.reduced = true
	game._journal.call_marker_key = "shop.now" if variant_b else ""
	game.set_language(language)
	game.enter(state.room)
	game._open_journal()
	game._journal._open_bells()
