extends SceneTree


func _initialize() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	if args.is_empty() or args[0] not in ["unit", "functional", "screenshots"]:
		printerr("Select unit, functional or screenshots after --")
		quit(1)
		return
	var suite := args[0]
	if suite == "screenshots":
		# Offscreen SubViewports must draw even if the desktop window is covered.
		root.title = "Godot · Snapshot tests"
		RenderingServer.render_loop_enabled = false
		process_frame.connect(_draw_frame, CONNECT_DEFERRED)
	var directory := "res://tests/" + suite
	var passed := 0
	var failed := 0
	for file in DirAccess.get_files_at(directory):
		if not file.match("test_*.gd"):
			continue
		var script := load(directory.path_join(file)) as GDScript
		if script == null or not script.can_instantiate():
			printerr("Cannot load ", file)
			failed += 1
			continue
		var count := 0
		for method in script.get_script_method_list():
			var test_name := String(method.name)
			if not test_name.begins_with("test_"):
				continue
			count += 1
			var tests: RefCounted = script.new()
			var ok: Variant = await tests.call(test_name, self)
			if ok == true:
				passed += 1
				print("PASS ", file, " / ", test_name)
			else:
				failed += 1
				printerr("FAIL ", file, " / ", test_name)
			await process_frame
		if count == 0:
			failed += 1
			printerr("No test methods in ", file)
	print("Results: %s %d passed, %d failed" % [suite, passed, failed])
	quit(0 if passed > 0 and failed == 0 else 1)


func _draw_frame() -> void:
	RenderingServer.force_draw(false)
