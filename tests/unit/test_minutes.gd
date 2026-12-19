extends RefCounted


func test_minutes(_tree: SceneTree) -> bool:
	var original := TranslationServer.get_locale()
	var ok := true
	TranslationServer.set_locale("ru")
	var forms := ["минут", "минута", "минуты", "минут", "минут", "минута", "минуты", "минут"]
	var values := [0, 1, 2, 5, 11, 21, 22, 25]
	for i in values.size():
		ok = GameText.minutes(values[i]).ends_with("%d %s" % [values[i], forms[i]]) and ok
	TranslationServer.set_locale("en")
	for n: int in values:
		ok = GameText.minutes(n) == ("%d minute left" if n == 1 else "%d minutes left") % n and ok
	TranslationServer.set_locale(original)
	return ok
