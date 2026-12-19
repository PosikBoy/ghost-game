extends RefCounted


func test_locales_and_persistence(_tree: SceneTree) -> bool:
	var path := "user://lang_%d.cfg" % Time.get_ticks_usec()
	var original := TranslationServer.get_locale()
	var options := Preferences.new(path)
	options.language = "en"
	var ok := options.store() and Preferences.new(path).language == "en"
	options.language = "invalid"
	ok = options.store() and Preferences.new(path).language == "system" and ok
	DirAccess.remove_absolute(path)
	TranslationServer.set_locale(original)
	return (
		ok
		and Preferences.resolve("system", "ru_RU") == "ru"
		and Preferences.resolve("system", "de") == "en"
		and Preferences.resolve("ru", "en") == "ru"
	)


func test_catalogs(_tree: SceneTree) -> bool:
	var ru := load("res://i18n/ru.po") as Translation
	var en := load("res://i18n/en.po") as Translation
	if ru.locale != "ru" or en.locale != "en" or ru.get_message_count() != en.get_message_count():
		return false
	for key in en.get_message_list():
		var a := String(ru.get_message(key))
		var b := String(en.get_message(key))
		if a.is_empty() or b.is_empty() or a.count("%") != b.count("%"):
			printerr("Missing translation or parameter: ", key)
			return false
	return ru.get_message_count() > 0
