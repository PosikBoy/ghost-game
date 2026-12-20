class_name GameText
extends RefCounted


static func number(value: float) -> String:
	var result := str(value).trim_suffix(".0")
	return result.replace(".", ",") if TranslationServer.get_locale() == "ru" else result


static func balance(points: int) -> String:
	var digits := str(points)
	var separator := "\u202f" if TranslationServer.get_locale() == "ru" else ","
	for index in range(digits.length() - 3, 0, -3):
		digits = digits.insert(index, separator)
	return digits


static func earned(value: float) -> String:
	var whole := floori(value)
	var fraction := number(value).trim_prefix(str(whole))
	return "+" + balance(whole) + fraction


static func rate(value: float) -> String:
	return TranslationServer.translate("game.per_second") % number(value)


static func minutes(count: int) -> String:
	return TranslationServer.translate_plural("shift.minute", "shift.minutes", count) % count


static func eta(state: GameState, cost: int) -> String:
	var seconds := state.wait_seconds(cost)
	if seconds < 0:
		return "—"
	if seconds == 0:
		return TranslationServer.translate("shift.now")
	return TranslationServer.translate("shift.wait") % seconds


static func offer(state: GameState, key: String, bought: bool, price: int, gain: float) -> String:
	var label := TranslationServer.translate(key)
	if bought:
		return "%s   ✓   %s" % [label, rate(gain)]
	var wait := "" if state.fear >= price else "  ·  " + eta(state, price)
	return "%s  ·  %d  ·  %s%s" % [label, price, rate(gain), wait]
