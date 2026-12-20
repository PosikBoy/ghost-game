extends "res://tests/functional/episode_case.gd"


func test_bilingual_settings(tree: SceneTree) -> bool:
	return await _at_all_sizes(tree, _settings_frames)


func _settings_frames() -> bool:
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_game.options.apply("fr_FR")
	await _tap("Settings")
	await _game.get_tree().process_frame
	var ok := await Snapshot.check(_viewport, "settings_system_en")
	for locale in ["ru", "en"]:
		await _tap("Russian" if locale == "ru" else "English")
		for next in ["", "Large", "Reduced", "Large"]:
			if next != "":
				await _tap(next)
			await _game.get_tree().process_frame
			var label := (
				"settings_%s_%s_%s"
				% [
					locale,
					"large" if _game.options.large else "normal",
					"reduced" if _game.options.reduced else "motion"
				]
			)
			ok = await Snapshot.check(_viewport, label) and ok
		await _tap("Reduced")
	return ok
