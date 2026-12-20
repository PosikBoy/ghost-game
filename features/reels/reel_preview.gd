extends ReelArt

# Crop the actual room prop at a fixed beat, including when motion is reduced.
const KITCHEN_CENTERS := [
	Vector2(92, 55), Vector2(113, 69), Vector2(79, 87), Vector2(51, 97), Vector2(87, 67)
]
const WORKSHOP_CENTERS := [
	Vector2(127, 49), Vector2(41, 60), Vector2(142, 80), Vector2(99, 53), Vector2(77, 42)
]


func _ready() -> void:
	_tick = 2
	size = Vector2(48, 48)


func show_item(room: String, next: int) -> void:
	if _room == room and _level == next:
		return
	_room = room
	_level = next
	queue_redraw()


func _draw() -> void:
	if _level == 0:
		ShopIcons.draw(self, "radio", size / 2)
		return
	if _level > KITCHEN_CENTERS.size():
		draw_set_transform(Vector2(3, 7), 0, Vector2(2, 2))
		_recorder(0, 0)
		return
	var kitchen := _room == "kitchen"
	var props := (
		[_cord, _lid, _sugar_cup, _shadows, _steam_band]
		if kitchen
		else [_needle, _drivers, _paper_snake, _chase_lights, _conductor]
	)
	var centers := KITCHEN_CENTERS if kitchen else WORKSHOP_CENTERS
	var zoom := [1.75, 2.5, 1.25, 1.25, 1.5] if kitchen else [1.25, 1.25, 1.25, 1.5, 1.0]
	var factor: float = zoom[_level - 1]
	var center: Vector2 = centers[_level - 1]
	draw_set_transform((size / 2 - center * factor).floor(), 0, Vector2.ONE * factor)
	props[_level - 1].call()
