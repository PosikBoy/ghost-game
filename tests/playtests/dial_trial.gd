extends Node

const MAIN := preload("res://main/main.tscn")
const CYCLE_MS := 2000
const SAMPLE_MS := CYCLE_MS + 50

@export var show_palm := false
var game: Main
var palm := Control.new()
var sample_at := -1
var taps: Array[int] = []
var _until := 0
var _was_muted := false
var _locale := ""
var _playing_sample := false


func _ready() -> void:
	_was_muted = AudioServer.is_bus_mute(0)
	_locale = TranslationServer.get_locale()
	AudioServer.set_bus_mute(0, true)
	game = MAIN.instantiate() as Main
	game.profile = ""
	game.time_source = func() -> int: return 0
	add_child(game)
	game.set_process(false)
	game.options.large = true
	game.options.reduced = "reduced" in OS.get_cmdline_user_args()
	game.state.stage = GameState.AUTOMATED
	game.state.solved = true
	game.state.workshop_unlocked = true
	game.state.radio_solved = true
	game.state.radio = true
	game.set_language(Preferences.resolve(game.options.language, OS.get_locale_language()))
	game.enter("workshop")
	palm.mouse_filter = Control.MOUSE_FILTER_IGNORE
	palm.hide()
	game.workshop.add_child(palm)
	palm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	palm.draw.connect(_draw_palm)
	# Use the same positions in A and B. The usual badges cover the knob and Tune.
	for label: Label in [game._earnings.manual, game._earnings.passive]:
		label.item_rect_changed.connect(_place_badge.bind(label))
	game._flash.started.connect(_tuned)
	game._flash.visibility_changed.connect(_check_room)
	game.workshop.visibility_changed.connect(_check_room)


func _exit_tree() -> void:
	AudioServer.set_bus_mute(0, _was_muted)
	TranslationServer.set_locale(_locale)


func _process(delta: float) -> void:
	advance(game._clock.tick(delta))


func advance(ms: int) -> void:
	var remaining := SAMPLE_MS - game.state.elapsed_ms
	if remaining > 0 and ms >= remaining:
		game.advance(remaining)
		_play_sample()
		ms -= remaining
	game.advance(ms)
	if game.state.elapsed_ms >= _until:
		palm.hide()


func _check_room() -> void:
	if not game._flash.is_visible_in_tree() or not game.workshop.is_visible_in_tree():
		palm.hide()


func _play_sample() -> void:
	if not game.workshop.is_visible_in_tree() or not game._flash.is_visible_in_tree():
		return
	if game._owner != null or game._flash.is_held():
		return
	var touch := InputEventScreenTouch.new()
	touch.position = game._flash.size / 2
	touch.pressed = true
	_playing_sample = true
	game._flash._gui_input(touch)
	touch.pressed = false
	game._flash._gui_input(touch)
	_playing_sample = false


func _tuned() -> void:
	# Only the accepted initial press counts. Holding repeats income without starting a gesture.
	if game._owner != game._flash or game.state.room != "workshop":
		return
	var now := game.state.elapsed_ms
	if _playing_sample:
		sample_at = now
	else:
		taps.append(now)
		print("R61 Tune cycle=", 1 + floori(float(now) / CYCLE_MS), " phase_ms=", now % CYCLE_MS)
	if show_palm:
		_until = now + 400
		palm.show()


func _place_badge(label: Label) -> void:
	var room := game.workshop
	if not room.is_visible_in_tree() or not game._flash.is_visible_in_tree():
		return
	var edge := room.global_position + room._origin() + Vector2(110, 53) * room._zoom()
	var top := edge.y if label == game._earnings.manual else edge.y - label.size.y
	label.global_position = Vector2(edge.x - label.size.x, top).floor()


func _draw_palm() -> void:
	var room := game.workshop
	var zoom := room._zoom()
	palm.draw_set_transform(room._origin() + Vector2(118, 55) * zoom, 0, Vector2.ONE * zoom)
	var pixels := [
		".......##.......",
		"....###ww###....",
		"...#ww#ww#ww#...",
		"...#ww#ww#ww###.",
		"...#ww#ww#ww#ww#",
		".###ww#ww#ww#ww#",
		"#ww#wwwwwwww#ww#",
		"#www#wwwwwwwwwg#",
		".#wwwwwwwwwwwwg#",
		"..#wwwwwwwwwwgg#",
		"...#wwwwwwwwgg#.",
		"....#ggwwwwwg#..",
		".....#wwwwww#...",
		".....########...",
	]
	var inks := {"#": Color("#241938"), "w": Workshop.WHITE, "g": Workshop.GOLD}
	for y in pixels.size():
		for x in pixels[y].length():
			var pixel: String = pixels[y][x]
			if pixel != ".":
				palm.draw_rect(Rect2(x, y, 1, 1), inks[pixel])
