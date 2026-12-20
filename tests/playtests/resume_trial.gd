extends Node

const MAIN := preload("res://main/main.tscn")

@export var show_pair_count := false
@export var kitchen := false
var _was_muted := false


func _ready() -> void:
	_was_muted = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var game := MAIN.instantiate() as Main
	game.profile = ""
	add_child(game)
	var language := Preferences.resolve(game.options.language, OS.get_locale_language())
	start(game, show_pair_count, language, kitchen or "kitchen" in OS.get_cmdline_user_args())


func _exit_tree() -> void:
	AudioServer.set_bus_mute(0, _was_muted)


static func start(game: Main, variant_b: bool, language: String, at_table := false) -> void:
	assert(game.profile.is_empty())
	game.cancel_input()
	if game._journal.visible:
		game._close_journal()
	var saved := GameState.new()
	saved.stage = GameState.AUTOMATED
	saved.answering = true
	if at_table:
		saved.nina.choose("knock")
	else:
		saved.solved = true
		saved.workshop_unlocked = true
		saved.assign_echo("kitchen")
		saved.open_room("workshop")
		saved.advance(saved.balance.letter_delay_ms - 1000)
		saved.semyon.choose("knock")

	var state := GameState.new()
	if not state.restore(saved.snapshot()):
		push_error("Cannot restore the trial draft")
		return
	game.state = state
	game.options.large = true
	game.options.reduced = true
	game._knock.show_pair_count = variant_b
	game.set_language(language)
	game.enter(state.room)
	game.answer(true)
	if not at_table:
		# The final second of Nina's shift passes while the player is away.
		game.advance(1000, false)
		game._open_journal()
