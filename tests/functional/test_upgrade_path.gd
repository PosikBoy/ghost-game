extends RefCounted

const MAIN := preload("res://main/main.tscn")
const Snapshot := preload("res://tests/screenshots/snapshot.gd")

var _game: GameMain
var _viewport: SubViewport
var _lamp_offer: ActionButton
var _spoon: ActionButton
var _bulb: ActionButton
var _flash: ActionButton
var _hint: Label
var _line: Label
var _trace: Array[String] = []


func test_spoon_first_at_42_and_light_at_62_seconds(tree: SceneTree) -> bool:
	return await _run(tree, "spoon", _spoon_first)


func test_light_first_switch_language_and_buy_spoon(tree: SceneTree) -> bool:
	return await _run(tree, "bulb", _bulb_first)


func test_double_tap_and_drag_across_shelf_change(tree: SceneTree) -> bool:
	return await _run(tree, "double", _double_tap)


func _run(tree: SceneTree, route: String, scenario: Callable) -> bool:
	var original := TranslationServer.get_locale()
	for size in Snapshot.SIZES:
		for language in ["ru", "en"]:
			_viewport = SubViewport.new()
			_viewport.size = size
			tree.root.add_child(_viewport)
			_game = MAIN.instantiate() as GameMain
			_game.manual = true
			_viewport.add_child(_game)
			_game.prefs.large = true
			_game.prefs.reduced = size.x != 360
			_game.set_language(language)
			await _layout()
			_lamp_offer = _game.get_node("%Controls/Buy")
			_spoon = _game.get_node("%Controls/Upgrades/Spoon")
			_bulb = _game.get_node("%Controls/Upgrades/Bulb")
			_flash = _game.get_node("%Controls/Flash")
			_hint = _game.get_node("%Hint")
			_line = _game.get_node("%Dialogue/Text/Line")
			_trace.clear()
			var passed: bool = await scenario.call()
			if not passed:
				printerr(
					"P03 ",
					route,
					" ",
					size,
					" ",
					language,
					" ",
					_trace,
					" ",
					_game.state.snapshot(),
					" ",
					_hint.text,
					" ",
					_line.text
				)
			elif size.x == 360:
				print("P03 ", route, " ", language, " ms/fear ", " ".join(_trace))
			_viewport.free()
			TranslationServer.set_locale(original)
			if not passed:
				return false
	return true


func _automate() -> bool:
	if _hint.text != _hint.tr("game.flash_gain") or not _flash.accessibility_name.contains("+1"):
		return false
	var point := _flash.get_global_rect().get_center()
	_touch(point, true)
	_game.advance(6000)
	_touch(point, false)
	if not _check(12, 0) or not _lamp_offer.accessibility_name.contains("12"):
		return false
	_tap(_lamp_offer)
	await _layout()
	return _check(0, 1) and _offers() and _hint.text == _hint.tr("game.auto_hint")


func _offers() -> bool:
	var increase := _hint.tr("game.per_second") % "2"
	return (
		not _lamp_offer.is_visible_in_tree()
		and _spoon.is_visible_in_tree()
		and _bulb.is_visible_in_tree()
		and _spoon.accessibility_name.contains(_hint.tr("game.spoon"))
		and _spoon.accessibility_name.contains(increase)
		and _spoon.accessibility_name.contains("36")
		and _bulb.accessibility_name.contains(_hint.tr("game.bulb"))
		and _bulb.accessibility_name.contains(increase)
		and _bulb.accessibility_name.contains("60")
	)


func _spoon_first() -> bool:
	if not await _automate():
		return false
	_game.advance(35000)
	_tap(_spoon)
	if not _check(35, 1) or not _spoon.disabled:
		return false
	_game.advance(1000)
	_tap(_spoon)
	if not _check(0, 3) or not _hint.text.contains("60") or not _morse():
		return false
	if not await _translate_reply():
		return false
	_game.advance(17500)
	_tap(_bulb)
	return _check(0, 5) and _finish(5000)


func _translate_reply() -> bool:
	var original := _line.text
	_game.set_language("ru" if _game.prefs.language == "en" else "en")
	await _layout()
	return (
		_line.text != original
		and _line.text == _line.tr("game.morse")
		and _bulb.accessibility_name.contains(_hint.tr("game.bulb"))
		and _bulb.accessibility_name.contains(_hint.tr("game.per_second") % "2")
		and _bulb.accessibility_name.contains("60")
		and _check(7.5, 3)
	)


func _bulb_first() -> bool:
	if not await _automate():
		return false
	_game.advance(59000)
	_tap(_bulb)
	if not _check(59, 1) or not _bulb.disabled:
		return false
	_game.set_language("ru" if _game.prefs.language == "en" else "en")
	await _layout()
	if not _offers() or _game.state.fear != 59.0:
		return false
	_game.advance(1000)
	_tap(_bulb)
	if not _check(0, 3) or not _hint.text.contains("36"):
		return false
	_game.advance(12000)
	_tap(_spoon)
	return _check(0, 5) and _morse() and _finish(2500)


func _morse() -> bool:
	_game.advance(2499)
	if _line.text == _line.tr("game.morse"):
		return false
	_game.advance(1)
	return _line.is_visible_in_tree() and _line.text == _line.tr("game.morse")


func _finish(remaining: int) -> bool:
	_game.advance(remaining)
	if not _check(25, 5) or _spoon.is_visible_in_tree() or _bulb.is_visible_in_tree():
		return false
	var impulse := "+1,25" if _game.prefs.language == "ru" else "+1.25"
	if not _flash.accessibility_name.contains(impulse) or _hint.text != _hint.tr("game.complete"):
		return false
	_tap(_flash)
	var gain := _game.get_node("%ManualGain") as Label
	return _game.state.fear == 26.25 and gain.is_visible_in_tree() and gain.text == impulse


func _double_tap() -> bool:
	_game.state.add_fear(200)
	_game.render_state()
	var left := _game.prefs.language == "ru"
	var next := _spoon if left else _bulb
	var rect := _lamp_offer.get_global_rect()
	var point := rect.position + rect.size * Vector2(0.25 if left else 0.75, 0.5)
	_touch(point, true)
	_touch(point, false)
	await _layout()
	if not _check(188, 1) or not next.get_global_rect().has_point(point):
		return false
	_game.advance(125)
	_touch(point, true)
	_touch(point, false)
	_lamp_offer.confirmed.emit()
	if not _check(188.125, 1):
		return false
	_game.advance(875)
	_touch(point, true)
	var drag := InputEventScreenDrag.new()
	drag.position = point + Vector2(20, 0)
	_viewport.push_input(drag, true)
	_touch(point, false)
	if not _check(189, 1):
		return false
	_tap(next)
	await _layout()
	_touch(point, true)
	_touch(point, false)
	next.confirmed.emit()
	return _check(153 if left else 129, 3)


func _check(fear: float, income: float) -> bool:
	var state := _game.state
	_trace.append("%d/%s" % [state.elapsed_ms, str(state.fear)])
	var header := _game.get_node("%Header") as RoomHeader
	return (
		state.fear == fear
		and state.income() == income
		and header.points == floori(fear)
		and header.rate == income
	)


func _layout() -> void:
	await _viewport.get_tree().process_frame
	await _viewport.get_tree().process_frame


func _tap(button: ActionButton) -> void:
	var point := button.get_global_rect().get_center()
	_touch(point, true)
	_touch(point, false)


func _touch(point: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = point
	event.pressed = down
	_viewport.push_input(event, true)
