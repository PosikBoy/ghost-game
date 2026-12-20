class_name KitchenHand
extends Control

var _tool := ""
var _age := 0.0
var _frame := 0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_process(false)


func present(tool: String, reduced: bool) -> void:
	var animate := not tool.is_empty() and not reduced
	if _tool == tool and is_processing() == animate:
		return
	_tool = tool
	_age = 0.0
	_frame = 0
	set_process(animate)
	queue_redraw()


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_age += delta
	var next := floori(_age * 8) % 12
	if next != _frame:
		_frame = next
		queue_redraw()


func _draw() -> void:
	var kitchen := get_parent() as Kitchen
	if kitchen == null or _tool.is_empty():
		return
	# Match the kitchen's pixel grid even when the scene contracts to show dialogue.
	var distance := kitchen.radiator_center().x - kitchen.lamp_center().x
	var zoom := distance / (Kitchen.RADIATOR.x - Kitchen.SHADE.x)
	var origin := kitchen.lamp_center() - Kitchen.SHADE * zoom
	draw_set_transform(origin, 0, Vector2.ONE * zoom)
	var stirring := _tool == "whisk"
	var phase := TAU * _frame / 12.0
	var elbow := Vector2i(66, 53 + roundi(sin(phase)))
	var grip := Vector2i(71 + roundi(cos(phase)), 62 + roundi(sin(phase)))
	if not stirring:
		grip = Vector2i(76, 62 + roundi(2 * cos(phase)))
	_rod(Vector2i(59, 73), elbow)
	_rod(elbow, grip)
	_joint(59, 73)
	_joint(elbow.x, elbow.y)
	if stirring:
		_whisk(grip, phase)
	else:
		_tongs(grip)
	_glove(grip)


func _box(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _rod(start: Vector2i, end: Vector2i) -> void:
	var length := maxi(absi(end.x - start.x), absi(end.y - start.y))
	for width in [6, 4, 1]:
		var color := Kitchen.INK if width == 6 else Kitchen.CORAL if width == 4 else Kitchen.GOLD
		for i in length + 1:
			var point := Vector2(start).lerp(Vector2(end), float(i) / length).round()
			var offset := 3 if width == 6 else 2
			_box(int(point.x) - offset, int(point.y) - offset, width, width, color)


func _joint(x: int, y: int) -> void:
	_box(x - 4, y - 3, 9, 7, Kitchen.INK)
	_box(x - 3, y - 4, 7, 9, Kitchen.INK)
	_box(x - 3, y - 2, 7, 5, Kitchen.GOLD)
	_box(x - 2, y - 3, 5, 7, Kitchen.GOLD)
	_box(x - 2, y - 2, 5, 5, Kitchen.INK)
	_box(x - 1, y - 1, 3, 3, Kitchen.TEAL)
	_box(x - 1, y - 1, 2, 1, Kitchen.LIGHT)


func _glove(grip: Vector2i) -> void:
	var x := grip.x - 4
	var y := grip.y - 4
	_box(x - 1, y - 2, 8, 6, Kitchen.INK)
	_box(x, y - 1, 6, 3, Kitchen.MINT)
	_box(x, y + 1, 10, 8, Kitchen.INK)
	_box(x + 1, y + 2, 8, 6, Kitchen.ICE)
	for i in 3:
		_box(x + 3 + 2 * i, y + 3, 2, 6, Kitchen.INK)
		_box(x + 3 + 2 * i, y + 3, 1, 5, Kitchen.LIGHT)
	_box(x, y + 1, 5, 5, Kitchen.INK)
	_box(x + 1, y + 2, 4, 3, Kitchen.LIGHT)


func _whisk(grip: Vector2i, phase: float) -> void:
	var cx := 58 + roundi(2 * cos(phase))
	for width in [4, 2]:
		for i in 10:
			var x := roundi(lerpf(grip.x, cx, i / 10.0))
			var inset := 1 if width == 2 else 0
			_box(
				x - 1 + inset, 63 + i + inset, width, width, Kitchen.GOLD if inset else Kitchen.INK
			)
	const ARC := [1, 2, 3, 4, 4, 3, 2]
	for width in [3, 1]:
		for i in ARC.size():
			var reach: int = ARC[i]
			for offset in [-reach, 0, reach]:
				var inset := 1 if width == 1 else 0
				_box(
					cx + offset - 1 + inset,
					72 + i + inset,
					width,
					width,
					Kitchen.LIGHT if inset else Kitchen.INK
				)
	# Whorls on the tea surface leave the cup's rim and pattern visible.
	_box(52, 78, 13, 5, Kitchen.INK)
	_box(53, 78, 11, 4, Kitchen.WOOD)
	_box(54, 79, 7, 1, Kitchen.GOLD)
	_box(56, 81, 7, 1, Kitchen.GOLD)
	_box(cx, 80, 2, 1, Kitchen.LIGHT)
	_box(53 + (_frame % 3), 74 - _frame % 4, 2, 2, Kitchen.WINE)
	_box(64, 77 - _frame % 3, 2, 1, Kitchen.GOLD)


func _tongs(grip: Vector2i) -> void:
	# Leave the letter (85..107, 91..104) visible behind the sugar steps.
	for column in 4:
		for row in 4 - column:
			if row != 3 or _frame < 2 or _frame >= 6:
				_cube(72 + 6 * column, 115 - 6 * row)
	var paw := 1 if _frame in [1, 2, 3, 4] else 0
	_box(93, 113 + paw, 7, 4, Kitchen.INK)
	_box(92, 111 + paw, 6, 4, Kitchen.INK)
	_box(93, 112 + paw, 4, 2, Kitchen.PAPER)
	_box(94, 113 + paw, 1, 1, Kitchen.ROSE)
	var top := grip.y + 4
	var gap := 5 if _frame in [5, 6, 7] else 4
	for width in [3, 1]:
		for i in 14:
			var x := grip.x - roundi(i * 0.46)
			var reach := mini(gap, i)
			for edge in [x - reach, x + reach]:
				var inset := 1 if width == 1 else 0
				_box(
					edge - 1 + inset,
					top + i + inset,
					width,
					width,
					Kitchen.ICE if inset else Kitchen.INK
				)
	if gap == 4:
		_cube(67, top + 11)
	else:
		_box(73, 94, 3, 1, Kitchen.TEAL)
		_box(74, 93, 1, 3, Kitchen.TEAL)


func _cube(x: int, y: int) -> void:
	_box(x, y, 7, 7, Kitchen.INK)
	_box(x + 1, y + 1, 5, 5, Kitchen.ICE)
	_box(x + 1, y + 1, 4, 4, Kitchen.LIGHT)
	_box(x + 2, y + 2, 1, 1, Kitchen.GOLD)
