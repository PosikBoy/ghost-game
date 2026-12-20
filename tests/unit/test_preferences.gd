extends RefCounted

const RU := preload("res://i18n/ru.po")
const EN := preload("res://i18n/en.po")
const UI_FONT := preload("res://ui/theme/golos_text.ttf")
const UI_THEME := preload("res://ui/theme/game_theme.tres")
const SYMBOLS := preload("res://ui/theme/house_symbols.ttf")
const REQUIRED := [
	"game.address",
	"game.kitchen",
	"game.nina",
	"game.idle_line",
	"game.first_line",
	"game.second_line",
	"game.auto_line",
	"game.hold_hint",
	"game.auto_hint",
	"game.flash",
	"game.fear",
	"game.per_second",
	"game.buy_lamp",
	"game.purchased",
	"game.options",
	"game.language",
	"game.system",
	"game.reduced",
	"game.large_text",
]


func test_system_locale_and_manual_override(_tree: SceneTree) -> bool:
	for device in ["ru", "ru_RU", "RU-kz", "en", "en-GB", "fr_FR", "", "russian"]:
		var expected := "ru" if device in ["ru", "ru_RU", "RU-kz"] else "en"
		if Preferences.resolve("system", device) != expected:
			return false
		if Preferences.resolve("ru", device) != "ru" or Preferences.resolve("en", device) != "en":
			return false
	return true


func test_preferences_round_trip(_tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var path := "user://test_preferences_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	if FileAccess.file_exists(path):
		return false
	var passed := _round_trip(path)
	TranslationServer.set_locale(original)
	if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
		return false
	return passed


func _round_trip(path: String) -> bool:
	var settings := Preferences.new(path)
	if settings.language != "system" or settings.large or settings.reduced:
		return false
	for choice in ["ru", "en", "system"]:
		settings.language = choice
		settings.large = choice != "system"
		settings.reduced = choice == "ru"
		var expected := Preferences.resolve(choice, OS.get_locale_language())
		if not settings.store() or TranslationServer.get_locale() != expected:
			return false
		TranslationServer.set_locale("en" if expected == "ru" else "ru")
		var restored := Preferences.new(path)
		if restored.language != choice or TranslationServer.get_locale() != expected:
			return false
		if restored.large != settings.large or restored.reduced != settings.reduced:
			return false
	var legacy := ConfigFile.new()
	legacy.set_value("display", "language", "unsupported")
	return legacy.save(path) == OK and Preferences.new(path).language == "system"


func test_catalogs_match_without_fallback(_tree: SceneTree) -> bool:
	if RU.get_locale() != "ru" or EN.get_locale() != "en":
		return false
	var loaded := TranslationServer.get_loaded_locales()
	if "ru" not in loaded or "en" not in loaded:
		return false
	var russian := RU.get_message_list()
	var english := EN.get_message_list()
	russian.sort()
	english.sort()
	if russian != english:
		printerr("Different keys in ru.po and en.po")
		return false
	for key in REQUIRED:
		if key not in russian:
			printerr("Missing first episode message: ", key)
			return false
	return _messages_match(russian)


func _messages_match(keys: PackedStringArray) -> bool:
	var pattern := RegEx.create_from_string("[{][a-zA-Z_][a-zA-Z_0-9]*[}]|%[sdf]")
	for key in keys:
		var ru := String(RU.get_message(key)).strip_edges()
		var en := String(EN.get_message(key)).strip_edges()
		if ru.is_empty() or en.is_empty() or ru == key or en == key:
			printerr("Empty or untranslated message: ", key)
			return false
		if _arguments(pattern, ru) != _arguments(pattern, en):
			printerr("Different parameters for ", key)
			return false
	return _arguments(pattern, RU.get_message("game.per_second")) == PackedStringArray(["%s"])


func _arguments(pattern: RegEx, message: String) -> PackedStringArray:
	var names := PackedStringArray()
	for token in pattern.search_all(message):
		names.append(token.get_string())
	names.sort()
	return names


func test_ui_font_glyphs(_tree: SceneTree) -> bool:
	var glyphs := "АБВГДЕЁЖЗИЙКЛМНОПРСТУФХЦЧШЩЪЫЬЭЮЯ"
	glyphs += glyphs.to_lower() + "’'—0123456789"
	for index in range(glyphs.length()):
		if not UI_FONT.has_char(glyphs.unicode_at(index)):
			printerr("Missing UI glyph: ", glyphs[index])
			return false
	return true


func test_button_icons_are_bundled(_tree: SceneTree) -> bool:
	var font := UI_THEME.get_font("font", "Button")
	if SYMBOLS not in font.get_fallbacks() or SYMBOLS not in UI_THEME.default_font.get_fallbacks():
		return false
	var icons := "⚙☀◎ϟ◆✓"
	for index in range(icons.length()):
		if not SYMBOLS.has_char(icons.unicode_at(index)):
			return false
	return true
