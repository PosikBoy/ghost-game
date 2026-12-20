class_name DialogueBubble
extends PanelContainer

var _key := ""
var _reading := false
var _remaining_ms := 0


func _ready() -> void:
	var paper := Palette.box(Palette.LIGHT, 8, 8)
	paper.border_color = Palette.PLUM
	paper.set_border_width_all(3)
	add_theme_stylebox_override("panel", paper)
	$Text/Line.minimum_size_changed.connect(_fit)
	$Text/Toggle.confirmed.connect(_toggle)


func present(key: String, speaker: String, large: bool) -> void:
	if key != _key:
		_key = key
		_remaining_ms = 6500
		_reading = false
	$Text/Name.text = tr(speaker)
	$Text/Line.text = tr(key)
	$Text/Line.add_theme_font_size_override("font_size", 19 if large else 16)
	_refresh()


func advance(ms: int) -> void:
	if _reading or _remaining_ms <= 0:
		return
	_remaining_ms -= ms
	if _remaining_ms <= 0:
		_refresh()


func _toggle() -> void:
	_reading = _remaining_ms <= 0 and not _reading
	_remaining_ms = 0
	_refresh()


func _refresh() -> void:
	var opened := _reading or _remaining_ms > 0
	$Text/Line.visible = opened
	$Text/Name.visible = opened
	$Text/Toggle.text = "−" if opened else "…"
	$Text/Toggle.accessibility_name = tr("game.fold" if opened else "game.read")
	anchor_right = 1.0 if opened else 0.0
	offset_right = -12.0 if opened else 82.0
	_fit()


func _fit() -> void:
	var height: float = 20.0 + $Text/Line.get_minimum_size().y if $Text/Line.visible else 0.0
	$Text.custom_minimum_size.y = maxf(48.0, height)
	offset_bottom = -6
	offset_top = (
		offset_bottom
		- get_theme_stylebox("panel").get_minimum_size().y
		- $Text.custom_minimum_size.y
	)
