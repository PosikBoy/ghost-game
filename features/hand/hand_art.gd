class_name HandArt
extends Control

const PAPER := Color("#255483")
const GRID := Color("#316595")
const INK := Color("#17294c")
const GUIDE := Color("#84bdde")
const ICE := Color("#b5efff")
const LIGHT := Color("#fffde8")
const ROSE := Color("#a75462")
const CORAL := Color("#ff7166")
const GOLD := Color("#ffc574")
const MINT := Color("#99e5d2")
const TEAL := Color("#389493")
const TRAVEL := 0.75

var _tool := ""
var _steps := 0
var _travel := TRAVEL


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	set_process(false)


func present(tool: String, steps: int, reduced: bool) -> void:
	if tool == _tool and steps == _steps and not (reduced and is_processing()):
		return
	var deliver := not reduced and tool == _tool and _steps < 12 and steps == 12
	_travel = 0.0 if deliver else TRAVEL
	set_process(deliver)
	_tool = tool
	_steps = steps
	queue_redraw()


func _process(delta: float) -> void:
	_travel += delta
	if _travel >= TRAVEL:
		set_process(false)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	# Keep the tool below the floating earnings on short screens.
	var zoom := floorf(minf(size.x / 120.0, (size.y - 28.0) / 56.0) * 4.0) / 4.0
	if zoom <= 0:
		return
	var corner := (size * 0.5 - Vector2(60, 28) * zoom).floor()
	corner.y = maxf(corner.y, 26.0)
	draw_set_transform(corner, 0, Vector2.ONE * zoom)
	var margin := (corner / zoom).ceil()
	for i in range(-int(margin.x), 120 + int(margin.x), 8):
		_box(i, -margin.y, 0.5, 56 + 2 * margin.y, GRID)
	for i in range(-int(margin.y), 56 + int(margin.y), 8):
		_box(-margin.x, i, 120 + margin.x * 2, 0.5, GRID)
	for x in [4, 115]:
		_box(x, 3, 1, 7, GUIDE)
		_box(x - 1, 5, 3, 3, ICE)
		_box(x - 3, 6, 7, 1, GUIDE)
	if _tool.is_empty():
		_tip(4, false, false)
		_tip(62, true, false)
	else:
		_elbow(_steps >= 8)
		_tip(67, _tool == "tongs", _steps >= 12)
		_palm(_steps >= 4)
	_rail()
	for i in 3:
		_slot(6 + i * 39, clampi(_steps - 4 * i, 0, 4))


func _box(x: float, y: float, w: float, h: float, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _joint(x: int, y: int, built: bool) -> void:
	var edge := INK if built else GUIDE
	var metal := GOLD if built else PAPER
	_box(x - 6, y - 4, 13, 9, edge)
	_box(x - 4, y - 6, 9, 13, edge)
	_box(x - 5, y - 3, 11, 7, metal)
	_box(x - 3, y - 5, 7, 11, metal)
	_box(x - 3, y - 3, 7, 7, edge)
	_box(x - 2, y - 2, 5, 5, TEAL if built else PAPER)
	_box(x - 2, y - 1, 4, 2, LIGHT if built else GUIDE)


func _elbow(built: bool) -> void:
	var edge := INK if built else GUIDE
	# Two brass sleeves follow the same hinge even in the unfinished drawing.
	for i in 17:
		var y := 20 - floori(i / 1.65)
		_box(16 + i, y, 4, 10, edge)
		_box(32 + i, 30 - y, 4, 10, edge)
	for i in 17:
		var y := 22 - floori(i / 1.65)
		for point in [Vector2i(16 + i, y), Vector2i(32 + i, 34 - y)]:
			_box(point.x, point.y, 4, 6, CORAL if built else PAPER)
			_box(point.x, point.y, 4, 2, GOLD if built else GRID)
	_joint(15, 25, built)
	_joint(33, 14, built)
	_box(11, 31, 9, 4, edge)
	_box(12, 31, 7, 3, TEAL if built else PAPER)


func _palm(built: bool) -> void:
	var edge := INK if built else GUIDE
	var fill := LIGHT if built else PAPER
	_box(49, 16, 11, 15, edge)
	_box(50, 18, 8, 11, TEAL if built else GRID)
	_box(52, 18, 3, 11, MINT if built else PAPER)
	_box(57, 14, 14, 16, edge)
	_box(59, 16, 10, 12, ICE if built else PAPER)
	for i in 3:
		var y := 12 + i * 6
		_box(65, y, 10, 7, edge)
		_box(66, y + 1, 8, 5, fill)
		_box(67, y + 5, 6, 1, ICE if built else GRID)
	_box(57, 11, 9, 12, edge)
	_box(60, 10, 9, 7, edge)
	_box(59, 13, 5, 9, fill)
	_box(61, 11, 6, 5, fill)


func _tip(x: int, tongs: bool, built: bool) -> void:
	var edge := INK if built else ICE
	var steel := LIGHT if built else GUIDE
	_box(x, 18, 19, 7, edge)
	_box(x + 1, 19, 17, 5, CORAL if built else PAPER)
	_box(x + 3, 19, 10, 1, GOLD if built else GUIDE)
	_box(x + 14, 17, 6, 9, edge)
	_box(x + 15, 18, 4, 7, GOLD if built else GRID)
	x += 19
	if tongs:
		for i in 7:
			_box(x + i, 18 - i, 3, 3, edge)
			_box(x + i, 22 + i, 3, 3, edge)
		for y in [11, 29]:
			_box(x + 7, y, 19, 3, edge)
			_box(x + 8, y + 1, 16, 1, steel)
		for i in 8:
			_box(x + 1 + i, 19 - i, 1, 1, steel)
			_box(x + 1 + i, 23 + i, 1, 1, steel)
		for y in [13, 26]:
			_box(x + 20, y, 5, 4, edge)
		_box(x + 17, 16, 11, 11, edge)
		_box(x + 18, 17, 9, 9, ICE if built else PAPER)
		_box(x + 18, 17, 7, 7, LIGHT if built else GUIDE)
		_box(x + 20, 19, 2, 2, GOLD if built else PAPER)
	else:
		const ARC := [1, 2, 3, 4, 5, 6, 7, 8, 9, 9, 10, 10, 10, 10, 10, 10, 9, 9, 8, 7, 6, 5, 4, 2]
		for i in ARC.size():
			var d: int = ARC[i]
			for offset in [-d, -roundi(d * 0.5), 0, roundi(d * 0.5), d]:
				_box(x + i, 20 + offset, 3, 3, edge)
		for i in ARC.size():
			var d: int = ARC[i]
			for offset in [-d, -roundi(d * 0.5), 0, roundi(d * 0.5), d]:
				_box(x + 1 + i, 21 + offset, 1, 2 if built else 1, steel)


func _rail() -> void:
	_box(3, 34, 114, 5, INK)
	_box(3, 35, 114, 3, ROSE)
	_box(3, 35, 114, 1, GOLD)
	for x in [19, 58, 97]:
		_box(x, 33, 6, 8, INK)
		_box(x + 1, 34, 4, 6, CORAL)
		_box(x + 1, 35, 4, 2, GOLD)
	if _travel < TRAVEL:
		var x := 5 + floori(104 * _travel / TRAVEL)
		_box(x - 3, 34, 9, 5, MINT)
		_box(x, 32, 3, 9, LIGHT)
		_box(x - 2, 35, 7, 3, LIGHT)


func _slot(x: int, count: int) -> void:
	var edge := MINT if count == 4 else GUIDE
	_box(x, 40, 30, 13, edge)
	_box(x + 1, 41, 28, 11, INK)
	for i in 4:
		var left := x + 4 + 6 * i
		_box(left, 44, 4, 6, edge if i < count else PAPER)
		if i < count:
			_box(left, 44, 4, 2, LIGHT)
	if count == 4:
		_box(x + 25, 38, 7, 7, INK)
		for i in 6:
			_box(x + 25 + i, 42 - absi(i - 2), 2, 2, MINT)
