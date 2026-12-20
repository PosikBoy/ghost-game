class_name ShopForecast
extends RefCounted


static func available(state: GameState) -> int:
	if state.room == "workshop":
		return int(not state.radio and state.fear >= state.balance.radio_cost)
	if state.stage != GameState.AUTOMATED:
		return int(state.fear >= state.lamp_cost())
	return (
		int(not state.spoon and state.fear >= state.balance.spoon_cost)
		+ int(not state.bulb and state.fear >= state.balance.bulb_cost)
	)


static func goal(state: GameState, item: String) -> String:
	var money := state.balance
	if state.room == "workshop" or state.workshop_unlocked or not state.solved:
		if item.is_empty():
			return TranslationServer.translate("shop.production") % GameText.rate(state.income())
		return TranslationServer.translate("shop.left") % floori(state.fear - _price(state, item))
	var before: String = (
		TranslationServer.translate("shop.now")
		if state.fear >= money.workshop_cost
		else GameText.eta(state, money.workshop_cost)
	)
	if item.is_empty():
		return TranslationServer.translate("shift.goal") % [money.workshop_cost, before]
	var base := money.spoon_per_second if item == "spoon" else money.bulb_per_second
	var gain := base * (1.5 if state.echo == "kitchen" else 1.0)
	var missing := money.workshop_cost + _price(state, item) - state.fear
	var seconds := ceili(missing / (state.income() + gain))
	var after: String = (
		TranslationServer.translate("shift.wait") % seconds
		if seconds > 0
		else TranslationServer.translate("shop.now")
	)
	return TranslationServer.translate("shop.forecast") % [before, after]


static func _price(state: GameState, item: String) -> int:
	match item:
		"lamp":
			return state.lamp_cost()
		"spoon":
			return state.balance.spoon_cost
		"bulb":
			return state.balance.bulb_cost
		_:
			return state.balance.radio_cost
