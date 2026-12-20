extends Node

const MAIN := preload("res://main/main.tscn")

@export_enum("ru", "en") var language := "ru"
@export_enum("A", "B") var variant := "A"
@export var from_start := false

var _was_muted := false


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() >= 2 and args[0] in ["ru", "en"] and args[1] in ["A", "B"]:
		language = args[0]
		variant = args[1]
		from_start = "start" in args
	_was_muted = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	var game := MAIN.instantiate() as Main
	game.profile = ""
	if not from_start:
		game.state.stage = GameState.AUTOMATED
		game.state.solved = true
		game.state.advance(120000)
	add_child(game)
	game.options.large = true
	game.options.reduced = true
	game.house.keep_reply_on_door = variant == "B"
	game.set_language(language)


func _exit_tree() -> void:
	AudioServer.set_bus_mute(0, _was_muted)
