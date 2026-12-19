class_name Economy
extends RefCounted

# A half point per second earns one unit per millisecond, without frame rounding.
const UNITS_PER_POINT := 2000


static func income_units_per_ms(base_per_second: int, echo: bool) -> int:
	return base_per_second * (3 if echo else 2)


static func impulse_units(rate_units_per_ms: int) -> int:
	return maxi(UNITS_PER_POINT, rate_units_per_ms * 250)
