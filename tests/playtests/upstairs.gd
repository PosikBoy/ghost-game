extends Node

const FloorLink := preload("res://tests/playtests/floor_link.gd")
const MAIN := preload("res://main/main.tscn")

@export var floor_link := false


func _ready() -> void:
	var game := MAIN.instantiate() as Main
	game.profile = ""
	add_child(game)
	var args := OS.get_cmdline_user_args()
	var language := Preferences.resolve(game.options.language, OS.get_locale_language())
	start(game, floor_link, language)
	if "letter" in args:
		game.advance(game.state.balance.letter_delay_ms - game.state.echo_ms)


static func start(game: Main, variant_b: bool, language: String) -> void:
	assert(game.profile.is_empty())
	var state := GameState.new()
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.assign_echo("kitchen")
	state.advance(60000)
	game.state = state
	game.options.large = true
	game.options.reduced = true
	game.set_language(language)
	game.enter("kitchen")
	var link := game._shift.find_child("FloorLink", true, false) as FloorLink
	if variant_b and not link:
		link = FloorLink.new()
		link.setup(game)
	if link:
		link.enabled = variant_b
	game.shift(true)
