class_name Reels
extends RefCounted

var balance: EconomyBalance
var selected := "":
	set(value):
		if value.is_empty() or level(value) > 0:
			selected = value

var _levels: Dictionary[String, int] = {"kitchen": 0, "workshop": 0}


func _init(prices: EconomyBalance) -> void:
	balance = prices


func level(room: String) -> int:
	return _levels.get(room, 0)


func price(room: String) -> int:
	var index := level(room)
	if not _levels.has(room) or index >= balance.reel_costs.size():
		return 0
	return balance.reel_costs[index]


func next_gain(room: String) -> int:
	return balance.reel_gains[level(room)] if price(room) > 0 else 0


func bonus(room: String) -> int:
	var total := 0
	for i in level(room):
		total += balance.reel_gains[i]
	return total


func install(room: String) -> void:
	if price(room) > 0:
		_levels[room] += 1


func snapshot() -> Dictionary:
	return {"kitchen": level("kitchen"), "workshop": level("workshop"), "selected": selected}


func valid_snapshot(data: Variant, unlocked: bool, radio: bool) -> bool:
	if not data is Dictionary:
		return false
	for room in _levels:
		var count: Variant = data.get(room)
		if typeof(count) not in [TYPE_INT, TYPE_FLOAT] or not is_finite(count):
			return false
		if count < 0 or count > balance.reel_costs.size() or int(count) != count:
			return false
		if count > 0 and (not unlocked or (room == "workshop" and not radio)):
			return false
	var channel: Variant = data.get("selected", "")
	if typeof(channel) != TYPE_STRING:
		return false
	return channel.is_empty() or (_levels.has(channel) and data[channel] > 0)


func apply_snapshot(data: Dictionary) -> void:
	for room in _levels:
		_levels[room] = int(data.get(room, 0))
	selected = data.get("selected", "")
