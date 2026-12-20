class_name Economy
extends RefCounted

# A half point per second earns one unit per millisecond, without frame rounding.
const UNITS_PER_POINT := 2000


static func income_units_per_ms(
	balance: EconomyBalance, automated: bool, echo: bool, spoon := false, bulb := false
) -> int:
	if not automated:
		return 0
	var kitchen := balance.lamp_per_second
	if spoon:
		kitchen += balance.spoon_per_second
	if bulb:
		kitchen += balance.bulb_per_second
	return kitchen * (3 if echo else 2)


static func impulse_units(rate_units_per_ms: int) -> int:
	return maxi(UNITS_PER_POINT, rate_units_per_ms * 250)


static func number(value: float) -> String:
	var result := str(int(value)) if value == int(value) else str(value)
	return result.replace(".", ",") if TranslationServer.get_locale().begins_with("ru") else result
