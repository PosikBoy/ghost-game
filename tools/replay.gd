extends SceneTree

var view := SubViewport.new()
var game: Main
var frame := 0
var mode: String
var point := Vector2.ZERO


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	mode = args[0]
	game = preload("res://main/main.tscn").instantiate()
	game.profile = ""
	game.replay_input = true
	root.title = "Replay · %s · %s" % [mode, args[1]]
	view.size = Vector2i(360, 800)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	view.add_child(game)
	var output := TextureRect.new()
	output.texture = view.get_texture()
	output.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(output)
	game.call_deferred("set_process", false)
	game.call_deferred("set_language", args[1])


func _process(_delta: float) -> bool:
	if frame >= 10:
		var tick := frame - 10
		if mode == "series":
			if tick in [0, 3, 6, 9]:
				_press("Lamp" if tick % 2 == 0 else "Flash")
			elif tick in [1, 4, 7, 10]:
				_release()
		elif tick == 0:
			_press("Flash")
		elif tick == 120:
			_release()
			_tap("BuyLamp")
		elif mode == "upgrades" and tick == 840:
			_tap("QuickSpoon")
		elif mode == "upgrades" and tick == 1240:
			_tap("QuickBulb")
		if tick % 20 == 0 or tick in [3, 6, 9]:
			print(tick * 50, " ms   ", game.state.fear, "   ", game.state.income(), "/s")
		var end := 40 if mode == "series" else (1340 if mode == "upgrades" else 220)
		if tick >= end:
			return true
		game.advance(50)
	frame += 1
	return false


func _tap(id: String) -> void:
	_press(id)
	_release()


func _press(id: String) -> void:
	var item := game.find_child(id, true, false) as Control
	point = item.get_global_rect().get_center()
	_touch(true)


func _release() -> void:
	_touch(false)


func _touch(down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.pressed = down
	view.push_input(event, true)
