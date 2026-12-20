extends Node

const MAIN := preload("res://main/main.tscn")
const GRAY := preload("res://tests/playtests/fitted_gray.gdshader")

@export var use_word := false
@export var before_break := false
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
	start(game, use_word, language, before_break or "before" in OS.get_cmdline_user_args())


func _exit_tree() -> void:
	AudioServer.set_bus_mute(0, _was_muted)
	TranslationServer.set_locale(_locale)


static func start(game: Main, variant_b: bool, language: String, before := false) -> void:
	assert(game.profile.is_empty())
	game.cancel_input()
	var draft := GameState.new()
	draft.stage = GameState.AUTOMATED
	draft.solved = true
	draft.workshop_unlocked = true
	draft.radio_solved = true
	draft.hand.build("whisk", SpareHand.LIMIT)
	if not before:
		draft.hand.selected = "tongs"
		draft.hand.build("tongs", SpareHand.LIMIT)
		draft.open_room("workshop")
	var state := GameState.new()
	if not state.restore(draft.snapshot()):
		push_error("Cannot restore the attachment trial")
		return
	game.state = state
	game.options.hand = true
	game.options.large = true
	game.options.reduced = true
	game._bench.use_word = variant_b
	game.set_language(language)
	game.enter(state.room, before)
	if not before:
		game._bench._open()
	if not game.has_node("Grayscale"):
		_apply_grayscale(game)


static func _apply_grayscale(game: Main) -> void:
	var layer := CanvasLayer.new()
	layer.name = "Grayscale"
	game.add_child(layer)
	var overlay := ColorRect.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var material := ShaderMaterial.new()
	material.shader = GRAY
	overlay.material = material
	layer.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
