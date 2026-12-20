extends ReelArt

const CLOUD := Color("#dafff8")
const SHADE := Color("#6cbeca")
const BODY := Color("#504086")
const BRASS := Color("#ffb34e")


func _steam_band() -> void:
	var lift := roundi(sin(_tick * 0.6))
	# Three players emerge in the steam above the spout.
	for x in [71, 85, 101]:
		_round_box(x - 4, 68, 17, 5, Kitchen.ICE)
		_round_box(x - 2, 67, 13, 5, CLOUD)
	for i in 5:
		_block(94 + i * 2, 72 + i, 6, 2, CLOUD)
		_block(94 + i * 2, 73 + i, 4, 1, SHADE)
	_player(69, 57 + lift)
	_player(86, 55 - lift)
	_player(103, 56 + lift)
	_horn(76, 62 + lift)
	_bass(92, 63 - lift)
	_drum(103, 65 + lift)
	_note(80, 54 - lift)
	_note(115, 56 + lift)


func _player(x: int, y: int) -> void:
	_round_box(x - 2, y - 2, 12, 12, CLOUD)
	_round_box(x - 3, y + 6, 14, 7, CLOUD)
	_round_box(x - 1, y - 1, 10, 9, INK)
	_round_box(x, y, 8, 7, BODY)
	_block(x, y + 5, 8, 1, Kitchen.VIOLET)
	for eye in [3, 6]:
		_block(x + eye, y + 2, 1, 2, WHITE)
	_block(x + 1, y + 7, 6, 5, INK)
	_block(x + 3, y + 7, 2, 2, WHITE)
	_block(x - 2, y + 8, 11, 2, INK)
	_block(x - 1, y + 10, 2, 2, BODY)
	_block(x + 7, y + 10, 2, 2, BODY)


func _horn(x: int, y: int) -> void:
	_block(x, y - 1, 8, 3, INK)
	_block(x + 5, y - 2, 4, 5, INK)
	_block(x + 8, y - 3, 2, 7, INK)
	_block(x, y, 8, 1, BRASS)
	_block(x + 6, y - 1, 3, 3, BRASS)
	_block(x + 8, y - 2, 1, 5, WHITE)
	_block(x + 1, y + 2, 4, 2, INK)
	_block(x + 2, y + 2, 2, 1, BRASS)


func _bass(x: int, y: int) -> void:
	_block(x + 3, y - 8, 3, 10, INK)
	_block(x + 4, y - 8, 1, 10, BRASS)
	_round_box(x + 2, y - 9, 5, 3, INK)
	_round_box(x + 1, y - 2, 7, 6, INK)
	_round_box(x, y + 2, 9, 7, INK)
	_round_box(x + 1, y + 3, 7, 5, CORAL)
	_round_box(x + 2, y - 1, 5, 5, CORAL)
	_block(x + 4, y - 2, 1, 8, WHITE)
	_block(x + 2, y + 4, 1, 2, INK)
	_block(x + 6, y + 4, 1, 2, INK)


func _drum(x: int, y: int) -> void:
	for i in 5:
		_block(x - 2 + i, y - 4 + i, 2, 2, INK)
		_block(x + 9 - i, y - 5 + i, 2, 2, INK)
	_round_box(x - 1, y, 11, 6, INK)
	_block(x, y + 1, 9, 1, WHITE)
	_block(x, y + 2, 9, 3, TEAL)
	for i in 3:
		_block(x + 1 + i * 3, y + 2, 1, 3, BRASS)


func _note(x: int, y: int) -> void:
	_round_box(x - 1, y - 1, 6, 5, WHITE)
	_block(x + 2, y - 6, 4, 7, WHITE)
	_round_box(x, y, 4, 3, BODY)
	_block(x + 3, y - 5, 1, 6, BODY)
	_block(x + 4, y - 5, 2, 2, BODY)
