class_name Preferences
extends RefCounted

var language := "system"
var device_language := OS.get_locale_language()
var reduced := false
var large := false
var _path: String


func _init(path: String = "") -> void:
	load_from(path)


func load_from(path: String) -> void:
	_path = path
	var config := ConfigFile.new()
	if path != "" and config.load(path) == OK:
		language = str(config.get_value("display", "language", "system"))
		reduced = config.get_value("display", "reduced", false) == true
		large = config.get_value("display", "large", false) == true
	if language not in ["ru", "en"]:
		language = "system"
	apply()


static func resolve(choice: String, device: String) -> String:
	if choice in ["ru", "en"]:
		return choice
	return "ru" if device.replace("-", "_").get_slice("_", 0).to_lower() == "ru" else "en"


func apply() -> void:
	TranslationServer.set_locale(resolve(language, device_language))


func store() -> bool:
	apply()
	if _path.is_empty():
		return true
	var config := ConfigFile.new()
	config.set_value("display", "language", language)
	config.set_value("display", "reduced", reduced)
	config.set_value("display", "large", large)
	return config.save(_path) == OK
