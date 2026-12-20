class_name Preferences
extends RefCounted

var language := "system"
var reduced := false
var large := false
var flour := false
var hand := false
var rewire := false
var _path: String


func _init(path: String = "") -> void:
	_path = path
	var config := ConfigFile.new()
	if path != "" and config.load(path) == OK:
		language = str(config.get_value("display", "language", "system"))
		reduced = config.get_value("display", "reduced", false) == true
		rewire = config.get_value("variants", "rewire", false) == true
		hand = config.get_value("variants", "hand", false) == true
		flour = config.get_value("variants", "flour", false) == true
		large = config.get_value("display", "large", false) == true
	if language not in ["ru", "en"]:
		language = "system"
	apply()


static func resolve(choice: String, device: String) -> String:
	if choice in ["ru", "en"]:
		return choice
	return "ru" if device.replace("-", "_").get_slice("_", 0).to_lower() == "ru" else "en"


func apply(device: String = OS.get_locale_language()) -> void:
	TranslationServer.set_locale(resolve(language, device))


func store() -> bool:
	apply()
	if _path.is_empty():
		return true
	var config := ConfigFile.new()
	config.set_value("display", "language", language)
	config.set_value("display", "reduced", reduced)
	config.set_value("display", "large", large)
	config.set_value("variants", "flour", flour)
	config.set_value("variants", "hand", hand)
	config.set_value("variants", "rewire", rewire)
	return config.save(_path) == OK
