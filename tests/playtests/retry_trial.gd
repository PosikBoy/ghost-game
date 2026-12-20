extends Node

const MAIN := preload("res://main/main.tscn")

@export var keep_question := false
var _previous_mute := false
var _previous_locale := ""


func _ready() -> void:
	_previous_mute = AudioServer.is_bus_mute(0)
	_previous_locale = TranslationServer.get_locale()
	AudioServer.set_bus_mute(0, true)
	var game := MAIN.instantiate() as Main
	game.profile = ""
	add_child(game)
	start(game, keep_question, Preferences.resolve(game.options.language, OS.get_locale_language()))


func _exit_tree() -> void:
	AudioServer.set_bus_mute(0, _previous_mute)
	TranslationServer.set_locale(_previous_locale)


static func start(game: Main, variant_b: bool, language: String) -> void:
	assert(game.profile.is_empty())
	game.cancel_input()
	var state := GameState.new()
	state.stage = GameState.AUTOMATED
	state.solved = true
	state.workshop_unlocked = true
	state.semyon.choose("radio")
	state.semyon.choose("knock")
	game.state = state
	game.options.large = true
	game.options.reduced = true
	game.set_language(language)
	game.enter("workshop")
	game.answer(true)
	var question := game.line.get_node_or_null("../RetryQuestion") as Question
	if not question:
		question = Question.new()
		game.line.get_parent().add_child(question)
		question.setup(game)
	question.keep = variant_b
	question.present()


class Question:
	extends Label
	var keep := false
	var _game: Main

	func setup(game: Main) -> void:
		_game = game
		name = "RetryQuestion"
		autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_theme_color_override("font_color", game.line.get_theme_color("font_color"))
		game._knock.submitted.connect(present)
		game._knock.selected.connect(present.unbind(1))
		game._knock.changed.connect(present)
		game._receiver.confirmed.connect(present)
		game._pipe.started.connect(present)
		game._knock.visibility_changed.connect(present)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_TRANSLATION_CHANGED:
			text = tr("retry.question")

	func present() -> void:
		var answering := _game._knock.visible and _game.state.room == "workshop"
		# Reserve the same space before and after sending in both versions.
		get_parent().custom_minimum_size.y = 134 if answering else 0
		visible = answering and keep and _game.state.semyon.feedback == "radio.reverse"
		text = tr("retry.question")
