extends Node

const MAIN := preload("res://main/main.tscn")
const Grayscale := preload("res://tests/playtests/fitted_trial.gd")

@export var variant_b := false
var prefix := "user://r67"
var fresh := false
var marks: Notes
var game: Main
var _locale := ""
var _muted := false


func _ready() -> void:
	_locale = TranslationServer.get_locale()
	_muted = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)
	game = MAIN.instantiate() as Main
	game.profile = prefix + ("_b" if variant_b else "_a")
	game.time_source = func() -> int: return 100000
	add_child(game)
	game.set_process(false)
	game.set_process_unhandled_key_input(false)
	Grayscale._apply_grayscale(game)
	if game.session.blocked:
		return
	var args := OS.get_cmdline_user_args()
	if fresh or "fresh" in args or game.state.album.found.is_empty():
		game.state = _initial_state()
		game._knock.set_open(false)
	game.options.large = true
	game.options.reduced = true
	game._settings_panel.find_child("ExtrasTab", true, false).get_parent().hide()
	for id in ["Large", "Reduced", "Debug"]:
		var item := game._settings_panel.find_child(id, true, false) as Button
		if item:
			item.hide()
	if not args.is_empty() and args[0] in ["ru", "en"]:
		game.set_language(args[0])
	_limit_to_trial()
	game.enter("kitchen")
	if game.state.album.installed().is_empty():
		game._open_journal()
		game._journal._open_album()
		_attach_notes()
		var editor := game._journal._activity as AlbumPanel
		editor._open_editor()
		editor._pick("cord")
		editor._pick("tea")


func _exit_tree() -> void:
	AudioServer.set_bus_mute(0, _muted)
	TranslationServer.set_locale(_locale)


func _initial_state() -> GameState:
	var initial := GameState.new()
	initial.stage = GameState.AUTOMATED
	initial.solved = true
	initial.workshop_unlocked = true
	initial.radio_solved = true
	for step in 3:
		initial.tea.reveal()
		initial.tea.submit()
	for id in ["cord", "tea"]:
		initial.album.inspect(id, initial.recording_scenes)
	return initial


func _limit_to_trial() -> void:
	var book := game._journal
	book._album.confirmed.connect(_attach_notes)
	# Keep the real reply controls, with no paid actions or extra cases.
	for item: Control in [
		book._bells,
		book._alarm,
		book._replay,
		book._board,
		game.game.get_node("Location"),
		game._upgrades,
		game._link,
		game._flash.get_parent(),
		game._inspect,
		game._night.entry
	]:
		item.hide()
		item.visibility_changed.connect(item.hide, CONNECT_DEFERRED)
	game._lamp.started.disconnect(game._press.bind(game._lamp))
	game._lamp.started.connect(_light)
	game._rail.started.disconnect(game._press.bind(game._rail))
	game._rail.confirmed.connect(game._contact.bind("knock"))


func _light() -> void:
	if game.state.answering:
		game._choose("light")


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel") or game._save_warning.visible:
		return
	if game._settings_open:
		game._settings(false)
	elif game._journal.visible:
		game._journal.index_page()
		game._close_journal()
	elif game.state.answering:
		game.answer(false)


func _attach_notes() -> void:
	var editor := game._journal._activity as AlbumPanel
	if not editor:
		return
	marks = Notes.new()
	editor._preview.add_child(marks)
	if variant_b:
		editor.listen.connect(marks.present)
		editor._swap.confirmed.connect(marks.clear)
		for choice in editor._choices.values():
			choice.confirmed.connect(marks.clear)


class Notes:
	extends Control

	var pair := PackedStringArray()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_preset(Control.PRESET_CENTER)
		offset_left = -108
		offset_right = 108
		offset_top = 24
		offset_bottom = 64
		hide()

	func clear() -> void:
		pair.clear()
		hide()

	func present(ids: PackedStringArray) -> void:
		if ids.size() != 2:
			clear()
			return
		pair = ids.duplicate()
		show()
		queue_redraw()

	func _draw() -> void:
		for i in pair.size():
			var center := 54 + 108 * i
			# Source pitches from AlbumAudio._cue, high notes nearer the top.
			var pitches := [1600, 640] if pair[i] == "cord" else [1180, 1355, 1530]
			for j in pitches.size():
				var x := center - 9 + 24 * j - 12 * (pitches.size() - 1)
				var y := 2 + roundi((1600 - pitches[j]) / 30.0)
				draw_rect(Rect2(x, y, 18, 6), Color.WHITE)
