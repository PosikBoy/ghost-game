extends Node

const MAIN := preload("res://main/main.tscn")
const RouteCard := preload("res://tests/playtests/radio_route_card.gd")

@export var compare_radio := false
var _was_muted := false


func _ready() -> void:
	_was_muted = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var game := MAIN.instantiate() as Main
	game.profile = ""
	add_child(game)
	var language := Preferences.resolve(game.options.language, OS.get_locale_language())
	start(game, compare_radio, language)


func _exit_tree() -> void:
	AudioServer.set_bus_mute(0, _was_muted)


static func start(game: Main, variant_b: bool, language: String) -> void:
	assert(game.profile.is_empty())
	game.cancel_input()
	var state := GameState.new()
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.spoon = true
	state.fear = 90
	state.elapsed_ms = 60000
	game.state = state
	game.options.large = true
	game.options.reduced = true
	game.set_language(language)
	game.enter("kitchen")
	var card := game._shift.find_child("RadioRouteCard", true, false) as RouteCard
	if not card:
		card = RouteCard.new()
		card.setup(game._shift)
	card.compare_radio = variant_b
	game.shift(true, true)
