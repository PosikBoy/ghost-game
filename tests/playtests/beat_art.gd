extends ReelArt

var side := 0:
	set(value):
		if side != value:
			side = value
			queue_redraw()


func _conductor() -> void:
	if side == 0:
		super._conductor()
		return
	# Clear the standing screwdriver, retaining the sleeve and the bench.
	_block(75, 30, 5, 19, Workshop.SKY)
	_block(76, 49, 6, 4, Workshop.SKY)
	_block(76, 53, 6, 12, Workshop.SEA)
	_block(69, 54, 7, 9, Workshop.BLUE)
	_block(73, 49, 3, 16, Workshop.BLUE)
	# Two brass ends on the same stand. The copper point meets the chosen end at y=65.
	_round_box(60, 65, 31, 5, INK)
	_block(61, 66, 29, 2, Workshop.STEEL)
	_block(66, 66, 19, 2, Workshop.SEA)
	for x in [63, 87]:
		_block(x - 2, 65, 5, 3, GOLD)
		_block(x - 1, 65, 3, 1, WHITE)
	var wrist := 75 + side * 3
	_round_box(65, 48, wrist - 60, 11, INK)
	_round_box(66, 49, wrist - 62, 9, Workshop.BLUE)
	_block(67, 50, wrist - 66, 2, Workshop.SKY)
	for i in range(-7, 18):
		var x := wrist + roundi(side * i * 9 / 17.0)
		var width := 3 if i < 7 else 2 if i < 12 else 1
		_block(x - width, 48 + i, 2 * width + 1, 2, INK)
		_block(x - width + 1, 48 + i, 2 * width - 1, 1, TEAL if i < 7 else GOLD)
		_block(x, 48 + i, 1, 1, WHITE)
	_round_box(wrist - 6, 45, 12, 10, INK)
	_round_box(wrist - 5, 46, 10, 8, Workshop.PEACH)
	_block(wrist - 4, 46, 6, 2, Workshop.PAPER)
	_block(wrist, 50, 5, 1, Workshop.ROSE)
	_block(wrist, 52, 5, 1, Workshop.ROSE)
	_spark(75 + side * 16, 62)
