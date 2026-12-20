extends Node

const MAIN := preload("res://main/main.tscn")

@export var show_saved := false
@export_enum("workshop", "kitchen") var first_room := "workshop"
var _was_muted := false
var _locale := ""


func _ready() -> void:
	_locale = TranslationServer.get_locale()
	_was_muted = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var game := MAIN.instantiate() as Main
	game.profile = ""
	add_child(game)
	var language := Preferences.resolve(game.options.language, OS.get_locale_language())
	var room := "kitchen" if "kitchen" in OS.get_cmdline_user_args() else first_room
	start(game, show_saved, language, room)


func _exit_tree() -> void:
	AudioServer.set_bus_mute(0, _was_muted)
	TranslationServer.set_locale(_locale)


static func start(game: Main, variant_b: bool, language: String, destination: String) -> void:
	assert(game.profile.is_empty())
	game.cancel_input()
	if game._journal.visible:
		game._close_journal()
	var state := GameState.new()
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.workshop_unlocked = true
	state.radio_solved = true
	state.fear = 360
	state.tea.begin_call()
	for i in 2:
		state.tea.reveal()
		state.tea.submit()
	if destination == "workshop":
		state.tea.choose("relay")
	else:
		state.tea.choose("photo")
		state.tea.choose("spoon")
	if not state.tea.submit() or state.tea.destination != destination:
		push_error("Cannot prepare the first tea meeting")
		return
	game.state = state
	game.options.large = true
	game.options.reduced = true
	game._journal.show_saved_tea = variant_b
	game.set_language(language)
	game.enter(destination)
