extends SceneTree


# Run each step in a separate process with the same unique test slot.
func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 2 or not args[0].is_valid_int() or not args[1].is_valid_int():
		quit(2)
		return
	var step := args[1].to_int()
	var game := preload("res://main/main.tscn").instantiate() as Main
	game.profile = "user://relaunch_demo_" + args[0]
	game.time_source = func() -> int: return 100000 if step == 0 else 36100000
	root.add_child(game)
	game.set_process(false)
	await process_frame
	var state := game.state
	var success := true
	if step == 0:
		game.set_language("ru")
		state.stage = 3
		state.solved = true
		state.workshop_unlocked = true
		state.radio = true
		state.radio_solved = true
		state.echo = "workshop"
		state.spoon = true
		game.enter("workshop")
		game.answer(true)
		(game.find_child("Knock", true, false) as ActionButton).confirmed.emit()
	else:
		success = (
			state.fear == 259200
			and state.radio_letter
			and not state.radio_letter_read
			and state.answering
			and state.room == "workshop"
			and state.semyon.draft == PackedStringArray(["knock"])
			and game.session.saves.offline_gain == (259200 if step == 1 else 0)
			and game.options.language == ("ru" if step == 1 else "en")
		)
		game.set_language("en")
	print(
		"Relaunch ",
		step,
		" / fear ",
		state.fear,
		" / income ",
		state.income(),
		" / offline ",
		game.session.saves.offline_gain,
		" / ",
		state.semyon.draft,
		" / unread ",
		state.radio_letter and not state.radio_letter_read
	)
	var prefix := game.profile
	game.free()
	if step == 2:
		for ext in [".json", ".json.bak", ".cfg"]:
			if FileAccess.file_exists(prefix + ext):
				DirAccess.remove_absolute(prefix + ext)
	quit(0 if success else 1)
