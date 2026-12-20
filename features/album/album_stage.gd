class_name AlbumStage
extends Control

const Art := preload("res://features/tea/tea_art.gd")
const INK := ShopTheme.INK
const WOOD := Color("#ba6453")
const PAPER := Palette.PAPER
const GOLD := Palette.GOLD
const MINT := Palette.MINT
const STOP := 15
const END := 26

var _id := ""
var _room := ""
var _recorded := false
var _frame := 0
var _seconds := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	set_process(false)


func present(id: String, room: String, recorded: bool, reduced: bool) -> void:
	_id = id
	_room = room
	_recorded = recorded
	if reduced:
		_frame = END
	set_process(id == "montage" and _frame < END)
	queue_redraw()


func rewind(reduced: bool) -> void:
	_seconds = 0.0
	_frame = END if reduced else 0
	set_process(not reduced)
	queue_redraw()


func _process(delta: float) -> void:
	_seconds += delta
	var step := mini(END, floori(_seconds * 10))
	if _frame != step:
		_frame = step
		queue_redraw()
	if step == END:
		set_process(false)


func _draw() -> void:
	var pixel := maxf(1, floorf(minf(size.x / 96, size.y / 86)))
	var origin := (size * 0.5 - Vector2(48, 43) * pixel).floor()
	draw_set_transform(origin, 0, Vector2.ONE * pixel)
	var x := ceili(origin.x / pixel) + 1
	var y := ceili(origin.y / pixel) + 1
	var wall := Palette.PLUM if _room != "workshop" or _id != "tea" else ShopTheme.STEEL
	_box(-x, -y, 96 + 2 * x, 86 + 2 * y, wall)
	for row in range(-y, 56, 9):
		for col in range(-x, 96 + x, 11):
			_box(col, row, 2, 2, wall.lightened(0.1))
	_box(-x, 55, 96 + 2 * x, 31 + y, WOOD)
	_box(-x, 55, 96 + 2 * x, 2, INK)
	for row in range(58, 86 + y, 13):
		_box(-x, row, 96 + 2 * x, 1, GOLD)
		_box(-x, row + 11, 96 + 2 * x, 2, Color("#82425c"))
	match _id:
		"cord":
			_cord()
		"tea":
			_tea()
		"montage":
			_montage(y)


func _box(x: int, y: int, w: int, h: int, color: Color) -> void:
	draw_rect(Rect2(x, y, w, h), color)


func _cord() -> void:
	_box(41, -80, 3, 92, INK)
	_box(42, -80, 1, 92, GOLD)
	_box(8, 8, 24, 39, INK)
	_box(10, 10, 20, 35, ShopTheme.STEEL)
	for i in 6:
		_box(12 + 9 * (i % 2), 14 + 10 * floori(i / 2.0), 6, 6, GOLD)
	_box(18, 10, 2, 36, INK)
	_box(10, 31, 20, 2, INK)
	for row in 9:
		_box(62 - row, 15 + row * 2, 18 + row * 2, 2, INK)
	for row in 22:
		_box(60 + floori(row / 3.0) * (1 if _recorded else -1), 32 + row, 2, 1, INK)
	_box(65 if _recorded else 51, 52, 6, 5, INK)
	AlbumArt.icon(self, "cord", Vector2(44, 32), 3)
	Art.sprite(self, Art.NINA, 3, 49, 2)
	if _recorded:
		_box(38, 35, 9, 3, INK)
		_box(41, 38, 3, 3, INK)
		for i in 4:
			_box(74 + i, 50 - i, 2, 2, GOLD)
			_box(74 + i, 57 + i, 2, 2, GOLD)
		_box(76, 53, 6, 2, GOLD)


func _tea() -> void:
	var upstairs := _room == "workshop"
	Art.sprite(self, Art.SEMYON if upstairs else Art.NINA, 8, 19, 2)
	Art.sprite(self, Art.NINA if upstairs else Art.SEMYON, 58, 19, 2)
	_box(8, 49, 30, 6, ShopTheme.STEEL if upstairs else Palette.LILAC)
	_box(58, 49, 30, 6, Palette.LILAC if upstairs else ShopTheme.STEEL)
	_box(24, 61, 48, 13, PAPER)
	for i in 12:
		_box(24 + i * 4, 73, 2, 3, PAPER)
		_box(24 + i * 4, 69, 2, 2, Palette.CORAL if upstairs else Palette.LILAC)
	AlbumArt.icon(self, "tea", Vector2(50, 55), 2)
	for i in 3 if _recorded else 2:
		var x: int = [21, 72, 46][i]
		_box(x, 6, 2, 8, GOLD)
		_box(x + 2, 6, 4, 2, GOLD)
		_box(x - 3, 12, 4, 3, PAPER)


func _montage(margin: int) -> void:
	if margin >= 18:
		for i in SoundAlbum.IDS.size():
			AlbumArt.icon(self, SoundAlbum.IDS[i], Vector2(10 + i * 19, -margin / 2.0))
	_box(2, 1, 52, 49, INK)
	_box(4, 3, 48, 45, Palette.NIGHT)
	for i in 5:
		var width := clampi((_frame - i * 2) * 5, 0, 40)
		for j in width:
			var height := 1 + (j * (i + 1) + i) % 4
			_box(7 + j, 8 + 7 * i - floori(height / 2.0), 1, height, MINT)
	_box(47, 5, 1, 40, Palette.CORAL)
	if _frame >= STOP:
		var tip := mini(45, 7 + (_frame - STOP) * 5)
		_box(7, 42, tip - 6, 2, GOLD)
		for i in 4:
			_box(tip - i, 42 - i, 2, 2, GOLD)
			_box(tip - i, 42 + i, 2, 2, GOLD)
	Art.sprite(self, Art.NINA, 59, 14, 2)
	_box(59, 44, 30, 11, Palette.LILAC)
	_box(68, 46, 10, 8, PAPER)
	_box(69, 47, 8, 4, Palette.CORAL)
	var push := clampi(_frame - STOP, 0, END - STOP)
	var reach := roundi((margin + 8.0) * push / (END - STOP))
	var zoom := 3 if push >= 7 else 2
	_box(70 - push, 51, 12, 6 + reach, Palette.LILAC)
	_box(68 - push, 54 + reach, 14, 6, Color("#ffb980"))
	var cup := Vector2(59 - push, 53 + reach)
	AlbumArt.icon(self, "tea", cup, zoom)
