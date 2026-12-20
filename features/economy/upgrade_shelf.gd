class_name UpgradeShelf
extends HBoxContainer

signal selected(id: String)
signal preview_changed

const COMMENT_MS := 3000

var blocked := false
var _state: GameState
var _spoon: ShelfItem
var _bulb: ShelfItem
var _held: ShelfItem
var _goal: ShelfItem
var _comment_left := 0
var _inspect_only := false


func _ready() -> void:
	_spoon = _item("QuickSpoon")
	_bulb = _item("QuickBulb")
	add_child(PanelTouchGuard.new())


func _item(id: String) -> ShelfItem:
	var item := ShelfItem.new()
	item.name = id
	item.started.connect(_begin.bind(item))
	item.ended.connect(_end.bind(item))
	item.confirmed.connect(_confirm.bind(item))
	add_child(item)
	return item


func present(state: GameState, large: bool) -> void:
	if _state != state:
		_state = state
		_goal = null
		_comment_left = 0
		if _held:
			_held.cancel()
	if (_goal == _spoon and state.spoon) or (_goal == _bulb and state.bulb):
		_goal = null
		_comment_left = 0
	for item: ShelfItem in [_spoon, _bulb]:
		item.present(
			tr("upgrade.spoon" if item == _spoon else "upgrade.bulb"),
			_cost(item),
			_gain(item),
			state.spoon if item == _spoon else state.bulb,
			state.fear,
			large,
			_goal == item
		)


func _cost(item: ShelfItem) -> int:
	return _state.balance.spoon_cost if item == _spoon else _state.balance.bulb_cost


func _gain(item: ShelfItem) -> float:
	var balance := _state.balance
	var base := balance.spoon_per_second if item == _spoon else balance.bulb_per_second
	return base * (1.5 if _state.echo == "kitchen" else 1.0)


func busy() -> bool:
	return _held != null


func _begin(item: ShelfItem) -> void:
	if blocked or busy() or not is_visible_in_tree():
		item.cancel()
		return
	_held = item
	_comment_left = 0
	# Automatic earnings during a preview must never turn it into a purchase.
	_inspect_only = _state.fear < _cost(item)
	preview_changed.emit()


func _end(item: ShelfItem) -> void:
	if item == _held:
		_held = null
		preview_changed.emit()


func _confirm(item: ShelfItem) -> void:
	# ActionButton emits ended before confirmed, including when both occur in one frame.
	if blocked or busy() or not is_visible_in_tree() or item.disabled:
		return
	if _inspect_only:
		_goal = item
		_comment_left = COMMENT_MS
		preview_changed.emit()
	else:
		selected.emit("spoon" if item == _spoon else "bulb")


func dismiss() -> void:
	if _comment_left > 0:
		_comment_left = 0
		preview_changed.emit()


func advance(ms: int) -> void:
	if _comment_left > 0:
		if ms >= _comment_left:
			dismiss()
		else:
			_comment_left -= ms


func preview() -> String:
	if _held and not _inspect_only:
		var remaining := floori(_state.fear) - _cost(_held)
		return tr("shelf.preview") % [remaining, GameText.rate(_state.income() + _gain(_held))]
	if _held or _comment_left > 0:
		var item := _held if _held else _goal
		return tr("shelf.spoon" if item == _spoon else "shelf.bulb")
	return ""
